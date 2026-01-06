*&---------------------------------------------------------------------*
*& Report ZLLM_00_RESEARCH_DEMO
*& Research Agent Demo - Session Tracking
*&---------------------------------------------------------------------*
REPORT zllm_00_research_demo.

PARAMETERS:
  p_mode   TYPE c LENGTH 10 DEFAULT 'RUN' AS LISTBOX VISIBLE LENGTH 15,
  p_bin    TYPE string LOWER CASE,
  p_env    TYPE string DEFAULT 'DEFAULT.env' LOWER CASE,
  p_quest  TYPE string LOWER CASE DEFAULT 'How does Vertex tax work?',
  p_sessid TYPE string LOWER CASE,
  p_maxitr TYPE i DEFAULT 15.

* ALV layout
PARAMETERS: p_layout TYPE salv_s_layout_info-layout.

*----------------------------------------------------------------------*
* ALV Handler Class
*----------------------------------------------------------------------*
CLASS lcl_handler DEFINITION.
  PUBLIC SECTION.
    TYPES: BEGIN OF ts_alv,
             session_id TYPE string,
             status     TYPE string,
             question   TYPE string,
             created_at TYPE timestampl,
           END OF ts_alv.
    TYPES tt_alv TYPE STANDARD TABLE OF ts_alv WITH DEFAULT KEY.

    CLASS-DATA mt_alv TYPE tt_alv.
    CLASS-DATA mo_alv TYPE REF TO zcl_eui_alv.

    CLASS-METHODS run_list.
    CLASS-METHODS on_double_click FOR EVENT double_click OF cl_gui_alv_grid
      IMPORTING e_row e_column es_row_no.
    CLASS-METHODS on_toolbar FOR EVENT toolbar OF cl_gui_alv_grid
      IMPORTING e_object e_interactive.
    CLASS-METHODS on_user_command FOR EVENT user_command OF cl_gui_alv_grid
      IMPORTING e_ucomm.
ENDCLASS.

CLASS lcl_handler IMPLEMENTATION.
  METHOD run_list.
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lt_sessions) = lo_store->list( iv_max = 100 ).

    CLEAR mt_alv.
    LOOP AT lt_sessions INTO DATA(ls_s).
      APPEND VALUE #(
        session_id = ls_s-session_id
        status     = ls_s-status
        question   = ls_s-question
        created_at = ls_s-created_at
      ) TO mt_alv.
    ENDLOOP.

    DATA(lt_toolbar) = VALUE ttb_button(
      ( function = 'ZREFRESH' icon = icon_refresh   text = 'Refresh'  quickinfo = 'Refresh list' )
      ( function = 'ZSEP01'   butn_type = 3 )
      ( function = 'ZVIEW'    icon = icon_display   text = 'View'     quickinfo = 'View session details' )
      ( function = 'ZHTML'    icon = icon_htm       text = 'as HTML'  quickinfo = 'Export as HTML' )
      ( function = 'ZSEP02'   butn_type = 3 )
      ( function = 'ZDELETE'  icon = icon_delete    text = 'Delete'   quickinfo = 'Delete selected session' )
    ).

    DATA(lt_cat) = VALUE lvc_t_fcat(
      ( fieldname = 'SESSION_ID' coltext = 'Session ID'  col_pos = 1 outputlen = 50 hotspot = 'X' )
      ( fieldname = 'STATUS'     coltext = 'Status'      col_pos = 2 outputlen = 15 )
      ( fieldname = 'QUESTION'   coltext = 'Question'    col_pos = 3 outputlen = 80 )
      ( fieldname = 'CREATED_AT' coltext = 'Created'     col_pos = 4 outputlen = 20 )
    ).

    mo_alv = NEW #(
      ir_table       = REF #( mt_alv )
      it_mod_catalog = lt_cat
      it_toolbar     = lt_toolbar
      is_variant     = VALUE #( report = sy-repid handle = '0100' variant = p_layout )
    ).

    mo_alv->show( io_handler = NEW lcl_handler( ) ).
  ENDMETHOD.

  METHOD on_double_click.
    DATA(lr_row) = REF #( mt_alv[ e_row-index ] OPTIONAL ).
    IF lr_row IS NOT BOUND.
      RETURN.
    ENDIF.

    " Load and display the session
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( lr_row->session_id ).
    IF lo_session IS NOT BOUND.
      RETURN.
    ENDIF.

    DATA(lv_md) = lo_session->to_markdown( ).
    DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( lv_md ).
    cl_demo_output=>set_mode( cl_demo_output=>html_mode ).
    cl_demo_output=>display_html( lv_html ).
  ENDMETHOD.

  METHOD on_toolbar.
    " Toolbar handled via constructor
  ENDMETHOD.

  METHOD on_user_command.
    mo_alv->get_grid( )->get_selected_rows( IMPORTING et_index_rows = DATA(lt_sel) ).

    CASE e_ucomm.
      WHEN 'ZREFRESH'.
        DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
        DATA(lt_sessions) = lo_store->list( iv_max = 100 ).
        CLEAR mt_alv.
        LOOP AT lt_sessions INTO DATA(ls_s).
          APPEND VALUE #(
            session_id = ls_s-session_id
            status     = ls_s-status
            question   = ls_s-question
            created_at = ls_s-created_at
          ) TO mt_alv.
        ENDLOOP.
        mo_alv->get_grid( )->refresh_table_display( ).

      WHEN 'ZVIEW' OR 'ZHTML'.
        IF lt_sel IS INITIAL.
          MESSAGE 'Select a session first' TYPE 'I'.
          RETURN.
        ENDIF.
        DATA(lr_row) = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
        IF lr_row IS NOT BOUND.
          RETURN.
        ENDIF.
        lo_store = zcl_llm_00_session_store=>get_instance( ).
        DATA(lo_session) = lo_store->load( lr_row->session_id ).
        IF lo_session IS NOT BOUND.
          MESSAGE 'Session not found' TYPE 'I'.
          RETURN.
        ENDIF.
        DATA(lv_md) = lo_session->to_markdown( ).
        DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( lv_md ).
        cl_demo_output=>set_mode( cl_demo_output=>html_mode ).
        cl_demo_output=>display_html( lv_html ).

      WHEN 'ZDELETE'.
        IF lt_sel IS INITIAL.
          MESSAGE 'Select a session first' TYPE 'I'.
          RETURN.
        ENDIF.
        lr_row = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
        IF lr_row IS NOT BOUND.
          RETURN.
        ENDIF.
        lo_store = zcl_llm_00_session_store=>get_instance( ).
        lo_store->delete( lr_row->session_id ).
        " Refresh
        lt_sessions = lo_store->list( iv_max = 100 ).
        CLEAR mt_alv.
        LOOP AT lt_sessions INTO ls_s.
          APPEND VALUE #(
            session_id = ls_s-session_id
            status     = ls_s-status
            question   = ls_s-question
            created_at = ls_s-created_at
          ) TO mt_alv.
        ENDLOOP.
        mo_alv->get_grid( )->refresh_table_display( ).
        MESSAGE 'Session deleted' TYPE 'S'.
    ENDCASE.
  ENDMETHOD.
ENDCLASS.

*----------------------------------------------------------------------*
INITIALIZATION.
  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING
      id     = 'P_MODE'
      values = VALUE vrm_values(
        ( key = 'RUN'    text = 'Run Investigation' )
        ( key = 'LIST'   text = 'List Sessions' )
        ( key = 'LOAD'   text = 'Load Session' )
        ( key = 'EXPORT' text = 'Export Markdown' )
      ).
  p_bin = |$ZRAY_{ sy-uname }|.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_layout.
  p_layout = cl_salv_layout_service=>f4_layouts(
    s_key    = VALUE #( report = sy-repid handle = '0100' )
    restrict = if_salv_c_layout=>restrict_none )-layout.

*----------------------------------------------------------------------*
START-OF-SELECTION.
  TRY.
      CASE p_mode.
        WHEN 'RUN'.
          PERFORM run_investigation.
        WHEN 'LIST'.
          lcl_handler=>run_list( ).
        WHEN 'LOAD'.
          PERFORM load_session.
        WHEN 'EXPORT'.
          PERFORM export_markdown.
      ENDCASE.
    CATCH cx_root INTO DATA(lx_err).
      cl_demo_output=>begin_section( 'Error' ).
      cl_demo_output=>write( lx_err->get_text( ) ).
      cl_demo_output=>display( ).
  ENDTRY.

*----------------------------------------------------------------------*
FORM run_investigation.
  DATA lo_llm TYPE REF TO zif_llm_00_llm_lazy.

  " Create LLM from .env file
  DATA(lo_file) = zcl_llm_00_file_bin=>new(
    iv_bin  = p_bin
    iv_name = p_env
  ).
  lo_llm = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).

  " Create trace handler
  DATA(lo_trace) = zcl_llm_00_trace=>new(
    iv_level   = 2
    iv_console = abap_true
  ).

  " Create agent
  DATA(lo_agent) = zcl_llm_00_research_agent=>new(
    io_llm   = lo_llm
    io_trace = lo_trace
  ).

  cl_demo_output=>begin_section( 'Starting Investigation' ).
  cl_demo_output=>write( |Question: { p_quest }| ).
  cl_demo_output=>write( |Max iterations: { p_maxitr }| ).

  " Run investigation
  DATA(ls_result) = lo_agent->investigate(
    iv_question       = p_quest
    iv_max_iterations = p_maxitr
  ).

  " Results summary
  cl_demo_output=>begin_section( 'Investigation Complete' ).
  cl_demo_output=>write( |Session ID: { ls_result-session_id }| ).
  DATA(lv_success) = COND string( WHEN ls_result-success = abap_true THEN 'Yes' ELSE 'No' ).
  cl_demo_output=>write( |Success: { lv_success }| ).
  cl_demo_output=>write( |Iterations: { ls_result-iterations }| ).
  cl_demo_output=>write( |Tool Calls: { ls_result-tool_calls }| ).

  IF ls_result-error IS NOT INITIAL.
    cl_demo_output=>write( |Error: { ls_result-error }| ).
  ENDIF.

  " Answer as rendered markdown
  cl_demo_output=>begin_section( 'Answer' ).
  DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( ls_result-answer ).
  cl_demo_output=>write_html( lv_html ).

  " Findings
  IF ls_result-findings IS NOT INITIAL.
    cl_demo_output=>begin_section( |Findings ({ lines( ls_result-findings ) })| ).
    LOOP AT ls_result-findings INTO DATA(ls_f).
      cl_demo_output=>write( |[{ ls_f-category }] { ls_f-title }| ).
      cl_demo_output=>write( ls_f-description ).
      cl_demo_output=>line( ).
    ENDLOOP.
  ENDIF.

  " Artifacts
  IF ls_result-artifacts IS NOT INITIAL.
    cl_demo_output=>begin_section( |Artifacts ({ lines( ls_result-artifacts ) })| ).
    LOOP AT ls_result-artifacts INTO DATA(ls_a).
      cl_demo_output=>write( |=== { ls_a-name } ({ ls_a-type }) ===| ).
      DATA(lv_art_html) = zcl_llm_00_markdown=>new( )->text( ls_a-content ).
      cl_demo_output=>write_html( lv_art_html ).
      cl_demo_output=>line( ).
    ENDLOOP.
  ENDIF.

  cl_demo_output=>display( ).
ENDFORM.

*----------------------------------------------------------------------*
FORM load_session.
  IF p_sessid IS INITIAL.
    cl_demo_output=>write( 'Please provide Session ID in P_SESSID' ).
    cl_demo_output=>display( ).
    RETURN.
  ENDIF.

  DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
  DATA(lo_session) = lo_store->load( p_sessid ).

  IF lo_session IS NOT BOUND.
    cl_demo_output=>write( |Session not found: { p_sessid }| ).
    cl_demo_output=>display( ).
    RETURN.
  ENDIF.

  DATA(ls_data) = lo_session->get_data( ).
  DATA lv_nl TYPE string.
  lv_nl = cl_abap_char_utilities=>newline.

  " Build markdown
  DATA lv_md TYPE string.
  lv_md = '# Session: ' && ls_data-session_id && lv_nl && lv_nl.
  lv_md = lv_md && '**Question:** ' && ls_data-question && lv_nl && lv_nl.
  lv_md = lv_md && '**Status:** ' && ls_data-status && lv_nl && lv_nl.
  lv_md = lv_md && '**Tool Calls:** ' && ls_data-total_tool_calls.
  lv_md = lv_md && '  **Duration:** ' && ls_data-total_duration && 'ms' && lv_nl && lv_nl.

  " Hyper runs hierarchy
  lv_md = lv_md && '## Hypervisor Runs' && lv_nl && lv_nl.
  LOOP AT ls_data-hyper_runs INTO DATA(ls_run).
    lv_md = lv_md && '### Run #' && ls_run-hyper_id && ' - ' && ls_run-verdict && lv_nl && lv_nl.
    lv_md = lv_md && '- Iterations: ' && ls_run-executor-iterations && lv_nl.
    DATA(lv_tc_cnt) = lines( ls_run-executor-tool_calls ).
    lv_md = lv_md && '- Tool Calls: ' && lv_tc_cnt && lv_nl && lv_nl.

    " Tool calls as list
    IF ls_run-executor-tool_calls IS NOT INITIAL.
      lv_md = lv_md && '**Tools:**' && lv_nl.
      LOOP AT ls_run-executor-tool_calls INTO DATA(ls_tc).
        lv_md = lv_md && '- `' && ls_tc-tool_name && '` (' && ls_tc-duration && 'ms)' && lv_nl.
      ENDLOOP.
      lv_md = lv_md && lv_nl.
    ENDIF.

    " Findings in run
    IF ls_run-executor-findings IS NOT INITIAL.
      lv_md = lv_md && '**Findings:**' && lv_nl.
      LOOP AT ls_run-executor-findings INTO DATA(ls_fr).
        lv_md = lv_md && '- [' && ls_fr-category && '] ' && ls_fr-title && lv_nl.
      ENDLOOP.
      lv_md = lv_md && lv_nl.
    ENDIF.
  ENDLOOP.

  " Answer
  IF ls_data-answer IS NOT INITIAL.
    lv_md = lv_md && '## Final Answer' && lv_nl && lv_nl && ls_data-answer && lv_nl.
  ENDIF.

  cl_demo_output=>begin_section( 'Session Details' ).
  DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( lv_md ).
  cl_demo_output=>write_html( lv_html ).
  cl_demo_output=>display( ).
ENDFORM.

*----------------------------------------------------------------------*
FORM export_markdown.
  IF p_sessid IS INITIAL.
    cl_demo_output=>write( 'Please provide Session ID in P_SESSID' ).
    cl_demo_output=>display( ).
    RETURN.
  ENDIF.

  DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
  DATA(lo_session) = lo_store->load( p_sessid ).

  IF lo_session IS NOT BOUND.
    cl_demo_output=>write( |Session not found: { p_sessid }| ).
    cl_demo_output=>display( ).
    RETURN.
  ENDIF.

  DATA(lv_md) = lo_session->to_markdown( ).

  " Render markdown as HTML
  cl_demo_output=>begin_section( 'Session Export (Rendered)' ).
  DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( lv_md ).
  cl_demo_output=>write_html( lv_html ).

  " Also show raw markdown
  cl_demo_output=>begin_section( 'Raw Markdown' ).
  cl_demo_output=>write( lv_md ).
  cl_demo_output=>display( ).
ENDFORM.
