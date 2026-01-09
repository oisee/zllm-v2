*&---------------------------------------------------------------------*
*& Report ZLLM_00_RESEARCH_DEMO
*& Research Agent Demo - Session Tracking (OOP Refactored)
*&---------------------------------------------------------------------*
REPORT zllm_00_research_demo.

TABLES: sscrfields.

* Function keys for selection screen
SELECTION-SCREEN FUNCTION KEY 1.

PARAMETERS:
  p_mode   TYPE c LENGTH 10 DEFAULT 'RUN' AS LISTBOX VISIBLE LENGTH 15,
  p_bin    TYPE string LOWER CASE,
  p_env    TYPE string DEFAULT 'DEFAULT.ENV' LOWER CASE,
  p_quest  TYPE string LOWER CASE DEFAULT 'How does Vertex tax work?',
  p_pkg    TYPE string LOWER CASE,
  p_sessid TYPE string LOWER CASE,
  p_hint   TYPE string LOWER CASE,
  p_maxitr TYPE i DEFAULT 15,
  p_debug  TYPE abap_bool AS CHECKBOX DEFAULT abap_false.

PARAMETERS: p_layout TYPE salv_s_layout_info-layout.

*----------------------------------------------------------------------*
* ALV Handler Class (defined first - referenced by lcl_app)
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

    CLASS-METHODS run_list RAISING zcx_s.
    CLASS-METHODS on_double_click FOR EVENT double_click OF cl_gui_alv_grid
      IMPORTING e_row e_column es_row_no.
    CLASS-METHODS on_toolbar FOR EVENT toolbar OF cl_gui_alv_grid
      IMPORTING e_object e_interactive.
    CLASS-METHODS on_user_command FOR EVENT user_command OF cl_gui_alv_grid
      IMPORTING e_ucomm.

  PRIVATE SECTION.
    CLASS-METHODS refresh_list RAISING zcx_s.
    CLASS-METHODS view_session
      IMPORTING iv_session_id TYPE string
      RAISING   zcx_s.
ENDCLASS.

CLASS lcl_handler IMPLEMENTATION.
  METHOD run_list.
    refresh_list( ).

    DATA(lt_toolbar) = VALUE ttb_button(
      ( function = 'ZREFRESH' icon = icon_refresh text = 'Refresh' quickinfo = 'Refresh list' )
      ( function = 'ZSEP01'   butn_type = 3 )
      ( function = 'ZVIEW'    icon = icon_display text = 'View'    quickinfo = 'View session details' )
      ( function = 'ZHTML'    icon = icon_htm     text = 'as HTML' quickinfo = 'Export as HTML' )
      ( function = 'ZSEP02'   butn_type = 3 )
      ( function = 'ZDELETE'  icon = icon_delete  text = 'Delete'  quickinfo = 'Delete selected session' )
    ).

    DATA(lt_cat) = VALUE lvc_t_fcat(
      ( fieldname = 'SESSION_ID' coltext = 'Session ID' col_pos = 1 outputlen = 50 hotspot = 'X' )
      ( fieldname = 'STATUS'     coltext = 'Status'     col_pos = 2 outputlen = 15 )
      ( fieldname = 'QUESTION'   coltext = 'Question'   col_pos = 3 outputlen = 80 )
      ( fieldname = 'CREATED_AT' coltext = 'Created'    col_pos = 4 outputlen = 20 )
    ).

    mo_alv = NEW #(
      ir_table       = REF #( mt_alv )
      it_mod_catalog = lt_cat
      it_toolbar     = lt_toolbar
      is_variant     = VALUE #( report = sy-repid handle = '0100' variant = p_layout )
    ).

    mo_alv->show( io_handler = NEW lcl_handler( ) ).
  ENDMETHOD.

  METHOD refresh_list.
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
  ENDMETHOD.

  METHOD view_session.
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( iv_session_id ).
    IF lo_session IS NOT BOUND.
      MESSAGE 'Session not found' TYPE 'I'.
      RETURN.
    ENDIF.

    DATA(lv_md) = lo_session->to_markdown( ).
    DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( lv_md ).
    cl_demo_output=>set_mode( cl_demo_output=>html_mode ).
    cl_demo_output=>display_html( lv_html ).
  ENDMETHOD.

  METHOD on_double_click.
    DATA(lr_row) = REF #( mt_alv[ e_row-index ] OPTIONAL ).
    IF lr_row IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        view_session( lr_row->session_id ).
      CATCH zcx_s INTO DATA(lx_err).
        MESSAGE lx_err->get_text( ) TYPE 'E'.
    ENDTRY.
  ENDMETHOD.

  METHOD on_toolbar.
  ENDMETHOD.

  METHOD on_user_command.
    mo_alv->get_grid( )->get_selected_rows( IMPORTING et_index_rows = DATA(lt_sel) ).

    TRY.
        CASE e_ucomm.
          WHEN 'ZREFRESH'.
            refresh_list( ).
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
            view_session( lr_row->session_id ).

          WHEN 'ZDELETE'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a session first' TYPE 'I'.
              RETURN.
            ENDIF.
            lr_row = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
            IF lr_row IS NOT BOUND.
              RETURN.
            ENDIF.
            DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
            lo_store->delete( lr_row->session_id ).
            refresh_list( ).
            mo_alv->get_grid( )->refresh_table_display( ).
            MESSAGE 'Session deleted' TYPE 'S'.
        ENDCASE.
      CATCH zcx_s INTO DATA(lx_err).
        MESSAGE lx_err->get_text( ) TYPE 'E'.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

*----------------------------------------------------------------------*
* Main Application Class
*----------------------------------------------------------------------*
CLASS lcl_app DEFINITION.
  PUBLIC SECTION.
    METHODS constructor
      IMPORTING iv_bin    TYPE string
                iv_env    TYPE string
                iv_quest  TYPE string
                iv_pkg    TYPE string
                iv_sessid TYPE string
                iv_hint   TYPE string
                iv_maxitr TYPE i
                iv_debug  TYPE abap_bool.

    METHODS run
      IMPORTING iv_mode TYPE c
      RAISING   zcx_s.

    METHODS run_investigation RAISING zcx_s.
    METHODS continue_investigation RAISING zcx_s.
    METHODS load_session RAISING zcx_s.
    METHODS export_markdown RAISING zcx_s.
    METHODS get_trace RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_trace.

  PRIVATE SECTION.
    DATA mv_bin    TYPE string.
    DATA mv_env    TYPE string.
    DATA mv_quest  TYPE string.
    DATA mv_pkg    TYPE string.
    DATA mv_sessid TYPE string.
    DATA mv_hint   TYPE string.
    DATA mv_maxitr TYPE i.
    DATA mv_debug  TYPE abap_bool.
    DATA mo_trace  TYPE REF TO zif_llm_00_trace.

    METHODS create_llm
      RETURNING VALUE(ro_llm) TYPE REF TO zif_llm_00_llm_lazy
      RAISING   zcx_s.
ENDCLASS.

CLASS lcl_app IMPLEMENTATION.
  METHOD constructor.
    mv_bin    = iv_bin.
    mv_env    = iv_env.
    mv_quest  = iv_quest.
    mv_pkg    = iv_pkg.
    mv_sessid = iv_sessid.
    mv_hint   = iv_hint.
    mv_maxitr = iv_maxitr.
    mv_debug  = iv_debug.
  ENDMETHOD.

  METHOD run.
    CASE iv_mode.
      WHEN 'RUN'.
        run_investigation( ).
      WHEN 'CONTINUE'.
        continue_investigation( ).
      WHEN 'LIST'.
        lcl_handler=>run_list( ).
      WHEN 'LOAD'.
        load_session( ).
      WHEN 'EXPORT'.
        export_markdown( ).
    ENDCASE.
  ENDMETHOD.

  METHOD create_llm.
    DATA(lo_file) = zcl_llm_00_file_bin=>new(
      iv_bin  = mv_bin
      iv_name = mv_env
    ).
    ro_llm = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
  ENDMETHOD.

  METHOD run_investigation.
    DATA(lo_llm) = create_llm( ).

    DATA(lv_trace_level) = COND i( WHEN mv_debug = abap_true THEN 3 ELSE 2 ).
    mo_trace = zcl_llm_00_trace=>new(
      iv_level   = lv_trace_level
      iv_console = abap_true
    ).

    " Enable HTTP-level debug tracing (captures raw request/response)
    IF mv_debug = abap_true.
      zcl_llm_00_llm_response=>_debug(
        iv_ = abap_true
        io_ = mo_trace
      ).
      " Enable callstack capture on ZCX_S raise
      zcx_s=>_debug( abap_true ).
    ENDIF.

    DATA lt_packages TYPE string_table.
    IF mv_pkg IS NOT INITIAL.
      APPEND mv_pkg TO lt_packages.
    ENDIF.

    DATA(lo_agent) = zcl_llm_00_research_agent=>new(
      io_llm      = lo_llm
      io_trace    = mo_trace
      it_packages = lt_packages
    ).

    cl_demo_output=>begin_section( 'Starting Investigation' ).
    cl_demo_output=>write( |Question: { mv_quest }| ).
    cl_demo_output=>write( |Max iterations: { mv_maxitr }| ).

    DATA(ls_result) = lo_agent->investigate(
      iv_question       = mv_quest
      iv_max_iterations = mv_maxitr
    ).

    " Check if paused due to max iterations
    DATA(lv_paused) = xsdbool( ls_result-answer = 'Max iterations reached' ).
    IF lv_paused = abap_true.
      cl_demo_output=>begin_section( 'Investigation PAUSED (Max Iterations)' ).
    ELSE.
      cl_demo_output=>begin_section( 'Investigation Complete' ).
    ENDIF.

    cl_demo_output=>write( |Session ID: { ls_result-session_id }| ).
    DATA(lv_success) = COND string( WHEN ls_result-success = abap_true THEN 'Yes' ELSE 'No' ).
    cl_demo_output=>write( |Success: { lv_success }| ).
    cl_demo_output=>write( |Iterations: { ls_result-iterations }| ).
    cl_demo_output=>write( |Tool Calls: { ls_result-tool_calls }| ).

    IF ls_result-error IS NOT INITIAL.
      cl_demo_output=>write( |Error: { ls_result-error }| ).
    ENDIF.

    " Show plan status
    DATA(lo_session) = lo_agent->get_session( ).
    IF lo_session IS BOUND.
      DATA(lt_plan) = lo_session->get_plan( ).
      IF lt_plan IS NOT INITIAL.
        cl_demo_output=>begin_section( 'Plan Status' ).
        DATA lv_done TYPE i.
        DATA lv_pending TYPE i.
        LOOP AT lt_plan INTO DATA(ls_p).
          DATA(lv_mark) = SWITCH string( ls_p-status
            WHEN 'completed'   THEN '[x]'
            WHEN 'in_progress' THEN '[>]'
            WHEN 'blocked'     THEN '[!]'
            ELSE               '[ ]' ).
          cl_demo_output=>write( |{ lv_mark } { ls_p-content }| ).
          IF ls_p-status = 'completed'.
            lv_done = lv_done + 1.
          ELSE.
            lv_pending = lv_pending + 1.
          ENDIF.
        ENDLOOP.
        cl_demo_output=>write( |Progress: { lv_done }/{ lines( lt_plan ) } completed| ).
      ENDIF.
    ENDIF.

    " Interactive continuation if paused
    IF lv_paused = abap_true.
      " Build plan status text for popup
      DATA lv_plan_text TYPE string.
      lv_plan_text = |Investigation paused after { ls_result-iterations } iterations.\n\n|.
      lv_plan_text = lv_plan_text && |Plan Status ({ lv_done }/{ lines( lt_plan ) } completed):\n|.
      LOOP AT lt_plan INTO ls_p.
        DATA(lv_st) = SWITCH string( ls_p-status
          WHEN 'completed'   THEN '[DONE]'
          WHEN 'in_progress' THEN '[WORKING]'
          ELSE               '[PENDING]' ).
        lv_plan_text = lv_plan_text && |{ lv_st } { ls_p-content }\n|.
      ENDLOOP.

      " Show popup with options
      DATA lv_answer TYPE c LENGTH 1.
      CALL FUNCTION 'POPUP_TO_CONFIRM'
        EXPORTING
          titlebar              = 'Max Iterations Reached'
          text_question         = lv_plan_text
          text_button_1         = 'Continue'
          icon_button_1         = 'ICON_NEXT_OBJECT'
          text_button_2         = 'Stop'
          icon_button_2         = 'ICON_CANCEL'
          default_button        = '1'
          display_cancel_button = 'X'
        IMPORTING
          answer                = lv_answer.

      CASE lv_answer.
        WHEN '1'. " Continue
          " Ask for optional hint
          DATA lv_hint TYPE string.
          cl_demo_output=>display( ). " Flush current output

          DATA lv_hint_input TYPE string.
          CALL FUNCTION 'POPUP_TO_GET_ONE_VALUE'
            EXPORTING
              textline1   = 'Enter guidance hint (optional):'
              titel       = 'Continue Investigation'
              valuelength = 100
            IMPORTING
              value1      = lv_hint_input.

          " Continue with hint
          mv_sessid = ls_result-session_id.
          mv_hint   = lv_hint_input.
          continue_investigation( ).
          RETURN. " Skip normal display since continue shows its own

        WHEN '2'. " Stop
          cl_demo_output=>begin_section( 'Investigation Stopped' ).
          cl_demo_output=>write( |Session saved: { ls_result-session_id }| ).
          cl_demo_output=>write( 'Use CONTINUE mode later to resume.' ).

        WHEN 'A'. " Cancel - give hint only
          cl_demo_output=>begin_section( 'How to Continue Later' ).
          cl_demo_output=>write( |Session ID: { ls_result-session_id }| ).
          cl_demo_output=>write( |1. Set P_MODE = "CONTINUE"| ).
          cl_demo_output=>write( |2. Set P_SESSID = "{ ls_result-session_id }"| ).
          cl_demo_output=>write( |3. Optionally set P_HINT| ).
      ENDCASE.
    ENDIF.

    cl_demo_output=>begin_section( 'Answer' ).
    DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( ls_result-answer ).
    cl_demo_output=>write_html( lv_html ).

    IF ls_result-findings IS NOT INITIAL.
      cl_demo_output=>begin_section( |Findings ({ lines( ls_result-findings ) })| ).
      LOOP AT ls_result-findings INTO DATA(ls_f).
        cl_demo_output=>write( |[{ ls_f-category }] { ls_f-title }| ).
        cl_demo_output=>write( ls_f-description ).
        cl_demo_output=>line( ).
      ENDLOOP.
    ENDIF.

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
  ENDMETHOD.

  METHOD load_session.
    IF mv_sessid IS INITIAL.
      cl_demo_output=>write( 'Please provide Session ID in P_SESSID' ).
      cl_demo_output=>display( ).
      RETURN.
    ENDIF.

    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( mv_sessid ).

    IF lo_session IS NOT BOUND.
      cl_demo_output=>write( |Session not found: { mv_sessid }| ).
      cl_demo_output=>display( ).
      RETURN.
    ENDIF.

    DATA(ls_data) = lo_session->get_data( ).
    DATA(lv_nl) = cl_abap_char_utilities=>newline.

    DATA lv_md TYPE string.
    lv_md = '# Session: ' && ls_data-session_id && lv_nl && lv_nl.
    lv_md = lv_md && '**Question:** ' && ls_data-question && lv_nl && lv_nl.
    lv_md = lv_md && '**Status:** ' && ls_data-status && lv_nl && lv_nl.
    lv_md = lv_md && '**Tool Calls:** ' && ls_data-total_tool_calls.
    lv_md = lv_md && '  **Duration:** ' && ls_data-total_duration && 'ms' && lv_nl && lv_nl.

    lv_md = lv_md && '## Hypervisor Runs' && lv_nl && lv_nl.
    LOOP AT ls_data-hyper_runs INTO DATA(ls_run).
      lv_md = lv_md && '### Run #' && ls_run-hyper_id && ' - ' && ls_run-verdict && lv_nl && lv_nl.
      lv_md = lv_md && '- Iterations: ' && ls_run-executor-iterations && lv_nl.
      DATA(lv_tc_cnt) = lines( ls_run-executor-tool_calls ).
      lv_md = lv_md && '- Tool Calls: ' && lv_tc_cnt && lv_nl && lv_nl.

      IF ls_run-executor-tool_calls IS NOT INITIAL.
        lv_md = lv_md && '**Tools:**' && lv_nl.
        LOOP AT ls_run-executor-tool_calls INTO DATA(ls_tc).
          lv_md = lv_md && '- `' && ls_tc-tool_name && '` (' && ls_tc-duration && 'ms)' && lv_nl.
        ENDLOOP.
        lv_md = lv_md && lv_nl.
      ENDIF.

      IF ls_run-executor-findings IS NOT INITIAL.
        lv_md = lv_md && '**Findings:**' && lv_nl.
        LOOP AT ls_run-executor-findings INTO DATA(ls_fr).
          lv_md = lv_md && '- [' && ls_fr-category && '] ' && ls_fr-title && lv_nl.
        ENDLOOP.
        lv_md = lv_md && lv_nl.
      ENDIF.
    ENDLOOP.

    IF ls_data-answer IS NOT INITIAL.
      lv_md = lv_md && '## Final Answer' && lv_nl && lv_nl && ls_data-answer && lv_nl.
    ENDIF.

    cl_demo_output=>begin_section( 'Session Details' ).
    DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( lv_md ).
    cl_demo_output=>write_html( lv_html ).
    cl_demo_output=>display( ).
  ENDMETHOD.

  METHOD export_markdown.
    IF mv_sessid IS INITIAL.
      cl_demo_output=>write( 'Please provide Session ID in P_SESSID' ).
      cl_demo_output=>display( ).
      RETURN.
    ENDIF.

    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( mv_sessid ).

    IF lo_session IS NOT BOUND.
      cl_demo_output=>write( |Session not found: { mv_sessid }| ).
      cl_demo_output=>display( ).
      RETURN.
    ENDIF.

    DATA(lv_md) = lo_session->to_markdown( ).

    cl_demo_output=>begin_section( 'Session Export (Rendered)' ).
    DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( lv_md ).
    cl_demo_output=>write_html( lv_html ).

    cl_demo_output=>begin_section( 'Raw Markdown' ).
    cl_demo_output=>write( lv_md ).
    cl_demo_output=>display( ).
  ENDMETHOD.

  METHOD get_trace.
    ro_ = mo_trace.
  ENDMETHOD.

  METHOD continue_investigation.
    IF mv_sessid IS INITIAL.
      cl_demo_output=>write( 'Please provide Session ID in P_SESSID to continue' ).
      cl_demo_output=>display( ).
      RETURN.
    ENDIF.

    " Load existing session
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( mv_sessid ).
    IF lo_session IS NOT BOUND.
      cl_demo_output=>write( |Session not found: { mv_sessid }| ).
      cl_demo_output=>display( ).
      RETURN.
    ENDIF.

    DATA(ls_data) = lo_session->get_data( ).

    " Show current state before continuing
    cl_demo_output=>begin_section( 'Continuing Session' ).
    cl_demo_output=>write( |Session ID: { ls_data-session_id }| ).
    cl_demo_output=>write( |Question: { ls_data-question }| ).
    cl_demo_output=>write( |Status: { ls_data-status }| ).
    IF mv_hint IS NOT INITIAL.
      cl_demo_output=>write( |User hint: { mv_hint }| ).
    ENDIF.

    " Show current plan
    DATA(lt_plan) = lo_session->get_plan( ).
    IF lt_plan IS NOT INITIAL.
      cl_demo_output=>begin_section( 'Current Plan' ).
      LOOP AT lt_plan INTO DATA(ls_item).
        DATA(lv_marker) = SWITCH string( ls_item-status
          WHEN 'completed'   THEN '[x]'
          WHEN 'in_progress' THEN '[>]'
          WHEN 'blocked'     THEN '[!]'
          ELSE               '[ ]' ).
        cl_demo_output=>write( |{ lv_marker } { ls_item-content }| ).
      ENDLOOP.
    ENDIF.

    " Create LLM and trace
    DATA(lo_llm) = create_llm( ).
    DATA(lv_trace_level) = COND i( WHEN mv_debug = abap_true THEN 3 ELSE 2 ).
    mo_trace = zcl_llm_00_trace=>new( iv_level = lv_trace_level iv_console = abap_true ).

    IF mv_debug = abap_true.
      zcl_llm_00_llm_response=>_debug( iv_ = abap_true io_ = mo_trace ).
      zcx_s=>_debug( abap_true ).
    ENDIF.

    " Create agent with packages from session
    DATA lt_packages TYPE string_table.
    LOOP AT ls_data-packages INTO DATA(lv_pkg).
      APPEND lv_pkg TO lt_packages.
    ENDLOOP.

    DATA(lo_agent) = zcl_llm_00_research_agent=>new(
      io_llm      = lo_llm
      io_trace    = mo_trace
      it_packages = lt_packages
    ).

    " Continue investigation with loaded session
    DATA(ls_result) = lo_agent->continue(
      io_session        = lo_session
      iv_hint           = mv_hint
      iv_max_iterations = mv_maxitr
    ).

    " Display results
    cl_demo_output=>begin_section( 'Continuation Complete' ).
    cl_demo_output=>write( |Session ID: { ls_result-session_id }| ).
    DATA(lv_success) = COND string( WHEN ls_result-success = abap_true THEN 'Yes' ELSE 'No' ).
    cl_demo_output=>write( |Success: { lv_success }| ).
    cl_demo_output=>write( |Iterations: { ls_result-iterations }| ).
    cl_demo_output=>write( |Tool Calls: { ls_result-tool_calls }| ).

    IF ls_result-error IS NOT INITIAL.
      cl_demo_output=>write( |Error: { ls_result-error }| ).
    ENDIF.

    cl_demo_output=>begin_section( 'Answer' ).
    DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( ls_result-answer ).
    cl_demo_output=>write_html( lv_html ).

    cl_demo_output=>display( ).
  ENDMETHOD.
ENDCLASS.

*----------------------------------------------------------------------*
INITIALIZATION.
  sscrfields-functxt_01 = '@0S@Browse Sessions'.

  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING
      id     = 'P_MODE'
      values = VALUE vrm_values(
        ( key = 'RUN'      text = 'Run Investigation' )
        ( key = 'CONTINUE' text = 'Continue Session' )
        ( key = 'LIST'     text = 'List Sessions' )
        ( key = 'LOAD'     text = 'Load Session' )
        ( key = 'EXPORT'   text = 'Export Markdown' )
      ).
  p_bin = |$ZRAY_{ sy-uname }|.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_layout.
  p_layout = cl_salv_layout_service=>f4_layouts(
    s_key    = VALUE #( report = sy-repid handle = '0100' )
    restrict = if_salv_c_layout=>restrict_none )-layout.

AT SELECTION-SCREEN.
  CASE sy-ucomm.
    WHEN 'FC01'.
      " Launch session browser
      SUBMIT zllm_00_session_browser VIA SELECTION-SCREEN AND RETURN.
  ENDCASE.

*----------------------------------------------------------------------*
START-OF-SELECTION.
  DATA(lo_app) = NEW lcl_app(
    iv_bin    = p_bin
    iv_env    = p_env
    iv_quest  = p_quest
    iv_pkg    = p_pkg
    iv_sessid = p_sessid
    iv_hint   = p_hint
    iv_maxitr = p_maxitr
    iv_debug  = p_debug
  ).

  TRY.
      lo_app->run( p_mode ).
    CATCH zcx_s INTO DATA(lx_s).
      cl_demo_output=>begin_section( 'Error (ZCX_S)' ).
      cl_demo_output=>write( lx_s->get_text( ) ).
      " Show callstack if captured
      DATA(lv_callstack) = zcx_s=>get_callstack_text( ).
      IF lv_callstack IS NOT INITIAL.
        cl_demo_output=>begin_section( 'Call Stack' ).
        cl_demo_output=>write( lv_callstack ).
      ENDIF.
      " Show trace entries if available
      DATA(lo_trace) = lo_app->get_trace( ).
      IF lo_trace IS BOUND.
        cl_demo_output=>begin_section( 'Trace Log' ).
        DATA(lv_trace_md) = lo_trace->get_as_markdown( ).
        IF lv_trace_md IS NOT INITIAL.
          DATA(lv_trace_html) = zcl_llm_00_markdown=>new( )->text( lv_trace_md ).
          cl_demo_output=>write_html( lv_trace_html ).
        ENDIF.
      ENDIF.
      cl_demo_output=>display( ).
    CATCH cx_root INTO DATA(lx_err).
      cl_demo_output=>begin_section( 'Error' ).
      cl_demo_output=>write( lx_err->get_text( ) ).
      " Show trace entries if available
      lo_trace = lo_app->get_trace( ).
      IF lo_trace IS BOUND.
        cl_demo_output=>begin_section( 'Trace Log' ).
        lv_trace_md = lo_trace->get_as_markdown( ).
        IF lv_trace_md IS NOT INITIAL.
          lv_trace_html = zcl_llm_00_markdown=>new( )->text( lv_trace_md ).
          cl_demo_output=>write_html( lv_trace_html ).
        ENDIF.
      ENDIF.
      cl_demo_output=>display( ).
  ENDTRY.

*======================================================================*
* UNIT TESTS
*======================================================================*
CLASS ltcl_step1_env_file DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mv_bin TYPE string.
    DATA mv_env TYPE string.
    METHODS setup.
    METHODS test_bin_exists FOR TESTING.
    METHODS test_env_file_readable FOR TESTING.
    METHODS test_env_file_has_content FOR TESTING.
ENDCLASS.

CLASS ltcl_step1_env_file IMPLEMENTATION.
  METHOD setup.
    mv_bin = |$ZRAY_{ sy-uname }|.
    mv_env = 'DEFAULT.ENV'.
  ENDMETHOD.

  METHOD test_bin_exists.
    DATA lv_exists TYPE abap_bool.
    SELECT SINGLE @abap_true FROM tadir INTO @lv_exists
      WHERE pgmid = 'R3TR' AND object = 'DEVC' AND obj_name = @mv_bin.
    cl_abap_unit_assert=>assert_equals(
      act = lv_exists exp = abap_true
      msg = |Bin package { mv_bin } must exist| ).
  ENDMETHOD.

  METHOD test_env_file_readable.
    TRY.
        DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = mv_bin iv_name = mv_env ).
        DATA(lv_content) = lo_file->get_string( ).
        cl_abap_unit_assert=>assert_not_initial( act = lv_content
          msg = |File { mv_env } in { mv_bin } should be readable| ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = |Read failed: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_env_file_has_content.
    TRY.
        DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = mv_bin iv_name = mv_env ).
        DATA(lv_content) = lo_file->get_string( ).
        cl_abap_unit_assert=>assert_char_cp( act = lv_content exp = '*API_URL*'
          msg = '.env must contain API_URL' ).
        cl_abap_unit_assert=>assert_char_cp( act = lv_content exp = '*API_KEY*'
          msg = '.env must contain API_KEY' ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = lx_err->get_text( ) ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_step2_llm_creation DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mv_bin TYPE string.
    DATA mv_env TYPE string.
    METHODS setup.
    METHODS test_llm_from_file FOR TESTING.
    METHODS test_llm_config FOR TESTING.
    METHODS test_payload_adapter FOR TESTING.
ENDCLASS.

CLASS ltcl_step2_llm_creation IMPLEMENTATION.
  METHOD setup.
    mv_bin = |$ZRAY_{ sy-uname }|.
    mv_env = 'DEFAULT.ENV'.
  ENDMETHOD.

  METHOD test_llm_from_file.
    TRY.
        DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = mv_bin iv_name = mv_env ).
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
        cl_abap_unit_assert=>assert_bound( act = lo_llm msg = 'LLM should be created' ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = |LLM creation failed: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_llm_config.
    TRY.
        DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = mv_bin iv_name = mv_env ).
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
        DATA(ls_config) = lo_llm->get_config( ).
        cl_abap_unit_assert=>assert_not_initial( act = ls_config-model_name
          msg = 'Config should have model_name' ).
        cl_abap_unit_assert=>assert_not_initial( act = ls_config-max_token
          msg = 'Config should have max_token' ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = lx_err->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_payload_adapter.
    TRY.
        DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = mv_bin iv_name = mv_env ).
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
        DATA(lo_adapter) = lo_llm->get_payload_adapter( ).
        cl_abap_unit_assert=>assert_bound( act = lo_adapter msg = 'Adapter should be created' ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = lx_err->get_text( ) ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_step3_agent_creation DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mo_llm TYPE REF TO zif_llm_00_llm_lazy.
    METHODS setup.
    METHODS test_trace_creation FOR TESTING.
    METHODS test_agent_creation FOR TESTING.
    METHODS test_agent_context FOR TESTING.
ENDCLASS.

CLASS ltcl_step3_agent_creation IMPLEMENTATION.
  METHOD setup.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = lv_bin iv_name = 'DEFAULT.ENV' ).
        mo_llm = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
      CATCH zcx_s.
    ENDTRY.
  ENDMETHOD.

  METHOD test_trace_creation.
    DATA(lo_trace) = zcl_llm_00_trace=>new( iv_level = 2 iv_console = abap_true ).
    cl_abap_unit_assert=>assert_bound( act = lo_trace msg = 'Trace should be created' ).
  ENDMETHOD.

  METHOD test_agent_creation.
    IF mo_llm IS NOT BOUND.
      cl_abap_unit_assert=>fail( msg = 'LLM not initialized - check env file' ).
      RETURN.
    ENDIF.
    TRY.
        DATA(lo_trace) = zcl_llm_00_trace=>new( iv_level = 2 iv_console = abap_true ).
        DATA(lo_agent) = zcl_llm_00_research_agent=>new( io_llm = mo_llm io_trace = lo_trace ).
        cl_abap_unit_assert=>assert_bound( act = lo_agent msg = 'Agent should be created' ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = |Agent creation failed: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_agent_context.
    IF mo_llm IS NOT BOUND.
      cl_abap_unit_assert=>fail( msg = 'LLM not initialized' ).
      RETURN.
    ENDIF.
    TRY.
        DATA(lo_agent) = zcl_llm_00_research_agent=>new( io_llm = mo_llm ).
        DATA(lo_ctx) = lo_agent->get_context( ).
        cl_abap_unit_assert=>assert_bound( act = lo_ctx msg = 'Context should be accessible' ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = lx_err->get_text( ) ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_step4_executor DEFINITION FINAL FOR TESTING
  DURATION MEDIUM RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mo_llm TYPE REF TO zif_llm_00_llm_lazy.
    METHODS setup.
    METHODS test_tool_registry FOR TESTING.
    METHODS test_executor_creation FOR TESTING.
    METHODS test_capabilities FOR TESTING.
ENDCLASS.

CLASS ltcl_step4_executor IMPLEMENTATION.
  METHOD setup.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = lv_bin iv_name = 'DEFAULT.ENV' ).
        mo_llm = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
      CATCH zcx_s.
    ENDTRY.
  ENDMETHOD.

  METHOD test_tool_registry.
    DATA(lo_registry) = zcl_llm_00_tool_registry=>new( ).
    cl_abap_unit_assert=>assert_bound( act = lo_registry msg = 'Registry should be created' ).
    lo_registry->register( NEW zcl_llm_00_agent_t_search( ) ).
    cl_abap_unit_assert=>assert_equals( act = lo_registry->count( ) exp = 1
      msg = 'Registry should have 1 tool' ).
  ENDMETHOD.

  METHOD test_executor_creation.
    IF mo_llm IS NOT BOUND.
      cl_abap_unit_assert=>fail( msg = 'LLM not initialized' ).
      RETURN.
    ENDIF.
    TRY.
        DATA(lo_registry) = zcl_llm_00_tool_registry=>new( ).
        lo_registry->register( NEW zcl_llm_00_agent_t_search( ) ).
        DATA(lo_executor) = zcl_llm_00_executor=>new( io_llm = mo_llm io_registry = lo_registry ).
        cl_abap_unit_assert=>assert_bound( act = lo_executor msg = 'Executor should be created' ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = |Executor creation failed: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_capabilities.
    IF mo_llm IS NOT BOUND.
      cl_abap_unit_assert=>fail( msg = 'LLM not initialized' ).
      RETURN.
    ENDIF.
    TRY.
        DATA(ls_config) = mo_llm->get_config( ).
        DATA(lo_caps) = zcl_llm_00_capabilities=>new( ls_config-model_name ).
        DATA(ls_caps) = lo_caps->get_capabilities( ).
        cl_abap_unit_assert=>assert_not_initial( act = ls_caps-model_family
          msg = |Model { ls_config-model_name } should have detected family| ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = lx_err->get_text( ) ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_step5_investigation DEFINITION FINAL FOR TESTING
  DURATION LONG RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mo_llm TYPE REF TO zif_llm_00_llm_lazy.
    METHODS setup.
    METHODS test_simple_investigation FOR TESTING.
ENDCLASS.

CLASS ltcl_step5_investigation IMPLEMENTATION.
  METHOD setup.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = lv_bin iv_name = 'DEFAULT.ENV' ).
        mo_llm = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
      CATCH zcx_s.
    ENDTRY.
  ENDMETHOD.

  METHOD test_simple_investigation.
    IF mo_llm IS NOT BOUND.
      cl_abap_unit_assert=>fail( msg = 'LLM not initialized - check env file' ).
      RETURN.
    ENDIF.
    TRY.
        DATA(lo_trace) = zcl_llm_00_trace=>new( iv_level = 2 iv_console = abap_true ).
        DATA(lo_agent) = zcl_llm_00_research_agent=>new( io_llm = mo_llm io_trace = lo_trace ).
        DATA(ls_result) = lo_agent->investigate(
          iv_question = 'What is table MARA?' iv_max_iterations = 2 ).
        DATA(lv_has_output) = xsdbool(
          ls_result-answer IS NOT INITIAL OR ls_result-error IS NOT INITIAL ).
        cl_abap_unit_assert=>assert_true( act = lv_has_output
          msg = 'Investigation should produce answer or error' ).
        IF ls_result-error IS NOT INITIAL.
          cl_abap_unit_assert=>fail( msg = |Investigation error: { ls_result-error }| ).
        ENDIF.
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = |ZCX_S during investigation: { lx_err->get_text( ) }| ).
      CATCH cx_root INTO DATA(lx_root).
        cl_abap_unit_assert=>fail( msg = |Unexpected error: { lx_root->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_step6_session_store DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS test_store_instance FOR TESTING.
    METHODS test_list_sessions FOR TESTING.
ENDCLASS.

CLASS ltcl_step6_session_store IMPLEMENTATION.
  METHOD test_store_instance.
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    cl_abap_unit_assert=>assert_bound( act = lo_store msg = 'Session store should be accessible' ).
  ENDMETHOD.

  METHOD test_list_sessions.
    TRY.
        DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
        DATA(lt_sessions) = lo_store->list( iv_max = 10 ).
        cl_abap_unit_assert=>assert_true( act = abap_true msg = 'Session list should not crash' ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( msg = |Session list failed: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_apc_context DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS test_not_in_apc_context FOR TESTING.
ENDCLASS.

CLASS ltcl_apc_context IMPLEMENTATION.
  METHOD test_not_in_apc_context.
    DATA(lv_is_apc) = zcl_llm_00_llm_response=>is_apc_context( ).
    cl_abap_unit_assert=>assert_equals( act = lv_is_apc exp = abap_false
      msg = 'Unit tests should not detect APC context' ).
  ENDMETHOD.
ENDCLASS.
