CLASS zcl_llm_00_agent_ctx DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_agent_ctx.

    CLASS-METHODS new
      IMPORTING iv_question TYPE string OPTIONAL
                it_packages TYPE string_table OPTIONAL
      RETURNING VALUE(ro_)  TYPE REF TO zcl_llm_00_agent_ctx.

  PRIVATE SECTION.
    DATA mv_question    TYPE string.
    DATA mv_plan        TYPE string.
    DATA mt_packages    TYPE string_table.
    DATA mt_findings    TYPE zif_llm_00_agent_ctx=>tt_findings.
    DATA mt_artifacts   TYPE zif_llm_00_agent_ctx=>tt_artifacts.
    DATA mt_sources     TYPE zif_llm_00_agent_ctx=>tt_sources.
    DATA mt_observations TYPE zif_llm_00_agent_ctx=>tt_observations.
    DATA mv_iterations  TYPE i.
    DATA mv_tool_calls  TYPE i.

ENDCLASS.

CLASS zcl_llm_00_agent_ctx IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #( ).
    ro_->mv_question = iv_question.
    ro_->mt_packages = it_packages.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_question.
    rv_ = mv_question.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~set_question.
    mv_question = iv_.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_plan.
    rv_ = mv_plan.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~set_plan.
    mv_plan = iv_.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~add_finding.
    APPEND is_ TO mt_findings.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_findings.
    rt_ = mt_findings.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~clear_findings.
    CLEAR mt_findings.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~add_artifact.
    APPEND is_ TO mt_artifacts.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_artifacts.
    rt_ = mt_artifacts.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_artifact.
    READ TABLE mt_artifacts INTO rs_ WITH KEY name = iv_name.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~clear_artifacts.
    CLEAR mt_artifacts.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~add_source.
    APPEND is_ TO mt_sources.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_sources.
    rt_ = mt_sources.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~clear_sources.
    CLEAR mt_sources.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~set_packages.
    mt_packages = it_.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_packages.
    rt_ = mt_packages.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~is_in_scope.
    " If no packages defined, everything is in scope
    IF mt_packages IS INITIAL.
      rv_ = abap_true.
      RETURN.
    ENDIF.

    " Check if package matches any pattern
    LOOP AT mt_packages INTO DATA(lv_pattern).
      IF iv_package CP lv_pattern.
        rv_ = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.

    rv_ = abap_false.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~add_observation.
    DATA lv_ts TYPE timestampl.
    GET TIME STAMP FIELD lv_ts.

    APPEND VALUE #(
      timestamp = lv_ts
      tool      = iv_tool
      arguments = iv_arguments
      result    = iv_result
      success   = iv_success
    ) TO mt_observations.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_observations.
    rt_ = mt_observations.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_history_text.
    DATA lv_result TYPE string.
    DATA lv_len TYPE i.
    DATA lv_status TYPE string.

    " Build history from observations
    LOOP AT mt_observations INTO DATA(ls_obs).
      IF ls_obs-success = abap_true.
        lv_status = 'OK'.
      ELSE.
        lv_status = 'FAIL'.
      ENDIF.

      DATA(lv_entry) = |[{ ls_obs-tool }] { lv_status }\n|.
      IF ls_obs-arguments IS NOT INITIAL.
        lv_entry = lv_entry && |Args: { ls_obs-arguments }\n|.
      ENDIF.
      lv_entry = lv_entry && |Result: { ls_obs-result }\n\n|.

      " Check size limit
      lv_len = strlen( lv_result ) + strlen( lv_entry ).
      IF lv_len > iv_max_chars.
        lv_result = |... (truncated)\n\n| && lv_result.
        EXIT.
      ENDIF.

      lv_result = lv_result && lv_entry.
    ENDLOOP.

    rv_ = lv_result.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~clear_history.
    CLEAR mt_observations.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~inc_iterations.
    mv_iterations = mv_iterations + 1.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~inc_tool_calls.
    mv_tool_calls = mv_tool_calls + 1.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_iterations.
    rv_ = mv_iterations.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~get_tool_calls.
    rv_ = mv_tool_calls.
  ENDMETHOD.

  METHOD zif_llm_00_agent_ctx~reset.
    CLEAR: mv_question, mv_plan, mt_findings, mt_artifacts,
           mt_sources, mt_observations, mv_iterations, mv_tool_calls.
  ENDMETHOD.

ENDCLASS.
