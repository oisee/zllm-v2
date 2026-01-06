CLASS zcl_llm_00_session DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_session.

    CLASS-METHODS new
      IMPORTING iv_question TYPE string
                it_packages TYPE string_table OPTIONAL
      RETURNING VALUE(ro_)  TYPE REF TO zif_llm_00_session.

    CLASS-METHODS from_json
      IMPORTING iv_json    TYPE string
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_session.

    CLASS-METHODS from_data
      IMPORTING is_        TYPE zif_llm_00_session=>ts_session
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_session.

  PRIVATE SECTION.
    DATA ms_ TYPE zif_llm_00_session=>ts_session.
    DATA mv_current_hyper_id TYPE i.

    METHODS constructor
      IMPORTING is_ TYPE zif_llm_00_session=>ts_session OPTIONAL.

    METHODS generate_session_id
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_current_executor
      RETURNING VALUE(rr_) TYPE REF TO zif_llm_00_session=>ts_executor_run.

ENDCLASS.


CLASS zcl_llm_00_session IMPLEMENTATION.

  METHOD new.
    DATA ls_session TYPE zif_llm_00_session=>ts_session.
    DATA(lo_instance) = NEW zcl_llm_00_session( ).

    ls_session-session_id = lo_instance->generate_session_id( ).
    ls_session-question   = iv_question.
    ls_session-packages   = it_packages.
    ls_session-status     = zif_llm_00_session=>c_status_new.
    GET TIME STAMP FIELD ls_session-created_at.
    ls_session-updated_at = ls_session-created_at.

    lo_instance->ms_ = ls_session.
    ro_ = lo_instance.
  ENDMETHOD.

  METHOD from_json.
    DATA ls_session TYPE zif_llm_00_session=>ts_session.
    TRY.
        zcl_llm_00_json=>from_json(
          EXPORTING json = iv_json
          CHANGING  data = ls_session ).
      CATCH cx_root.
        RETURN.
    ENDTRY.
    ro_ = from_data( ls_session ).
  ENDMETHOD.

  METHOD from_data.
    DATA(lo_instance) = NEW zcl_llm_00_session( is_ ).
    ro_ = lo_instance.
  ENDMETHOD.

  METHOD constructor.
    ms_ = is_.
    mv_current_hyper_id = lines( ms_-hyper_runs ).
  ENDMETHOD.

  METHOD generate_session_id.
    " Format: YYYY-MM-DD-HH-MM-SS-<topic>
    DATA(lv_date) = |{ sy-datum+0(4) }-{ sy-datum+4(2) }-{ sy-datum+6(2) }|.
    DATA(lv_time) = |{ sy-uzeit+0(2) }-{ sy-uzeit+2(2) }-{ sy-uzeit+4(2) }|.

    " Extract topic from question (first 30 chars, sanitized)
    DATA lv_topic TYPE string.
    lv_topic = ms_-question.
    IF strlen( lv_topic ) > 30.
      lv_topic = lv_topic(30).
    ENDIF.
    " Replace special chars with underscore
    TRANSLATE lv_topic USING ' _?_!_._,_:_;_/_\_$_#_@_&_*_(_)_'.
    REPLACE ALL OCCURRENCES OF '__' IN lv_topic WITH '_'.
    CONDENSE lv_topic NO-GAPS.

    rv_ = |{ lv_date }-{ lv_time }-{ lv_topic }|.
  ENDMETHOD.

  METHOD get_current_executor.
    CHECK mv_current_hyper_id > 0.
    rr_ = REF #( ms_-hyper_runs[ mv_current_hyper_id ]-executor ).
  ENDMETHOD.

  METHOD zif_llm_00_session~get_id.
    rv_ = ms_-session_id.
  ENDMETHOD.

  METHOD zif_llm_00_session~get_status.
    rv_ = ms_-status.
  ENDMETHOD.

  METHOD zif_llm_00_session~set_status.
    ms_-status = iv_.
    GET TIME STAMP FIELD ms_-updated_at.
  ENDMETHOD.

  METHOD zif_llm_00_session~get_question.
    rv_ = ms_-question.
  ENDMETHOD.

  METHOD zif_llm_00_session~start_hyper_run.
    DATA ls_run TYPE zif_llm_00_session=>ts_hyper_run.
    mv_current_hyper_id = lines( ms_-hyper_runs ) + 1.
    ls_run-hyper_id = mv_current_hyper_id.
    GET TIME STAMP FIELD ls_run-started_at.
    APPEND ls_run TO ms_-hyper_runs.
    ms_-status = zif_llm_00_session=>c_status_in_progress.
    GET TIME STAMP FIELD ms_-updated_at.
    rv_id = mv_current_hyper_id.
  ENDMETHOD.

  METHOD zif_llm_00_session~end_hyper_run.
    CHECK mv_current_hyper_id > 0.
    DATA(lr_run) = REF #( ms_-hyper_runs[ mv_current_hyper_id ] ).
    lr_run->verdict = iv_verdict.
    lr_run->feedback = iv_feedback.
    GET TIME STAMP FIELD lr_run->ended_at.
    GET TIME STAMP FIELD ms_-updated_at.
  ENDMETHOD.

  METHOD zif_llm_00_session~get_current_hyper_id.
    rv_ = mv_current_hyper_id.
  ENDMETHOD.

  METHOD zif_llm_00_session~log_tool_call.
    DATA(lr_exec) = get_current_executor( ).
    CHECK lr_exec IS BOUND.
    DATA ls_trace TYPE zif_llm_00_session=>ts_tool_trace.
    ls_trace-call_id   = iv_call_id.
    ls_trace-tool_name = iv_tool_name.
    ls_trace-arguments = iv_arguments.
    GET TIME STAMP FIELD ls_trace-timestamp.
    APPEND ls_trace TO lr_exec->tool_calls.
    ms_-total_tool_calls = ms_-total_tool_calls + 1.
  ENDMETHOD.

  METHOD zif_llm_00_session~log_tool_result.
    DATA(lr_exec) = get_current_executor( ).
    CHECK lr_exec IS BOUND.
    LOOP AT lr_exec->tool_calls REFERENCE INTO DATA(lr_call) WHERE call_id = iv_call_id.
      lr_call->success   = iv_success.
      lr_call->result    = iv_result.
      lr_call->buffer_id = iv_buffer_id.
      lr_call->duration  = iv_duration.
      ms_-total_duration = ms_-total_duration + iv_duration.
      EXIT.
    ENDLOOP.
  ENDMETHOD.

  METHOD zif_llm_00_session~inc_iteration.
    DATA(lr_exec) = get_current_executor( ).
    CHECK lr_exec IS BOUND.
    lr_exec->iterations = lr_exec->iterations + 1.
  ENDMETHOD.

  METHOD zif_llm_00_session~add_finding.
    DATA ls_finding TYPE zif_llm_00_agent_ctx=>ts_finding.
    ls_finding-category    = iv_category.
    ls_finding-title       = iv_title.
    ls_finding-description = iv_content.
    APPEND ls_finding TO ms_-findings.
    DATA(lr_exec) = get_current_executor( ).
    IF lr_exec IS BOUND.
      APPEND VALUE #( index = lines( ms_-findings ) category = iv_category title = iv_title
      ) TO lr_exec->findings.
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_session~add_conclusion.
    DATA ls_concl TYPE zif_llm_00_session=>ts_conclusion.
    ls_concl-iteration  = mv_current_hyper_id.
    ls_concl-topic      = iv_topic.
    ls_concl-conclusion = iv_conclusion.
    ls_concl-confidence = iv_confidence.
    APPEND ls_concl TO ms_-conclusions.
    DATA(lr_exec) = get_current_executor( ).
    IF lr_exec IS BOUND.
      APPEND ls_concl TO lr_exec->conclusions.
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_session~add_key_fact.
    DATA ls_fact TYPE zif_llm_00_session=>ts_key_fact.
    DATA(lv_cnt) = lines( ms_-key_facts ) + 1.
    ls_fact-fact_id  = |F{ lv_cnt }|.
    ls_fact-category = iv_category.
    ls_fact-fact     = iv_fact.
    ls_fact-source   = iv_source.
    APPEND ls_fact TO ms_-key_facts.
  ENDMETHOD.

  METHOD zif_llm_00_session~set_answer.
    ms_-answer = iv_.
    ms_-status = zif_llm_00_session=>c_status_complete.
    GET TIME STAMP FIELD ms_-updated_at.
  ENDMETHOD.

  METHOD zif_llm_00_session~set_executor_answer.
    DATA(lr_exec) = get_current_executor( ).
    CHECK lr_exec IS BOUND.
    lr_exec->answer = iv_.
  ENDMETHOD.

  METHOD zif_llm_00_session~set_appeal.
    DATA(lr_exec) = get_current_executor( ).
    CHECK lr_exec IS BOUND.
    lr_exec->appeal = is_.
    ms_-status = zif_llm_00_session=>c_status_appealed.
  ENDMETHOD.

  METHOD zif_llm_00_session~get_data.
    rs_ = ms_.
  ENDMETHOD.

  METHOD zif_llm_00_session~get_findings.
    rt_ = ms_-findings.
  ENDMETHOD.

  METHOD zif_llm_00_session~get_conclusions.
    rt_ = ms_-conclusions.
  ENDMETHOD.

  METHOD zif_llm_00_session~get_hyper_runs.
    rt_ = ms_-hyper_runs.
  ENDMETHOD.

  METHOD zif_llm_00_session~set_plan.
    " Replace entire plan (from JSON or initial creation)
    ms_-plan = it_items.
    " Assign IDs if not set
    LOOP AT ms_-plan REFERENCE INTO DATA(lr_item).
      IF lr_item->item_id = 0.
        lr_item->item_id = sy-tabix.
      ENDIF.
      IF lr_item->status IS INITIAL.
        lr_item->status = zif_llm_00_session=>c_plan_pending.
      ENDIF.
    ENDLOOP.
    GET TIME STAMP FIELD ms_-updated_at.
  ENDMETHOD.

  METHOD zif_llm_00_session~add_plan_item.
    DATA ls_item TYPE zif_llm_00_session=>ts_plan_item.
    ls_item-item_id     = lines( ms_-plan ) + 1.
    ls_item-content     = iv_content.
    ls_item-active_form = iv_active_form.
    ls_item-status      = zif_llm_00_session=>c_plan_pending.
    APPEND ls_item TO ms_-plan.
    rv_id = ls_item-item_id.
    GET TIME STAMP FIELD ms_-updated_at.
  ENDMETHOD.

  METHOD zif_llm_00_session~update_plan_item.
    LOOP AT ms_-plan REFERENCE INTO DATA(lr_item) WHERE item_id = iv_item_id.
      " Track timestamps for status transitions
      IF iv_status = zif_llm_00_session=>c_plan_in_progress AND lr_item->started_at IS INITIAL.
        GET TIME STAMP FIELD lr_item->started_at.
      ENDIF.
      IF iv_status = zif_llm_00_session=>c_plan_completed AND lr_item->ended_at IS INITIAL.
        GET TIME STAMP FIELD lr_item->ended_at.
      ENDIF.
      lr_item->status = iv_status.
      IF iv_notes IS SUPPLIED.
        lr_item->notes = iv_notes.
      ENDIF.
      EXIT.
    ENDLOOP.
    GET TIME STAMP FIELD ms_-updated_at.
  ENDMETHOD.

  METHOD zif_llm_00_session~get_plan.
    rt_ = ms_-plan.
  ENDMETHOD.

  METHOD zif_llm_00_session~get_current_plan_item.
    " Return the first in_progress item, or first pending if none in progress
    LOOP AT ms_-plan INTO rs_ WHERE status = zif_llm_00_session=>c_plan_in_progress.
      RETURN.
    ENDLOOP.
    LOOP AT ms_-plan INTO rs_ WHERE status = zif_llm_00_session=>c_plan_pending.
      RETURN.
    ENDLOOP.
    CLEAR rs_.
  ENDMETHOD.

  METHOD zif_llm_00_session~to_json.
    rv_ = zcl_llm_00_json=>to_json( ms_ ).
  ENDMETHOD.

  METHOD zif_llm_00_session~to_markdown.
    DATA lv_nl TYPE string.
    DATA lv_cnt TYPE i.
    DATA lv_check TYPE string.
    lv_nl = cl_abap_char_utilities=>newline.

    rv_ = `# Investigation Session` && lv_nl &&
          `**ID:** ` && ms_-session_id && lv_nl &&
          `**Question:** ` && ms_-question && lv_nl &&
          `**Status:** ` && ms_-status && lv_nl && lv_nl.

    " Display plan if exists
    IF ms_-plan IS NOT INITIAL.
      rv_ = rv_ && `## Plan` && lv_nl.
      LOOP AT ms_-plan INTO DATA(ls_plan).
        CASE ls_plan-status.
          WHEN zif_llm_00_session=>c_plan_completed.
            lv_check = `[x]`.
          WHEN zif_llm_00_session=>c_plan_in_progress.
            lv_check = `[>]`.
          WHEN zif_llm_00_session=>c_plan_blocked.
            lv_check = `[!]`.
          WHEN OTHERS.
            lv_check = `[ ]`.
        ENDCASE.
        rv_ = rv_ && lv_check && ` ` && ls_plan-content.
        IF ls_plan-status = zif_llm_00_session=>c_plan_in_progress.
          rv_ = rv_ && ` *(` && ls_plan-active_form && `)*`.
        ENDIF.
        rv_ = rv_ && lv_nl.
      ENDLOOP.
      rv_ = rv_ && lv_nl.
    ENDIF.

    LOOP AT ms_-hyper_runs INTO DATA(ls_run).
      rv_ = rv_ && `## Hypervisor Iteration ` && ls_run-hyper_id && lv_nl &&
                   `**Verdict:** ` && ls_run-verdict && lv_nl.
      IF ls_run-feedback IS NOT INITIAL.
        rv_ = rv_ && `**Feedback:** ` && ls_run-feedback && lv_nl.
      ENDIF.
      lv_cnt = lines( ls_run-executor-tool_calls ).
      rv_ = rv_ && lv_nl && `### Executor (` && ls_run-executor-iterations &&
            ` iters, ` && lv_cnt && ` tools)` && lv_nl && lv_nl.
      LOOP AT ls_run-executor-tool_calls INTO DATA(ls_call).
        rv_ = rv_ && `- ` && ls_call-tool_name && `(` && ls_call-arguments && `)` && lv_nl.
      ENDLOOP.
      IF ls_run-executor-findings IS NOT INITIAL.
        rv_ = rv_ && lv_nl && `### Findings` && lv_nl.
        LOOP AT ls_run-executor-findings INTO DATA(ls_fref).
          rv_ = rv_ && `- [` && ls_fref-category && `] ` && ls_fref-title && lv_nl.
        ENDLOOP.
      ENDIF.
      rv_ = rv_ && lv_nl.
    ENDLOOP.

    IF ms_-answer IS NOT INITIAL.
      rv_ = rv_ && `## Final Answer` && lv_nl && ms_-answer && lv_nl && lv_nl.
    ENDIF.

    lv_cnt = lines( ms_-findings ).
    rv_ = rv_ && `## Stats` && lv_nl &&
      `- Tools: ` && ms_-total_tool_calls && lv_nl &&
      `- Duration: ` && ms_-total_duration && `ms` && lv_nl &&
      `- Findings: ` && lv_cnt && lv_nl.
  ENDMETHOD.

ENDCLASS.
