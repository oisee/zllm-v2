CLASS zcl_llm_00_session_store DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    CONSTANTS c_bin TYPE string VALUE 'USER-SESSION'.

    TYPES: BEGIN OF ts_session_info,
             session_id TYPE string,
             question   TYPE string,
             status     TYPE string,
             created_at TYPE timestampl,
             updated_at TYPE timestampl,
           END OF ts_session_info.
    TYPES tt_session_info TYPE STANDARD TABLE OF ts_session_info WITH EMPTY KEY.

    CLASS-METHODS get_instance
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_session_store.

    METHODS save
      IMPORTING io_session TYPE REF TO zif_llm_00_session.

    METHODS load
      IMPORTING iv_session_id TYPE string
      RETURNING VALUE(ro_)    TYPE REF TO zif_llm_00_session.

    METHODS list
      IMPORTING iv_status  TYPE string OPTIONAL
                iv_max     TYPE i DEFAULT 100
      RETURNING VALUE(rt_) TYPE tt_session_info.

    METHODS delete
      IMPORTING iv_session_id TYPE string.

    METHODS exists
      IMPORTING iv_session_id TYPE string
      RETURNING VALUE(rv_)    TYPE abap_bool.

    "! Fast list - only returns session IDs and dates without parsing JSON
    METHODS list_fast
      IMPORTING iv_max     TYPE i DEFAULT 100
      RETURNING VALUE(rt_) TYPE tt_session_info.

  PRIVATE SECTION.
    CLASS-DATA go_instance TYPE REF TO zcl_llm_00_session_store.

    METHODS get_filename
      IMPORTING iv_session_id TYPE string
      RETURNING VALUE(rv_)    TYPE string.

ENDCLASS.


CLASS zcl_llm_00_session_store IMPLEMENTATION.

  METHOD get_instance.
    IF go_instance IS NOT BOUND.
      go_instance = NEW #( ).
    ENDIF.
    ro_ = go_instance.
  ENDMETHOD.

  METHOD get_filename.
    rv_ = iv_session_id && `.json`.
  ENDMETHOD.

  METHOD save.
    DATA ls_bin TYPE zllm_00_bin.
    DATA lv_xstring TYPE xstring.

    DATA(lv_json) = io_session->to_json( ).
    DATA(lv_filename) = get_filename( io_session->get_id( ) ).

    DATA(lo_conv) = cl_abap_conv_out_ce=>create( encoding = 'UTF-8' ).
    lo_conv->convert( EXPORTING data = lv_json IMPORTING buffer = lv_xstring ).

    DATA(lo_codec) = zcl_llm_00_codec=>new( ).
    DATA(lv_compressed) = lo_codec->encode( lv_xstring ).

    ls_bin-bin   = c_bin.
    ls_bin-name  = lv_filename.
    ls_bin-v     = lv_compressed.
    ls_bin-cdate = sy-datum.

    MODIFY zllm_00_bin FROM ls_bin.
    COMMIT WORK.
  ENDMETHOD.

  METHOD load.
    DATA lv_json TYPE string.
    DATA(lv_filename) = get_filename( iv_session_id ).

    SELECT SINGLE v FROM zllm_00_bin
      WHERE bin  = @c_bin
        AND name = @lv_filename
      INTO @DATA(lv_compressed).

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    DATA(lo_codec) = zcl_llm_00_codec=>new( ).
    DATA(lv_xstring) = lo_codec->decode( lv_compressed ).

    DATA(lo_conv) = cl_abap_conv_in_ce=>create( encoding = 'UTF-8' input = lv_xstring ).
    lo_conv->read( IMPORTING data = lv_json ).

    ro_ = zcl_llm_00_session=>from_json( lv_json ).
  ENDMETHOD.

  METHOD list.
    SELECT bin, name, cdate FROM zllm_00_bin
      WHERE bin = @c_bin
      ORDER BY cdate DESCENDING
      INTO TABLE @DATA(lt_files).

    LOOP AT lt_files INTO DATA(ls_file).
      IF sy-tabix > iv_max.
        EXIT.
      ENDIF.

      DATA(lv_name) = CONV string( ls_file-name ).
      REPLACE `.json` IN lv_name WITH ``.

      DATA(lo_session) = load( lv_name ).
      IF lo_session IS NOT BOUND.
        CONTINUE.
      ENDIF.

      IF iv_status IS NOT INITIAL AND lo_session->get_status( ) <> iv_status.
        CONTINUE.
      ENDIF.

      DATA(ls_data) = lo_session->get_data( ).
      APPEND VALUE #(
        session_id = ls_data-session_id
        question   = ls_data-question
        status     = ls_data-status
        created_at = ls_data-created_at
        updated_at = ls_data-updated_at
      ) TO rt_.
    ENDLOOP.
  ENDMETHOD.

  METHOD delete.
    DATA(lv_filename) = get_filename( iv_session_id ).
    DELETE FROM zllm_00_bin WHERE bin = c_bin AND name = lv_filename.
    COMMIT WORK.
  ENDMETHOD.

  METHOD exists.
    DATA(lv_filename) = get_filename( iv_session_id ).
    SELECT SINGLE bin FROM zllm_00_bin
      WHERE bin = @c_bin AND name = @lv_filename
      INTO @DATA(lv_dummy).
    rv_ = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD list_fast.
    " Fast list - only DB read, no JSON parsing
    SELECT name, cdate FROM zllm_00_bin
      WHERE bin = @c_bin
      ORDER BY cdate DESCENDING
      INTO TABLE @DATA(lt_files)
      UP TO @iv_max ROWS.

    LOOP AT lt_files INTO DATA(ls_file).
      DATA(lv_session_id) = CONV string( ls_file-name ).
      REPLACE `.json` IN lv_session_id WITH ``.

      APPEND VALUE #(
        session_id = lv_session_id
        created_at = CONV timestampl( ls_file-cdate )
      ) TO rt_.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
