CLASS zcl_llm_00_a2a_task_mgr DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ts_create_params,
        message   TYPE string,  " User's question/request
        skill_id  TYPE string,  " Optional skill hint
        session_id TYPE string, " Optional: continue existing session
      END OF ts_create_params.

    TYPES tt_tasks TYPE STANDARD TABLE OF zif_llm_00_a2a=>ts_task WITH EMPTY KEY.

    " Constructor with optional LLM config
    METHODS constructor
      IMPORTING io_llm TYPE REF TO zif_llm_00_llm_lazy OPTIONAL.

    " Factory with env config
    CLASS-METHODS new
      IMPORTING is_env     TYPE zif_llm_00_types=>ts_env OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_a2a_task_mgr.

    " Create a new task (starts research agent)
    METHODS create_task
      IMPORTING is_params  TYPE ts_create_params
      RETURNING VALUE(rs_) TYPE zif_llm_00_a2a=>ts_task
      RAISING   cx_static_check.

    " Get task status and results
    METHODS get_task
      IMPORTING iv_task_id TYPE string
      RETURNING VALUE(rs_) TYPE zif_llm_00_a2a=>ts_task
      RAISING   cx_static_check.

    " Cancel a running task
    METHODS cancel_task
      IMPORTING iv_task_id TYPE string
      RAISING   cx_static_check.

    " List tasks for current user
    METHODS list_tasks
      IMPORTING iv_max     TYPE i DEFAULT 20
      RETURNING VALUE(rt_) TYPE tt_tasks.

    " Send additional message to existing task (multi-turn)
    METHODS send_message
      IMPORTING iv_task_id TYPE string
                iv_message TYPE string
      RETURNING VALUE(rs_) TYPE zif_llm_00_a2a=>ts_task
      RAISING   cx_static_check.

  PRIVATE SECTION.
    DATA mo_llm TYPE REF TO zif_llm_00_llm_lazy.

    " Map session status to A2A task state
    METHODS map_status_to_state
      IMPORTING iv_status  TYPE string
      RETURNING VALUE(rv_) TYPE string.

    " Build task from session
    METHODS session_to_task
      IMPORTING io_session TYPE REF TO zif_llm_00_session
      RETURNING VALUE(rs_) TYPE zif_llm_00_a2a=>ts_task.

    " Extract artifacts from session
    METHODS extract_artifacts
      IMPORTING io_session TYPE REF TO zif_llm_00_session
      RETURNING VALUE(rt_) TYPE zif_llm_00_a2a=>tt_artifacts.

ENDCLASS.


CLASS zcl_llm_00_a2a_task_mgr IMPLEMENTATION.

  METHOD constructor.
    mo_llm = io_llm.
  ENDMETHOD.

  METHOD new.
    DATA lo_llm TYPE REF TO zif_llm_00_llm_lazy.

    IF is_env IS NOT INITIAL.
      lo_llm = zcl_llm_00_llm_lazy=>new( is_env ).
    ENDIF.

    ro_ = NEW #( io_llm = lo_llm ).
  ENDMETHOD.


  METHOD create_task.
    " Validate input
    IF is_params-message IS INITIAL.
      RAISE EXCEPTION TYPE cx_sy_no_handler.
    ENDIF.

    " Ensure we have LLM configured
    IF mo_llm IS NOT BOUND.
      RAISE EXCEPTION TYPE cx_sy_no_handler.
    ENDIF.

    DATA lo_session TYPE REF TO zif_llm_00_session.
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).

    IF is_params-session_id IS NOT INITIAL.
      " Continue existing session
      lo_session = lo_store->load( is_params-session_id ).
      IF lo_session IS NOT BOUND.
        RAISE EXCEPTION TYPE cx_sy_no_handler.
      ENDIF.
    ELSE.
      " New session
      lo_session = zcl_llm_00_session=>new( iv_question = is_params-message ).
    ENDIF.

    " Create and run agent
    DATA(lo_agent) = zcl_llm_00_research_agent=>new(
      io_llm     = mo_llm
      io_session = lo_session
    ).

    " Run investigation
    TRY.
        lo_agent->investigate( is_params-message ).
      CATCH cx_root INTO DATA(lx_err).
        " Agent failed - session already saved with error status
    ENDTRY.

    " Reload session to get latest state
    lo_session = lo_store->load( lo_session->get_id( ) ).

    " Convert to A2A task
    rs_ = session_to_task( lo_session ).
  ENDMETHOD.


  METHOD get_task.
    " Task ID = Session ID in our implementation
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( iv_task_id ).
    IF lo_session IS NOT BOUND.
      RAISE EXCEPTION TYPE cx_sy_no_handler.
    ENDIF.

    rs_ = session_to_task( lo_session ).
  ENDMETHOD.


  METHOD cancel_task.
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( iv_task_id ).
    IF lo_session IS NOT BOUND.
      RAISE EXCEPTION TYPE cx_sy_no_handler.
    ENDIF.

    lo_session->set_status( 'CANCELED' ).
    lo_store->save( lo_session ).
  ENDMETHOD.


  METHOD list_tasks.
    " Get user's recent sessions via store
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lt_sessions) = lo_store->list( iv_max = iv_max ).

    " Convert each to task summary
    LOOP AT lt_sessions INTO DATA(ls_info).
      TRY.
          DATA(lo_session) = lo_store->load( ls_info-session_id ).
          IF lo_session IS BOUND.
            APPEND session_to_task( lo_session ) TO rt_.
          ENDIF.
        CATCH cx_root.
          " Skip invalid sessions
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.


  METHOD send_message.
    " Ensure we have LLM configured
    IF mo_llm IS NOT BOUND.
      RAISE EXCEPTION TYPE cx_sy_no_handler.
    ENDIF.

    " Load existing session
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( iv_task_id ).
    IF lo_session IS NOT BOUND.
      RAISE EXCEPTION TYPE cx_sy_no_handler.
    ENDIF.

    " Create agent and continue conversation
    DATA(lo_agent) = zcl_llm_00_research_agent=>new(
      io_llm     = mo_llm
      io_session = lo_session
    ).

    TRY.
        lo_agent->continue(
          io_session = lo_session
          iv_hint    = iv_message
        ).
      CATCH cx_root INTO DATA(lx_err).
        " Error handled by agent
    ENDTRY.

    " Reload and return
    lo_session = lo_store->load( iv_task_id ).
    rs_ = session_to_task( lo_session ).
  ENDMETHOD.


  METHOD map_status_to_state.
    CASE to_upper( iv_status ).
      WHEN 'NEW'.
        rv_ = zif_llm_00_a2a=>c_task_state-submitted.
      WHEN 'IN_PROGRESS' OR 'RUNNING'.
        rv_ = zif_llm_00_a2a=>c_task_state-working.
      WHEN 'COMPLETE' OR 'COMPLETED'.
        rv_ = zif_llm_00_a2a=>c_task_state-completed.
      WHEN 'PAUSED' OR 'WAITING'.
        rv_ = zif_llm_00_a2a=>c_task_state-input_required.
      WHEN 'CANCELED' OR 'CANCELLED'.
        rv_ = zif_llm_00_a2a=>c_task_state-canceled.
      WHEN 'FAILED' OR 'ERROR'.
        rv_ = zif_llm_00_a2a=>c_task_state-failed.
      WHEN OTHERS.
        rv_ = zif_llm_00_a2a=>c_task_state-working.
    ENDCASE.
  ENDMETHOD.


  METHOD session_to_task.
    DATA(ls_data) = io_session->get_data( ).

    " Basic task info
    rs_-id         = ls_data-session_id.
    rs_-session_id = ls_data-session_id.

    " Status
    rs_-status-state     = map_status_to_state( ls_data-status ).
    rs_-status-message   = ls_data-status.
    rs_-status-timestamp = ls_data-updated_at.

    " Build messages - add initial question as user message
    DATA ls_msg TYPE zif_llm_00_a2a=>ts_message.
    ls_msg-role = 'user'.
    APPEND VALUE #( type = 'text' content = ls_data-question ) TO ls_msg-parts.
    APPEND ls_msg TO rs_-messages.

    " Add answer as agent message if available
    IF ls_data-answer IS NOT INITIAL.
      CLEAR ls_msg.
      ls_msg-role = 'agent'.
      APPEND VALUE #( type = 'text' content = ls_data-answer ) TO ls_msg-parts.
      APPEND ls_msg TO rs_-messages.
    ENDIF.

    " Extract artifacts
    rs_-artifacts = extract_artifacts( io_session ).
  ENDMETHOD.


  METHOD extract_artifacts.
    DATA(ls_data) = io_session->get_data( ).

    " Add findings as artifacts
    LOOP AT ls_data-findings INTO DATA(ls_finding).
      APPEND VALUE #(
        id          = |finding-{ sy-tabix }|
        name        = ls_finding-title
        type        = 'text'
        description = ls_finding-category
        content     = ls_finding-description
      ) TO rt_.
    ENDLOOP.

    " Add conclusions as artifacts
    LOOP AT ls_data-conclusions INTO DATA(ls_concl).
      APPEND VALUE #(
        id          = |conclusion-{ sy-tabix }|
        name        = ls_concl-topic
        type        = 'text'
        description = |Confidence: { ls_concl-confidence }|
        content     = ls_concl-conclusion
      ) TO rt_.
    ENDLOOP.

    " Add final answer as summary artifact
    IF ls_data-answer IS NOT INITIAL.
      APPEND VALUE #(
        id          = 'summary'
        name        = 'Investigation Summary'
        type        = 'text'
        description = 'Final answer from the research agent'
        content     = ls_data-answer
      ) TO rt_.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
