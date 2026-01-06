INTERFACE zif_llm_00_session PUBLIC.

  "--------------------------------------------------------------------
  " Session data types
  "--------------------------------------------------------------------
  TYPES: BEGIN OF ts_tool_trace,
           call_id   TYPE string,
           tool_name TYPE string,
           arguments TYPE string,
           result    TYPE string,
           buffer_id TYPE string,
           success   TYPE abap_bool,
           duration  TYPE i,
           timestamp TYPE timestampl,
         END OF ts_tool_trace.
  TYPES tt_tool_trace TYPE STANDARD TABLE OF ts_tool_trace WITH EMPTY KEY.

  TYPES: BEGIN OF ts_finding_ref,
           index    TYPE i,
           category TYPE string,
           title    TYPE string,
         END OF ts_finding_ref.
  TYPES tt_finding_ref TYPE STANDARD TABLE OF ts_finding_ref WITH EMPTY KEY.

  TYPES: BEGIN OF ts_conclusion,
           iteration  TYPE i,
           topic      TYPE string,
           conclusion TYPE string,
           confidence TYPE string,
           sources    TYPE string,
         END OF ts_conclusion.
  TYPES tt_conclusions TYPE STANDARD TABLE OF ts_conclusion WITH EMPTY KEY.

  TYPES: BEGIN OF ts_key_fact,
           fact_id  TYPE string,
           category TYPE string,
           fact     TYPE string,
           source   TYPE string,
         END OF ts_key_fact.
  TYPES tt_key_facts TYPE STANDARD TABLE OF ts_key_fact WITH EMPTY KEY.

  TYPES: BEGIN OF ts_appeal,
           action     TYPE string,
           reason     TYPE string,
           evidence   TYPE string,
           limitation TYPE string,
         END OF ts_appeal.

  TYPES: BEGIN OF ts_executor_run,
           iterations  TYPE i,
           tool_calls  TYPE tt_tool_trace,
           findings    TYPE tt_finding_ref,
           conclusions TYPE tt_conclusions,
           answer      TYPE string,
           appeal      TYPE ts_appeal,
         END OF ts_executor_run.

  TYPES: BEGIN OF ts_hyper_run,
           hyper_id   TYPE i,
           started_at TYPE timestampl,
           ended_at   TYPE timestampl,
           verdict    TYPE string,
           feedback   TYPE string,
           executor   TYPE ts_executor_run,
         END OF ts_hyper_run.
  TYPES tt_hyper_runs TYPE STANDARD TABLE OF ts_hyper_run WITH EMPTY KEY.

  "--------------------------------------------------------------------
  " Plan item types (for structured task planning)
  "--------------------------------------------------------------------
  CONSTANTS:
    c_plan_pending     TYPE string VALUE 'pending',
    c_plan_in_progress TYPE string VALUE 'in_progress',
    c_plan_completed   TYPE string VALUE 'completed',
    c_plan_blocked     TYPE string VALUE 'blocked'.

  TYPES: BEGIN OF ts_plan_item,
           item_id     TYPE i,
           content     TYPE string,      " What to do (imperative)
           active_form TYPE string,      " Present continuous form
           status      TYPE string,      " pending|in_progress|completed|blocked
           notes       TYPE string,      " Optional notes/blockers
           started_at  TYPE timestampl,
           ended_at    TYPE timestampl,
         END OF ts_plan_item.
  TYPES tt_plan_items TYPE STANDARD TABLE OF ts_plan_item WITH EMPTY KEY.

  TYPES: BEGIN OF ts_session,
           session_id       TYPE string,
           question         TYPE string,
           status           TYPE string,
           created_at       TYPE timestampl,
           updated_at       TYPE timestampl,
           packages         TYPE string_table,
           plan             TYPE tt_plan_items,      " Investigation plan
           hyper_runs       TYPE tt_hyper_runs,
           findings         TYPE zif_llm_00_agent_ctx=>tt_findings,
           conclusions      TYPE tt_conclusions,
           key_facts        TYPE tt_key_facts,
           artifacts        TYPE zif_llm_00_agent_ctx=>tt_artifacts,
           answer           TYPE string,
           total_tool_calls TYPE i,
           total_tokens     TYPE i,
           total_duration   TYPE i,
         END OF ts_session.

  CONSTANTS:
    c_status_new         TYPE string VALUE 'NEW',
    c_status_in_progress TYPE string VALUE 'IN_PROGRESS',
    c_status_complete    TYPE string VALUE 'COMPLETE',
    c_status_paused      TYPE string VALUE 'PAUSED',
    c_status_appealed    TYPE string VALUE 'APPEALED'.

  "--------------------------------------------------------------------
  " Session lifecycle
  "--------------------------------------------------------------------
  METHODS get_id RETURNING VALUE(rv_) TYPE string.
  METHODS get_status RETURNING VALUE(rv_) TYPE string.
  METHODS set_status IMPORTING iv_ TYPE string.
  METHODS get_question RETURNING VALUE(rv_) TYPE string.

  "--------------------------------------------------------------------
  " Hypervisor tracking
  "--------------------------------------------------------------------
  METHODS start_hyper_run RETURNING VALUE(rv_id) TYPE i.
  METHODS end_hyper_run
    IMPORTING iv_verdict  TYPE string
              iv_feedback TYPE string OPTIONAL.
  METHODS get_current_hyper_id RETURNING VALUE(rv_) TYPE i.

  "--------------------------------------------------------------------
  " Tool call tracking (within executor run)
  "--------------------------------------------------------------------
  METHODS log_tool_call
    IMPORTING iv_tool_name TYPE string
              iv_arguments TYPE string
              iv_call_id   TYPE string.

  METHODS log_tool_result
    IMPORTING iv_call_id   TYPE string
              iv_success   TYPE abap_bool
              iv_result    TYPE string
              iv_buffer_id TYPE string OPTIONAL
              iv_duration  TYPE i.

  METHODS inc_iteration.

  "--------------------------------------------------------------------
  " Findings / conclusions / key facts (LEAN AI)
  "--------------------------------------------------------------------
  METHODS add_finding
    IMPORTING iv_category TYPE string
              iv_title    TYPE string
              iv_content  TYPE string.

  METHODS add_conclusion
    IMPORTING iv_topic      TYPE string
              iv_conclusion TYPE string
              iv_confidence TYPE string DEFAULT 'MEDIUM'.

  METHODS add_key_fact
    IMPORTING iv_category TYPE string
              iv_fact     TYPE string
              iv_source   TYPE string.

  "--------------------------------------------------------------------
  " Results
  "--------------------------------------------------------------------
  METHODS set_answer IMPORTING iv_ TYPE string.
  METHODS set_executor_answer IMPORTING iv_ TYPE string.
  METHODS set_appeal IMPORTING is_ TYPE ts_appeal.

  "--------------------------------------------------------------------
  " Plan management (Claude Code best practices)
  "--------------------------------------------------------------------
  METHODS set_plan
    IMPORTING it_items TYPE tt_plan_items.

  METHODS add_plan_item
    IMPORTING iv_content     TYPE string
              iv_active_form TYPE string
    RETURNING VALUE(rv_id)   TYPE i.

  METHODS update_plan_item
    IMPORTING iv_item_id TYPE i
              iv_status  TYPE string
              iv_notes   TYPE string OPTIONAL.

  METHODS get_plan RETURNING VALUE(rt_) TYPE tt_plan_items.

  METHODS get_current_plan_item RETURNING VALUE(rs_) TYPE ts_plan_item.

  "--------------------------------------------------------------------
  " Data access
  "--------------------------------------------------------------------
  METHODS get_data RETURNING VALUE(rs_) TYPE ts_session.
  METHODS get_findings RETURNING VALUE(rt_) TYPE zif_llm_00_agent_ctx=>tt_findings.
  METHODS get_conclusions RETURNING VALUE(rt_) TYPE tt_conclusions.
  METHODS get_hyper_runs RETURNING VALUE(rt_) TYPE tt_hyper_runs.

  "--------------------------------------------------------------------
  " Export
  "--------------------------------------------------------------------
  METHODS to_json RETURNING VALUE(rv_) TYPE string.
  METHODS to_markdown RETURNING VALUE(rv_) TYPE string.

ENDINTERFACE.
