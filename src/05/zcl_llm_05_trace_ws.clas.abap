CLASS zcl_llm_05_trace_ws DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_trace.

    CLASS-METHODS new
      IMPORTING io_msg_mgr TYPE REF TO if_apc_wsp_message_manager
                iv_level   TYPE i DEFAULT 2
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_05_trace_ws.

    METHODS constructor
      IMPORTING io_msg_mgr TYPE REF TO if_apc_wsp_message_manager
                iv_level   TYPE i DEFAULT 2.

  PRIVATE SECTION.
    CONSTANTS c_crlf TYPE string VALUE cl_abap_char_utilities=>cr_lf.

    CLASS-DATA gv_esc TYPE string.
    CLASS-DATA gv_dim TYPE string.
    CLASS-DATA gv_cyan TYPE string.
    CLASS-DATA gv_yellow TYPE string.
    CLASS-DATA gv_green TYPE string.
    CLASS-DATA gv_red TYPE string.
    CLASS-DATA gv_reset TYPE string.
    CLASS-DATA gv_init TYPE abap_bool.

    DATA mo_msg_mgr   TYPE REF TO if_apc_wsp_message_manager.
    DATA mt_entries   TYPE zif_llm_00_trace=>tt_trace_entries.
    DATA mv_level     TYPE i.
    DATA mv_entry_id  TYPE i.
    DATA mv_session_id TYPE string.
    DATA mv_last_tool TYPE string.

    CLASS-METHODS init_colors.
    METHODS send IMPORTING iv_text TYPE string.
    METHODS add_entry
      IMPORTING iv_level     TYPE i
                iv_direction TYPE string
                iv_id        TYPE string OPTIONAL
                iv_content   TYPE string
                iv_duration  TYPE i OPTIONAL
                iv_metadata  TYPE string OPTIONAL.
    METHODS extract_json_field
      IMPORTING iv_json  TYPE string
                iv_field TYPE string
      RETURNING VALUE(rv_) TYPE string.
    METHODS show_doc_content
      IMPORTING iv_json TYPE string.

ENDCLASS.

CLASS zcl_llm_05_trace_ws IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #( io_msg_mgr = io_msg_mgr iv_level = iv_level ).
  ENDMETHOD.

  METHOD constructor.
    init_colors( ).
    mo_msg_mgr = io_msg_mgr.
    mv_level = iv_level.
    TRY.
        mv_session_id = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        mv_session_id = |{ sy-datum }{ sy-uzeit }|.
    ENDTRY.
  ENDMETHOD.

  METHOD init_colors.
    CHECK gv_init = abap_false.
    DATA lv_xstr TYPE xstring.
    lv_xstr = '1B'.
    gv_esc = cl_abap_conv_codepage=>create_in( )->convert( source = lv_xstr ).
    gv_dim    = gv_esc && '[2m'.
    gv_cyan   = gv_esc && '[36m'.
    gv_yellow = gv_esc && '[33m'.
    gv_green  = gv_esc && '[32m'.
    gv_red    = gv_esc && '[31m'.
    gv_reset  = gv_esc && '[0m'.
    gv_init = abap_true.
  ENDMETHOD.

  METHOD send.
    CHECK mo_msg_mgr IS BOUND.
    TRY.
        DATA(lo_msg) = mo_msg_mgr->create_message( ).
        lo_msg->set_text( iv_text ).
        mo_msg_mgr->send( lo_msg ).
      CATCH cx_apc_error.
    ENDTRY.
  ENDMETHOD.

  METHOD add_entry.
    CHECK iv_level <= mv_level.
    DATA ls_entry TYPE zif_llm_00_trace=>ts_trace_entry.
    GET TIME STAMP FIELD ls_entry-timestamp.
    ls_entry-level     = iv_level.
    ls_entry-direction = iv_direction.
    ls_entry-id        = iv_id.
    ls_entry-content   = iv_content.
    ls_entry-duration  = iv_duration.
    ls_entry-metadata  = iv_metadata.
    APPEND ls_entry TO mt_entries.
  ENDMETHOD.

  METHOD extract_json_field.
    " Simple JSON field extraction: "field":"value" or "field": "value"
    DATA(lv_pattern) = |"{ iv_field }"\\s*:\\s*"([^"]*)"|.
    FIND PCRE lv_pattern IN iv_json SUBMATCHES rv_.
  ENDMETHOD.

  METHOD show_doc_content.
    " Extract and display document content
    DATA(lv_title) = extract_json_field( iv_json = iv_json iv_field = 'title' ).
    IF lv_title IS INITIAL.
      lv_title = extract_json_field( iv_json = iv_json iv_field = 'name' ).
    ENDIF.

    " Try to extract content - it may be escaped with \n
    DATA(lv_content) = extract_json_field( iv_json = iv_json iv_field = 'content' ).
    IF lv_content IS INITIAL.
      RETURN.
    ENDIF.

    " Unescape \n to actual newlines
    REPLACE ALL OCCURRENCES OF '\n' IN lv_content WITH c_crlf.

    " Show document box
    send( |{ c_crlf }{ gv_cyan }--- Document: { lv_title } ---{ gv_reset }{ c_crlf }| ).

    " Show content (limit to ~40 lines max)
    DATA lv_lines TYPE i.
    DATA lv_pos TYPE i.
    DATA lv_len TYPE i.
    DATA lv_next TYPE i.
    DATA lv_line_len TYPE i.
    DATA lv_line TYPE string.

    lv_lines = 0.
    lv_pos = 0.
    lv_len = strlen( lv_content ).

    WHILE lv_pos < lv_len AND lv_lines < 40.
      lv_next = find( val = lv_content sub = c_crlf off = lv_pos ).
      IF lv_next < 0.
        lv_next = lv_len.
      ENDIF.
      lv_line_len = lv_next - lv_pos.
      IF lv_line_len > 0.
        lv_line = substring( val = lv_content off = lv_pos len = lv_line_len ).
        send( |{ lv_line }{ c_crlf }| ).
      ELSE.
        send( c_crlf ).
      ENDIF.
      lv_pos = lv_next + 2.
      lv_lines = lv_lines + 1.
    ENDWHILE.

    IF lv_pos < lv_len.
      send( |{ gv_dim }... (truncated){ gv_reset }{ c_crlf }| ).
    ENDIF.

    send( |{ gv_cyan }--- End Document ---{ gv_reset }{ c_crlf }{ c_crlf }| ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~in.
    add_entry( iv_level = 1 iv_direction = 'IN' iv_id = iv_id iv_content = iv_ ).
    DATA(lv_short) = iv_.
    IF strlen( lv_short ) > 200.
      lv_short = lv_short(200) && '...'.
    ENDIF.
    send( |{ gv_dim }> { lv_short }{ gv_reset }{ c_crlf }| ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~out.
    add_entry( iv_level = 1 iv_direction = 'OUT' iv_id = iv_id iv_content = iv_ ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~tool_call.
    mv_entry_id = mv_entry_id + 1.
    DATA(lv_id) = COND string( WHEN iv_call_id IS NOT INITIAL THEN iv_call_id
                               ELSE |call_{ mv_entry_id }| ).
    add_entry( iv_level = 2 iv_direction = 'TOOL_CALL'
               iv_id = lv_id iv_content = iv_tool_name iv_metadata = iv_arguments ).

    mv_last_tool = iv_tool_name.

    DATA(lv_args) = iv_arguments.
    IF strlen( lv_args ) > 80.
      lv_args = lv_args(80) && '...'.
    ENDIF.
    send( |{ gv_dim }{ gv_cyan }[{ iv_tool_name }]{ gv_reset }{ gv_dim } { lv_args }{ gv_reset }{ c_crlf }| ).

    " For create_doc/save_document, show content
    IF iv_tool_name = 'create_doc' OR iv_tool_name = 'save_document'.
      show_doc_content( iv_arguments ).
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_trace~tool_result.
    DATA lv_meta TYPE string.
    lv_meta = COND #( WHEN iv_success = abap_true THEN '{"ok":true}' ELSE '{"ok":false}' ).
    add_entry( iv_level = 2 iv_direction = 'TOOL_RESULT'
               iv_id = iv_call_id iv_content = iv_result
               iv_duration = iv_duration iv_metadata = lv_meta ).
    DATA(lv_result) = iv_result.
    IF strlen( lv_result ) > 120.
      lv_result = lv_result(120) && '...'.
    ENDIF.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_result WITH ' '.
    DATA(lv_color) = COND string( WHEN iv_success = abap_true THEN gv_dim ELSE gv_red ).
    DATA(lv_dur) = COND string( WHEN iv_duration > 0 THEN | ({ iv_duration }ms)| ELSE '' ).
    send( |{ lv_color }  -> { lv_result }{ lv_dur }{ gv_reset }{ c_crlf }| ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~error.
    DATA(lv_content) = |{ iv_context }: { iv_error }|.
    IF ix_ IS BOUND.
      lv_content = lv_content && | [{ ix_->get_text( ) }]|.
    ENDIF.
    add_entry( iv_level = 1 iv_direction = 'ERROR' iv_content = lv_content ).
    send( |{ gv_red }ERROR: { lv_content }{ gv_reset }{ c_crlf }| ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~timing.
    add_entry( iv_level = 2 iv_direction = 'TIMING' iv_content = iv_operation iv_duration = iv_duration ).
    send( |{ gv_dim }[{ iv_operation }] { iv_duration }ms{ gv_reset }{ c_crlf }| ).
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

  METHOD zif_llm_00_trace~get_as_json.
    rv_ = '{"session_id":"' && mv_session_id && '","entries":' &&
          zcl_llm_00_json=>to_json( mt_entries ) && '}'.
  ENDMETHOD.

  METHOD zif_llm_00_trace~get_as_markdown.
    rv_ = '# Trace'.
  ENDMETHOD.

  METHOD zif_llm_00_trace~persist_to_bin.
    rv_success = abap_false.
  ENDMETHOD.

  METHOD zif_llm_00_trace~persist_to_file.
    rv_success = abap_false.
  ENDMETHOD.

  METHOD zif_llm_00_trace~load_from_bin.
    rv_success = abap_false.
  ENDMETHOD.

  METHOD zif_llm_00_trace~load_from_file.
    rv_success = abap_false.
  ENDMETHOD.

ENDCLASS.