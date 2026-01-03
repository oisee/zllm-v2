CLASS zcl_llm_00_trace DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_trace.

    ALIASES ts_trace_entry   FOR zif_llm_00_trace~ts_trace_entry.
    ALIASES tt_trace_entries FOR zif_llm_00_trace~tt_trace_entries.
    ALIASES c_direction      FOR zif_llm_00_trace~c_direction.
    ALIASES c_level          FOR zif_llm_00_trace~c_level.

    ALIASES in          FOR zif_llm_00_trace~in.
    ALIASES out         FOR zif_llm_00_trace~out.
    ALIASES tool_call   FOR zif_llm_00_trace~tool_call.
    ALIASES tool_result FOR zif_llm_00_trace~tool_result.
    ALIASES error       FOR zif_llm_00_trace~error.
    ALIASES timing      FOR zif_llm_00_trace~timing.
    ALIASES get_entries FOR zif_llm_00_trace~get_entries.
    ALIASES clear       FOR zif_llm_00_trace~clear.
    ALIASES set_level   FOR zif_llm_00_trace~set_level.
    ALIASES get_level   FOR zif_llm_00_trace~get_level.

    CLASS-METHODS new
      IMPORTING iv_level   TYPE i DEFAULT 2
                iv_console TYPE abap_bool DEFAULT abap_false
                iv_session TYPE string OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_trace.

    METHODS constructor
      IMPORTING iv_level   TYPE i DEFAULT 2
                iv_console TYPE abap_bool DEFAULT abap_false
                iv_session TYPE string OPTIONAL.

    METHODS to_json RETURNING VALUE(rv_) TYPE string.
    METHODS display.

  PRIVATE SECTION.
    DATA mt_entries    TYPE tt_trace_entries.
    DATA mv_level      TYPE i.
    DATA mv_console    TYPE abap_bool.
    DATA mv_entry_id   TYPE i.
    DATA mv_session_id TYPE string.

    METHODS add_entry
      IMPORTING iv_level     TYPE i
                iv_direction TYPE string
                iv_id        TYPE string OPTIONAL
                iv_content   TYPE string
                iv_duration  TYPE i OPTIONAL
                iv_metadata  TYPE string OPTIONAL.

    METHODS console_out IMPORTING is_entry TYPE ts_trace_entry.
    METHODS generate_id RETURNING VALUE(rv_) TYPE string.
    METHODS generate_session_id RETURNING VALUE(rv_) TYPE string.

ENDCLASS.

CLASS zcl_llm_00_trace IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #( iv_level = iv_level iv_console = iv_console iv_session = iv_session ).
  ENDMETHOD.

  METHOD constructor.
    mv_level   = iv_level.
    mv_console = iv_console.
    IF iv_session IS NOT INITIAL.
      mv_session_id = iv_session.
    ELSE.
      mv_session_id = generate_session_id( ).
    ENDIF.
  ENDMETHOD.

  METHOD generate_session_id.
    DATA lv_ts TYPE timestampl.
    GET TIME STAMP FIELD lv_ts.
    TRY.
        rv_ = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        rv_ = |{ sy-datum }{ sy-uzeit }{ sy-uname }|.
    ENDTRY.
  ENDMETHOD.

  METHOD zif_llm_00_trace~in.
    add_entry( iv_level = c_level-basic iv_direction = c_direction-in
               iv_id = iv_id iv_content = iv_ ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~out.
    add_entry( iv_level = c_level-basic iv_direction = c_direction-out
               iv_id = iv_id iv_content = iv_ ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~tool_call.
    DATA(lv_id) = COND string( WHEN iv_call_id IS NOT INITIAL
                               THEN iv_call_id ELSE generate_id( ) ).
    add_entry( iv_level = c_level-tools iv_direction = c_direction-tool_call
               iv_id = lv_id iv_content = iv_tool_name iv_metadata = iv_arguments ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~tool_result.
    DATA lv_meta TYPE string.
    IF iv_success = abap_true.
      lv_meta = '{"success":true}'.
    ELSE.
      lv_meta = '{"success":false}'.
    ENDIF.
    add_entry( iv_level = c_level-tools iv_direction = c_direction-tool_result
               iv_id = iv_call_id iv_content = iv_result
               iv_duration = iv_duration iv_metadata = lv_meta ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~error.
    DATA lv_content TYPE string.
    lv_content = iv_context && ': ' && iv_error.
    IF ix_ IS BOUND.
      lv_content = lv_content && ' [' && ix_->get_text( ) && ']'.
    ENDIF.
    add_entry( iv_level = c_level-basic iv_direction = c_direction-error
               iv_id = '' iv_content = lv_content ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~timing.
    add_entry( iv_level = c_level-tools iv_direction = c_direction-timing
               iv_id = '' iv_content = iv_operation iv_duration = iv_duration ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~get_entries.
    rt_ = mt_entries.
  ENDMETHOD.

  METHOD zif_llm_00_trace~clear.
    CLEAR mt_entries.
    mv_entry_id = 0.
  ENDMETHOD.

  METHOD zif_llm_00_trace~set_level.
    mv_level = iv_.
  ENDMETHOD.

  METHOD zif_llm_00_trace~get_level.
    rv_ = mv_level.
  ENDMETHOD.

  METHOD zif_llm_00_trace~set_session_id.
    mv_session_id = iv_.
  ENDMETHOD.

  METHOD zif_llm_00_trace~get_session_id.
    rv_ = mv_session_id.
  ENDMETHOD.

  METHOD add_entry.
    CHECK iv_level <= mv_level.
    DATA ls_entry TYPE ts_trace_entry.
    GET TIME STAMP FIELD ls_entry-timestamp.
    ls_entry-level     = iv_level.
    ls_entry-direction = iv_direction.
    ls_entry-id        = iv_id.
    ls_entry-content   = iv_content.
    ls_entry-duration  = iv_duration.
    ls_entry-metadata  = iv_metadata.
    APPEND ls_entry TO mt_entries.
    IF mv_console = abap_true.
      console_out( ls_entry ).
    ENDIF.
  ENDMETHOD.

  METHOD console_out.
    DATA lv_ts TYPE string.
    lv_ts = |{ is_entry-timestamp TIMESTAMP = ISO }|.
    DATA(lv_ts_short) = lv_ts+11(8).
    DATA(lv_prefix) = '[' && lv_ts_short && '] ' && is_entry-direction.
    IF is_entry-id IS NOT INITIAL.
      lv_prefix = lv_prefix && '(' && is_entry-id && ')'.
    ENDIF.
    DATA(lv_content) = is_entry-content.
    IF strlen( lv_content ) > 100.
      lv_content = lv_content(100) && '...'.
    ENDIF.
    WRITE: / lv_prefix, lv_content.
    IF is_entry-duration > 0.
      WRITE: '(', is_entry-duration, 'ms)'.
    ENDIF.
  ENDMETHOD.

  METHOD generate_id.
    mv_entry_id = mv_entry_id + 1.
    rv_ = 'call_' && mv_entry_id.
  ENDMETHOD.

  METHOD to_json.
    rv_ = zcl_llm_00_json=>to_json( mt_entries ).
  ENDMETHOD.

  METHOD display.
    DATA lt_out TYPE TABLE OF string.
    LOOP AT mt_entries INTO DATA(ls_entry).
      DATA lv_ts TYPE string.
      lv_ts = |{ ls_entry-timestamp TIMESTAMP = ISO }|.
      DATA(lv_ts_short) = lv_ts+11(12).
      DATA lv_line TYPE string.
      lv_line = '[' && lv_ts_short && '] ' && ls_entry-direction.
      IF ls_entry-id IS NOT INITIAL.
        lv_line = lv_line && ' (' && ls_entry-id && ')'.
      ENDIF.
      DATA(lv_content) = ls_entry-content.
      IF strlen( lv_content ) > 80.
        lv_content = lv_content(80) && '...'.
      ENDIF.
      lv_line = lv_line && ' ' && lv_content.
      IF ls_entry-duration > 0.
        lv_line = lv_line && ' [' && ls_entry-duration && 'ms]'.
      ENDIF.
      APPEND lv_line TO lt_out.
    ENDLOOP.
    cl_demo_output=>display( lt_out ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~get_as_json.
    rv_ = '{"session_id":"' && mv_session_id && '","entries":' && to_json( ) && '}'.
  ENDMETHOD.

  METHOD zif_llm_00_trace~get_as_markdown.
    DATA lv_md TYPE string.
    DATA lv_count TYPE i.
    DATA lv_nl TYPE string.
    lv_nl = cl_abap_char_utilities=>newline.
    lv_count = lines( mt_entries ).

    lv_md = '# Trace Log' && lv_nl && lv_nl.
    lv_md = lv_md && '**Session:** ' && mv_session_id && lv_nl.
    lv_md = lv_md && '**Entries:** ' && lv_count && lv_nl.
    lv_md = lv_md && lv_nl && '---' && lv_nl.

    LOOP AT mt_entries INTO DATA(ls_entry).
      DATA lv_ts TYPE string.
      lv_ts = |{ ls_entry-timestamp TIMESTAMP = ISO }|.
      lv_md = lv_md && lv_nl.
      lv_md = lv_md && '## ' && ls_entry-direction.
      IF ls_entry-id IS NOT INITIAL.
        lv_md = lv_md && ' (' && ls_entry-id && ')'.
      ENDIF.
      lv_md = lv_md && lv_nl && lv_nl.
      lv_md = lv_md && '**Time:** ' && lv_ts && lv_nl.
      IF ls_entry-duration > 0.
        lv_md = lv_md && '**Duration:** ' && ls_entry-duration && 'ms' && lv_nl.
      ENDIF.
      lv_md = lv_md && lv_nl && '```' && lv_nl.
      lv_md = lv_md && ls_entry-content && lv_nl && '```' && lv_nl.
      IF ls_entry-metadata IS NOT INITIAL.
        lv_md = lv_md && '**Metadata:** `' && ls_entry-metadata && '`' && lv_nl.
      ENDIF.
      lv_md = lv_md && lv_nl && '---' && lv_nl.
    ENDLOOP.
    rv_ = lv_md.
  ENDMETHOD.

  METHOD zif_llm_00_trace~persist_to_bin.
    DATA lv_content TYPE xstring.
    DATA(lv_json) = zif_llm_00_trace~get_as_json( ).
    lv_content = zcl_llm=>string_to_xstring( lv_json ).
    DATA(lo_codec) = zcl_llm_00_codec=>new( ).
    lv_content = lo_codec->encode( lv_content ).
    DATA ls_bin TYPE zllm_00_bin.
    ls_bin-bin  = iv_bin.
    ls_bin-name = iv_name.
    ls_bin-v    = lv_content.
    GET TIME STAMP FIELD ls_bin-ts.
    MODIFY zllm_00_bin FROM ls_bin.
    IF sy-subrc = 0.
      COMMIT WORK.
      rv_success = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_trace~persist_to_file.
    DATA(lv_json) = zif_llm_00_trace~get_as_json( ).
    OPEN DATASET iv_path FOR OUTPUT IN TEXT MODE ENCODING UTF-8.
    IF sy-subrc = 0.
      TRANSFER lv_json TO iv_path.
      CLOSE DATASET iv_path.
      rv_success = abap_true.
    ELSE.
      rv_success = abap_false.
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_trace~load_from_bin.
    DATA lv_content TYPE xstring.
    SELECT SINGLE v FROM zllm_00_bin
      WHERE bin = @iv_bin AND name = @iv_name
      INTO @lv_content.
    IF sy-subrc <> 0.
      rv_success = abap_false.
      RETURN.
    ENDIF.
    DATA(lo_codec) = zcl_llm_00_codec=>new( ).
    lv_content = lo_codec->decode( lv_content ).
    DATA(lv_json) = zcl_llm=>xstring_to_string( lv_content ).
    DATA lr_data TYPE REF TO data.
    lr_data = zcl_llm_00_json=>js_to_dref( lv_json ).
    FIELD-SYMBOLS <fs_any> TYPE any.
    ASSIGN lr_data->* TO <fs_any>.
    IF sy-subrc = 0.
      FIELD-SYMBOLS <fs_sid> TYPE any.
      ASSIGN COMPONENT 'SESSION_ID' OF STRUCTURE <fs_any> TO <fs_sid>.
      IF sy-subrc = 0.
        mv_session_id = <fs_sid>.
      ENDIF.
      FIELD-SYMBOLS <fs_ent> TYPE any.
      ASSIGN COMPONENT 'ENTRIES' OF STRUCTURE <fs_any> TO <fs_ent>.
      IF sy-subrc = 0.
        CLEAR mt_entries.
        mt_entries = <fs_ent>.
      ENDIF.
    ENDIF.
    rv_success = abap_true.
  ENDMETHOD.

  METHOD zif_llm_00_trace~load_from_file.
    DATA lv_json TYPE string.
    DATA lv_line TYPE string.
    OPEN DATASET iv_path FOR INPUT IN TEXT MODE ENCODING UTF-8.
    IF sy-subrc <> 0.
      rv_success = abap_false.
      RETURN.
    ENDIF.
    DO.
      READ DATASET iv_path INTO lv_line.
      IF sy-subrc <> 0.
        EXIT.
      ENDIF.
      lv_json = lv_json && lv_line.
    ENDDO.
    CLOSE DATASET iv_path.
    DATA lr_data TYPE REF TO data.
    lr_data = zcl_llm_00_json=>js_to_dref( lv_json ).
    FIELD-SYMBOLS <fs_any> TYPE any.
    ASSIGN lr_data->* TO <fs_any>.
    IF sy-subrc = 0.
      FIELD-SYMBOLS <fs_sid> TYPE any.
      ASSIGN COMPONENT 'SESSION_ID' OF STRUCTURE <fs_any> TO <fs_sid>.
      IF sy-subrc = 0.
        mv_session_id = <fs_sid>.
      ENDIF.
      FIELD-SYMBOLS <fs_ent> TYPE any.
      ASSIGN COMPONENT 'ENTRIES' OF STRUCTURE <fs_any> TO <fs_ent>.
      IF sy-subrc = 0.
        CLEAR mt_entries.
        mt_entries = <fs_ent>.
      ENDIF.
    ENDIF.
    rv_success = abap_true.
  ENDMETHOD.

ENDCLASS.
