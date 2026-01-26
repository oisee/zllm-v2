CLASS zcl_llm_05_apc DEFINITION
  PUBLIC
  INHERITING FROM cl_apc_wsp_ext_stateful_base
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    CLASS-METHODS class_constructor.
    METHODS if_apc_wsp_extension~on_accept REDEFINITION.
    METHODS if_apc_wsp_extension~on_start REDEFINITION.
    METHODS if_apc_wsp_extension~on_message REDEFINITION.
    METHODS if_apc_wsp_extension~on_close REDEFINITION.
    METHODS if_apc_wsp_extension~on_error REDEFINITION.

  PRIVATE SECTION.
    CONSTANTS c_crlf TYPE string VALUE cl_abap_char_utilities=>cr_lf.
    CONSTANTS c_default_env TYPE string VALUE 'DEFAULT.ENV'.

    CLASS-DATA gv_esc TYPE string.
    CLASS-DATA gv_cyan TYPE string.
    CLASS-DATA gv_green TYPE string.
    CLASS-DATA gv_yellow TYPE string.
    CLASS-DATA gv_red TYPE string.
    CLASS-DATA gv_reset TYPE string.
    CLASS-DATA gv_dim TYPE string.
    CLASS-DATA gv_bold TYPE string.

    DATA mo_msg_mgr TYPE REF TO if_apc_wsp_message_manager.
    DATA mv_running TYPE abap_bool.
    DATA mv_throttled TYPE abap_bool.
    DATA mv_last_question TYPE string.

    " Persistent session state
    DATA mo_llm     TYPE REF TO zif_llm_00_llm_lazy.
    DATA mo_agent   TYPE REF TO zcl_llm_00_research_agent.
    DATA mo_session TYPE REF TO zif_llm_00_session.

    METHODS send IMPORTING iv_text TYPE string.
    METHODS show_banner.
    METHODS run_question IMPORTING iv_question TYPE string.
    METHODS handle_error IMPORTING ix_err TYPE REF TO cx_root
                         RETURNING VALUE(rv_throttled) TYPE abap_bool.

ENDCLASS.

CLASS zcl_llm_05_apc IMPLEMENTATION.

  METHOD class_constructor.
    DATA lv_xstr TYPE xstring.
    lv_xstr = '1B'.
    gv_esc = cl_abap_conv_codepage=>create_in( )->convert( source = lv_xstr ).
    gv_cyan   = gv_esc && '[36m'.
    gv_green  = gv_esc && '[32m'.
    gv_yellow = gv_esc && '[33m'.
    gv_red    = gv_esc && '[31m'.
    gv_reset  = gv_esc && '[0m'.
    gv_dim    = gv_esc && '[2m'.
    gv_bold   = gv_esc && '[1m'.
  ENDMETHOD.

  METHOD if_apc_wsp_extension~on_accept.
    e_connect_mode = co_connect_mode_accept.
  ENDMETHOD.

  METHOD if_apc_wsp_extension~on_start.
    mo_msg_mgr = i_message_manager.
    mv_running = abap_false.
    mv_throttled = abap_false.

    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = lv_bin iv_name = c_default_env ).
        mo_llm = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).

        show_banner( ).
        DATA(ls_cfg) = mo_llm->get_config( ).
        send( |{ gv_dim }Model: { ls_cfg-model_name }{ gv_reset }{ c_crlf }| ).
        send( |{ gv_dim }Type your question and press Enter{ gv_reset }{ c_crlf }{ c_crlf }| ).

      CATCH cx_root INTO DATA(lx_err).
        send( |{ gv_red }Failed to load LLM config: { lx_err->get_text( ) }{ gv_reset }{ c_crlf }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD if_apc_wsp_extension~on_message.
    TRY.
        DATA(lv_input) = i_message->get_text( ).

        " Handle retry after throttle
        IF mv_throttled = abap_true.
          IF lv_input IS INITIAL OR lv_input = 'retry' OR lv_input = 'r'.
            lv_input = mv_last_question.
            send( |{ gv_dim }Retrying: { lv_input }{ gv_reset }{ c_crlf }| ).
          ENDIF.
          mv_throttled = abap_false.
        ENDIF.

        IF lv_input IS INITIAL.
          RETURN.
        ENDIF.

        IF mv_running = abap_true.
          send( |{ gv_yellow }Please wait, still processing...{ gv_reset }{ c_crlf }| ).
          RETURN.
        ENDIF.

        run_question( lv_input ).

      CATCH cx_apc_error.
    ENDTRY.
  ENDMETHOD.

  METHOD run_question.
    mv_running = abap_true.
    mv_last_question = iv_question.

    TRY.
        DATA(lo_trace) = zcl_llm_05_trace_ws=>new( io_msg_mgr = mo_msg_mgr iv_level = 2 ).
        send( |{ c_crlf }{ gv_cyan }{ gv_bold }Question:{ gv_reset } { iv_question }{ c_crlf }{ c_crlf }| ).

        DATA ls_result TYPE zcl_llm_00_research_agent=>ts_result.

        IF mo_session IS BOUND.
          DATA(lv_sess_id) = mo_session->get_id( ).
          send( |{ gv_dim }Continuing session { lv_sess_id(8) }...{ gv_reset }{ c_crlf }| ).
          mo_agent = zcl_llm_00_research_agent=>new(
            io_llm     = mo_llm
            io_trace   = lo_trace
            io_session = mo_session
          ).
          ls_result = mo_agent->continue(
            io_session        = mo_session
            iv_hint           = iv_question
            iv_max_iterations = 20
          ).
        ELSE.
          mo_agent = zcl_llm_00_research_agent=>new(
            io_llm   = mo_llm
            io_trace = lo_trace
          ).
          ls_result = mo_agent->investigate(
            iv_question       = iv_question
            iv_max_iterations = 20
          ).
        ENDIF.

        " Always try to get session from agent
        mo_session = mo_agent->get_session( ).

        send( |{ c_crlf }{ gv_cyan }{ gv_bold }Answer:{ gv_reset }{ c_crlf }| ).
        DATA(lv_answer) = ls_result-answer.
        REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_answer WITH c_crlf.
        send( |{ lv_answer }{ c_crlf }| ).

        send( |{ c_crlf }{ gv_dim }[{ ls_result-iterations } iterations, { ls_result-tool_calls } tool calls]{ gv_reset }{ c_crlf }| ).
        IF ls_result-findings IS NOT INITIAL.
          send( |{ gv_dim }Findings: { lines( ls_result-findings ) }{ gv_reset }{ c_crlf }| ).
        ENDIF.
        DATA(lv_sid) = ls_result-session_id.
        send( |{ gv_dim }Session: { lv_sid(8) }{ gv_reset }{ c_crlf }{ c_crlf }| ).

      CATCH zcx_s INTO DATA(lx_s).
        " Try to save session even on error
        IF mo_agent IS BOUND.
          mo_session = mo_agent->get_session( ).
        ENDIF.
        mv_throttled = handle_error( lx_s ).

      CATCH cx_root INTO DATA(lx_err).
        " Try to save session even on error
        IF mo_agent IS BOUND.
          mo_session = mo_agent->get_session( ).
        ENDIF.
        IF lx_err->previous IS BOUND.
          mv_throttled = handle_error( lx_err->previous ).
        ELSE.
          mv_throttled = handle_error( lx_err ).
        ENDIF.
    ENDTRY.

    mv_running = abap_false.
  ENDMETHOD.

  METHOD handle_error.
    DATA(lv_msg) = ix_err->get_text( ).

    " Check for rate limit / throttling
    IF lv_msg CS 'RATE_LIMIT' OR lv_msg CS '429' OR lv_msg CS 'throttl'.
      send( |{ c_crlf }{ gv_yellow }{ gv_bold }| &&
            |=== THROTTLED ==={ gv_reset }{ c_crlf }| &&
            |{ gv_yellow }API rate limit reached (HTTP 429).{ gv_reset }{ c_crlf }| &&
            |{ gv_yellow }Wait a moment, then press Enter or type 'retry' to continue.{ gv_reset }{ c_crlf }{ c_crlf }| ).
      rv_throttled = abap_true.
      RETURN.
    ENDIF.

    " Check for timeout
    IF lv_msg CS 'timeout' OR lv_msg CS 'TIMEOUT'.
      send( |{ c_crlf }{ gv_yellow }{ gv_bold }| &&
            |=== TIMEOUT ==={ gv_reset }{ c_crlf }| &&
            |{ gv_yellow }Request timed out. Press Enter or type 'retry' to try again.{ gv_reset }{ c_crlf }{ c_crlf }| ).
      rv_throttled = abap_true.
      RETURN.
    ENDIF.

    " Generic error
    DATA(lv_class) = cl_abap_classdescr=>get_class_name( ix_err ).
    send( |{ c_crlf }{ gv_red }[{ lv_class }] { lv_msg }{ gv_reset }{ c_crlf }{ c_crlf }| ).
    rv_throttled = abap_false.
  ENDMETHOD.

  METHOD if_apc_wsp_extension~on_close.
    CLEAR: mo_msg_mgr, mv_running, mo_agent, mo_session, mv_throttled, mv_last_question.
  ENDMETHOD.

  METHOD if_apc_wsp_extension~on_error.
    CLEAR: mo_msg_mgr, mv_running.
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

  METHOD show_banner.
    DATA lv_line TYPE string.
    DO 58 TIMES.
      lv_line = lv_line && '='.
    ENDDO.
    send(
      |{ c_crlf }{ gv_cyan }{ gv_bold }| &&
      |+{ lv_line }+{ c_crlf }| &&
      |\|          ZLLM Research Terminal                          \|{ c_crlf }| &&
      |\|          AI-Powered ABAP Code Investigation              \|{ c_crlf }| &&
      |+{ lv_line }+{ c_crlf }| &&
      |{ gv_reset }{ c_crlf }|
    ).
  ENDMETHOD.

ENDCLASS.