*&---------------------------------------------------------------------*
*& Report ZLLM_00_MIGRATE_SESSIONS
*& Migrate sessions from ZLLM_00_BIN to ZLLM_00_SESSION table
*&---------------------------------------------------------------------*
REPORT zllm_00_migrate_sessions.

CONSTANTS c_bin TYPE string VALUE 'USER-SESSION'.

* Selection screen
SELECTION-SCREEN BEGIN OF BLOCK b10 WITH FRAME TITLE TEXT-b10.
  PARAMETERS: p_test   TYPE abap_bool AS CHECKBOX DEFAULT 'X',
              p_delete TYPE abap_bool AS CHECKBOX.
SELECTION-SCREEN END OF BLOCK b10.

* Global variables
DATA: gv_total     TYPE i,
      gv_migrated  TYPE i,
      gv_skipped   TYPE i,
      gv_errors    TYPE i.

*----------------------------------------------------------------------*
START-OF-SELECTION.
  PERFORM main.

*----------------------------------------------------------------------*
FORM main.
  DATA lo_old_store TYPE REF TO zcl_llm_00_session_store.
  DATA lo_new_store TYPE REF TO zif_llm_00_session_store.
  DATA lo_codec     TYPE REF TO zif_llm_00_codec.

  lo_old_store = zcl_llm_00_session_store=>get_instance( ).
  lo_new_store = zcl_llm_00_session_store_v2=>get_instance( ).
  lo_codec     = zcl_llm_00_codec=>new( ).

  WRITE: / 'Session Migration: ZLLM_00_BIN -> ZLLM_00_SESSION'.
  WRITE: / '================================================'.
  SKIP.

  IF p_test = abap_true.
    WRITE: / '*** TEST MODE - No changes will be made ***' COLOR COL_TOTAL.
    SKIP.
  ENDIF.

  " Read all sessions from BIN
  SELECT name, v, cdate FROM zllm_00_bin
    WHERE bin = @c_bin
    INTO TABLE @DATA(lt_bin).

  gv_total = lines( lt_bin ).
  WRITE: / |Found { gv_total } session(s) in ZLLM_00_BIN|.
  SKIP.

  " Check for existing sessions in new table
  SELECT COUNT(*) FROM zllm_00_session INTO @DATA(lv_existing).
  WRITE: / |Existing sessions in ZLLM_00_SESSION: { lv_existing }|.
  SKIP.

  " Process each session
  LOOP AT lt_bin INTO DATA(ls_bin).
    DATA(lv_session_id) = CONV string( ls_bin-name ).
    REPLACE `.json` IN lv_session_id WITH ``.

    WRITE: / |Processing: { lv_session_id }...|.

    " Check if already migrated
    IF lo_new_store->exists( lv_session_id ) = abap_true.
      WRITE: ' SKIPPED (already exists)' COLOR COL_POSITIVE.
      gv_skipped = gv_skipped + 1.
      CONTINUE.
    ENDIF.

    TRY.
        " Decompress JSON
        DATA(lv_xstring) = lo_codec->decode( ls_bin-v ).
        DATA(lo_conv) = cl_abap_conv_in_ce=>create( encoding = 'UTF-8' input = lv_xstring ).
        DATA lv_json TYPE string.
        lo_conv->read( IMPORTING data = lv_json ).

        " Parse to session object
        DATA(lo_session) = zcl_llm_00_session=>from_json( lv_json ).
        IF lo_session IS NOT BOUND.
          WRITE: ' ERROR (invalid JSON)' COLOR COL_NEGATIVE.
          gv_errors = gv_errors + 1.
          CONTINUE.
        ENDIF.

        " Save to new store (unless test mode)
        IF p_test = abap_false.
          lo_new_store->save( lo_session ).
        ENDIF.

        " Show summary
        DATA(ls_data) = lo_session->get_data( ).
        DATA(lv_question) = ls_data-question.
        IF strlen( lv_question ) > 40.
          lv_question = lv_question(40) && '...'.
        ENDIF.

        WRITE: ' MIGRATED' COLOR COL_POSITIVE.
        WRITE: / |  Status: { ls_data-status }, Tools: { ls_data-total_tool_calls }|.
        WRITE: / |  Question: { lv_question }|.

        gv_migrated = gv_migrated + 1.

      CATCH cx_root INTO DATA(lx_err).
        WRITE: ' ERROR' COLOR COL_NEGATIVE.
        WRITE: / |  { lx_err->get_text( ) }|.
        gv_errors = gv_errors + 1.
    ENDTRY.
  ENDLOOP.

  SKIP.
  WRITE: / '================================================'.
  WRITE: / 'Migration Summary:'.
  WRITE: / |  Total:    { gv_total }|.
  WRITE: / |  Migrated: { gv_migrated }| COLOR COL_POSITIVE.
  WRITE: / |  Skipped:  { gv_skipped }| COLOR COL_TOTAL.
  WRITE: / |  Errors:   { gv_errors }| COLOR COL_NEGATIVE.

  " Delete from BIN if requested (and not test mode)
  IF p_delete = abap_true AND p_test = abap_false AND gv_migrated > 0.
    SKIP.
    WRITE: / 'Deleting migrated sessions from ZLLM_00_BIN...'.

    " Re-process and delete only successfully migrated
    LOOP AT lt_bin INTO ls_bin.
      lv_session_id = CONV string( ls_bin-name ).
      REPLACE `.json` IN lv_session_id WITH ``.

      " Only delete if now exists in new store
      IF lo_new_store->exists( lv_session_id ) = abap_true.
        DELETE FROM zllm_00_bin WHERE bin = @c_bin AND name = @ls_bin-name.
      ENDIF.
    ENDLOOP.

    COMMIT WORK.
    WRITE: / |Deleted { gv_migrated } session(s) from ZLLM_00_BIN| COLOR COL_POSITIVE.
  ENDIF.

  " Final verification
  IF p_test = abap_false.
    SKIP.
    SELECT COUNT(*) FROM zllm_00_session INTO @DATA(lv_new_count).
    WRITE: / |Final session count in ZLLM_00_SESSION: { lv_new_count }|.
  ENDIF.

ENDFORM.
