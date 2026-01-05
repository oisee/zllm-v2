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

INITIALIZATION.
  " Mode dropdown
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

START-OF-SELECTION.

  CASE p_mode.
    WHEN 'RUN'.
      PERFORM run_investigation.
    WHEN 'LIST'.
      PERFORM list_sessions.
    WHEN 'LOAD'.
      PERFORM load_session.
    WHEN 'EXPORT'.
      PERFORM export_markdown.
  ENDCASE.

*----------------------------------------------------------------------*
FORM run_investigation.
  DATA lo_llm TYPE REF TO zif_llm_00_llm_lazy.

  " Create LLM from .env file
  TRY.
      DATA(lo_file) = zcl_llm_00_file_bin=>new(
        iv_bin  = p_bin
        iv_name = p_env
      ).
      lo_llm = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
    CATCH cx_root INTO DATA(lx).
      WRITE: / 'Error creating LLM:', lx->get_text( ).
      RETURN.
  ENDTRY.

  " Create agent
  DATA(lo_agent) = zcl_llm_00_research_agent=>new(
    io_llm = lo_llm
  ).

  WRITE: / 'Starting investigation...'.
  WRITE: / 'Question:', p_quest.
  WRITE: / '---'.

  " Run investigation
  DATA(ls_result) = lo_agent->investigate(
    iv_question       = p_quest
    iv_max_iterations = p_maxitr
  ).

  " Show results
  WRITE: / 'Session ID:', ls_result-session_id.
  WRITE: / 'Success:', ls_result-success.
  WRITE: / 'Iterations:', ls_result-iterations.
  WRITE: / 'Tool Calls:', ls_result-tool_calls.
  SKIP.
  WRITE: / '=== ANSWER ==='.
  WRITE: / ls_result-answer.

  " Show findings
  IF ls_result-findings IS NOT INITIAL.
    SKIP.
    WRITE: / '=== FINDINGS ==='.
    LOOP AT ls_result-findings INTO DATA(ls_f).
      WRITE: / '[', ls_f-category, ']', ls_f-title.
    ENDLOOP.
  ENDIF.
ENDFORM.

*----------------------------------------------------------------------*
FORM list_sessions.
  DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
  DATA(lt_sessions) = lo_store->list( iv_max = 50 ).

  WRITE: / 'Saved Sessions:', lines( lt_sessions ).
  WRITE: / '---'.

  LOOP AT lt_sessions INTO DATA(ls_s).
    DATA(lv_date) = CONV string( ls_s-created_at ).
    WRITE: / ls_s-session_id.
    WRITE: / '  Status:', ls_s-status.
    WRITE: / '  Question:', ls_s-question(80).
    SKIP.
  ENDLOOP.
ENDFORM.

*----------------------------------------------------------------------*
FORM load_session.
  IF p_sessid IS INITIAL.
    WRITE: / 'Please provide Session ID in P_SESSID'.
    RETURN.
  ENDIF.

  DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
  DATA(lo_session) = lo_store->load( p_sessid ).

  IF lo_session IS NOT BOUND.
    WRITE: / 'Session not found:', p_sessid.
    RETURN.
  ENDIF.

  DATA(ls_data) = lo_session->get_data( ).

  WRITE: / '=== SESSION DETAILS ==='.
  WRITE: / 'ID:', ls_data-session_id.
  WRITE: / 'Question:', ls_data-question.
  WRITE: / 'Status:', ls_data-status.
  WRITE: / 'Tool Calls:', ls_data-total_tool_calls.
  WRITE: / 'Duration:', ls_data-total_duration, 'ms'.

  " Show hyper runs hierarchy
  SKIP.
  WRITE: / '=== HYPERVISOR RUNS ==='.
  LOOP AT ls_data-hyper_runs INTO DATA(ls_run).
    WRITE: / 'Hyper Run #', ls_run-hyper_id.
    WRITE: / '  > Verdict:', ls_run-verdict.
    WRITE: / '  > Iterations:', ls_run-executor-iterations.
    WRITE: / '  > Tool Calls:', lines( ls_run-executor-tool_calls ).

    " Show tool call trace
    LOOP AT ls_run-executor-tool_calls INTO DATA(ls_tc).
      WRITE: / '    >', ls_tc-tool_name, '(', ls_tc-duration, 'ms )'.
    ENDLOOP.

    " Show findings in this run
    IF ls_run-executor-findings IS NOT INITIAL.
      WRITE: / '  > Findings:'.
      LOOP AT ls_run-executor-findings INTO DATA(ls_fr).
        WRITE: / '    [', ls_fr-category, ']', ls_fr-title.
      ENDLOOP.
    ENDIF.
  ENDLOOP.

  " Show answer
  IF ls_data-answer IS NOT INITIAL.
    SKIP.
    WRITE: / '=== FINAL ANSWER ==='.
    WRITE: / ls_data-answer.
  ENDIF.
ENDFORM.

*----------------------------------------------------------------------*
FORM export_markdown.
  IF p_sessid IS INITIAL.
    WRITE: / 'Please provide Session ID in P_SESSID'.
    RETURN.
  ENDIF.

  DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
  DATA(lo_session) = lo_store->load( p_sessid ).

  IF lo_session IS NOT BOUND.
    WRITE: / 'Session not found:', p_sessid.
    RETURN.
  ENDIF.

  DATA(lv_md) = lo_session->to_markdown( ).

  " Display markdown
  WRITE: / '=== MARKDOWN EXPORT ==='.
  SPLIT lv_md AT cl_abap_char_utilities=>newline INTO TABLE DATA(lt_lines).
  LOOP AT lt_lines INTO DATA(lv_line).
    WRITE: / lv_line.
  ENDLOOP.
ENDFORM.
