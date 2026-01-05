# Investigation Session Design - Hierarchical Tracing

**Date:** 2026-01-04
**Status:** DESIGN

---

## Problem

Current state:
- Trace is flat (tool_call, tool_result, in, out)
- No hierarchy (hypervisor → executor → tools)
- Findings/artifacts stored separately from trace
- No session persistence - results lost on completion
- Can't resume interrupted investigations

---

## Proposed: Investigation Session

```
┌─────────────────────────────────────────────────────────────────────┐
│                    INVESTIGATION SESSION                             │
│  session_id: "INV_20260104_143022_001"                              │
│  question: "How does Vertex tax calculation work?"                  │
│  status: IN_PROGRESS | COMPLETE | PAUSED | APPEALED                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌─────────────────────────────────────────────────────────────┐    │
│  │ HYPERVISOR ITERATION 1                                       │    │
│  │ verdict: INCOMPLETE                                          │    │
│  │ feedback: "Missing error handling analysis"                  │    │
│  │                                                              │    │
│  │   ┌─────────────────────────────────────────────────────┐   │    │
│  │   │ EXECUTOR RUN 1 (iterations 1-5)                      │   │    │
│  │   │                                                      │   │    │
│  │   │   [TOOL] search_object("*VERTEX*") → 12 objects     │   │    │
│  │   │   [TOOL] get_source("ZCL_TAX_VERTEX") → 450 lines   │   │    │
│  │   │   [TOOL] get_callers("ZCL_TAX_VERTEX") → 8 callers  │   │    │
│  │   │   [FINDING] "Vertex uses RFC to external service"   │   │    │
│  │   │   [TOOL] query_table("TAXUSVER") → config data      │   │    │
│  │   │   [CONCLUSION] "Tax calc via Vertex RFC" (HIGH)     │   │    │
│  │   │                                                      │   │    │
│  │   │ answer: "Vertex uses RFC, configured in TAXUSVER..."│   │    │
│  │   └─────────────────────────────────────────────────────┘   │    │
│  └─────────────────────────────────────────────────────────────┘    │
│                                                                      │
│  ┌─────────────────────────────────────────────────────────────┐    │
│  │ HYPERVISOR ITERATION 2                                       │    │
│  │ verdict: COMPLETE                                            │    │
│  │                                                              │    │
│  │   ┌─────────────────────────────────────────────────────┐   │    │
│  │   │ EXECUTOR RUN 2 (iterations 6-8)                      │   │    │
│  │   │                                                      │   │    │
│  │   │   [TOOL] grep_source("EXCEPTION", "ZCL_TAX*")       │   │    │
│  │   │   [TOOL] get_messages("TXUS") → error messages      │   │    │
│  │   │   [FINDING] "Error handling uses CX_TAX_ERROR"      │   │    │
│  │   │   [CONCLUSION] "Standard exception handling" (HIGH) │   │    │
│  │   │                                                      │   │    │
│  │   │ answer: "Added error handling analysis..."          │   │    │
│  │   └─────────────────────────────────────────────────────┘   │    │
│  └─────────────────────────────────────────────────────────────┘    │
│                                                                      │
├─────────────────────────────────────────────────────────────────────┤
│ CONSOLIDATED RESULTS                                                 │
│  findings: 5                                                        │
│  conclusions: 3                                                     │
│  key_facts: 12                                                      │
│  artifacts: 1 (summary.md)                                          │
│  total_tool_calls: 8                                                │
│  total_tokens: ~15000                                               │
└─────────────────────────────────────────────────────────────────────┘
```

---

## Data Model

### Session Structure

```abap
TYPES: BEGIN OF ts_session,
         session_id     TYPE string,
         question       TYPE string,
         status         TYPE string,       " IN_PROGRESS|COMPLETE|PAUSED|APPEALED
         created_at     TYPE timestampl,
         updated_at     TYPE timestampl,
         packages       TYPE string_table,

         " Hypervisor iterations
         hyper_runs     TYPE tt_hyper_run,

         " Consolidated results (LEAN AI - don't lose these!)
         findings       TYPE zif_llm_00_agent_ctx=>tt_findings,
         conclusions    TYPE tt_conclusions,
         key_facts      TYPE tt_key_facts,
         artifacts      TYPE zif_llm_00_agent_ctx=>tt_artifacts,

         " Final answer
         answer         TYPE string,

         " Stats
         total_tool_calls TYPE i,
         total_tokens     TYPE i,
         total_duration   TYPE i,
       END OF ts_session.

TYPES: BEGIN OF ts_hyper_run,
         hyper_id    TYPE i,
         started_at  TYPE timestampl,
         verdict     TYPE string,         " COMPLETE|INCOMPLETE|CLARIFY
         feedback    TYPE string,
         executor    TYPE ts_executor_run,
       END OF ts_hyper_run.

TYPES: BEGIN OF ts_executor_run,
         iterations  TYPE i,
         tool_calls  TYPE tt_tool_trace,
         findings    TYPE tt_finding_ref,  " References to session findings
         conclusions TYPE tt_conclusion_ref,
         answer      TYPE string,
         appeal      TYPE ts_appeal,       " If executor appealed
       END OF ts_executor_run.

TYPES: BEGIN OF ts_tool_trace,
         call_id    TYPE string,
         tool_name  TYPE string,
         arguments  TYPE string,
         result     TYPE string,          " Truncated if large
         buffer_id  TYPE string,          " Full result in buffer
         success    TYPE abap_bool,
         duration   TYPE i,
         timestamp  TYPE timestampl,
       END OF ts_tool_trace.
```

---

## Interface: ZIF_LLM_00_SESSION

```abap
INTERFACE zif_llm_00_session PUBLIC.

  " Session lifecycle
  METHODS get_id RETURNING VALUE(rv_) TYPE string.
  METHODS get_status RETURNING VALUE(rv_) TYPE string.
  METHODS pause.
  METHODS resume.

  " Hypervisor tracking
  METHODS start_hyper_run RETURNING VALUE(rv_id) TYPE i.
  METHODS end_hyper_run
    IMPORTING iv_verdict  TYPE string
              iv_feedback TYPE string OPTIONAL.

  " Executor tracking (within hypervisor run)
  METHODS log_tool_call
    IMPORTING iv_tool_name TYPE string
              iv_arguments TYPE string
              iv_call_id   TYPE string.

  METHODS log_tool_result
    IMPORTING iv_call_id  TYPE string
              iv_success  TYPE abap_bool
              iv_result   TYPE string
              iv_buffer_id TYPE string OPTIONAL
              iv_duration TYPE i.

  " Findings/conclusions (LEAN AI - preserved!)
  METHODS add_finding
    IMPORTING iv_category TYPE string
              iv_title    TYPE string
              iv_content  TYPE string.

  METHODS add_conclusion
    IMPORTING iv_topic      TYPE string
              iv_conclusion TYPE string
              iv_confidence TYPE string.

  METHODS add_key_fact
    IMPORTING iv_category TYPE string
              iv_fact     TYPE string
              iv_source   TYPE string.

  " Results
  METHODS set_answer IMPORTING iv_ TYPE string.
  METHODS get_session_data RETURNING VALUE(rs_) TYPE ts_session.

  " Persistence
  METHODS save.                           " Save to table/file
  METHODS export_json RETURNING VALUE(rv_) TYPE string.
  METHODS export_markdown RETURNING VALUE(rv_) TYPE string.

ENDINTERFACE.
```

---

## Session Manager

```abap
CLASS zcl_llm_00_session_mgr DEFINITION PUBLIC CREATE PRIVATE.
  PUBLIC SECTION.
    CLASS-METHODS new_session
      IMPORTING iv_question TYPE string
                it_packages TYPE string_table OPTIONAL
      RETURNING VALUE(ro_)  TYPE REF TO zif_llm_00_session.

    CLASS-METHODS load_session
      IMPORTING iv_session_id TYPE string
      RETURNING VALUE(ro_)    TYPE REF TO zif_llm_00_session.

    CLASS-METHODS list_sessions
      IMPORTING iv_status    TYPE string OPTIONAL
                iv_from_date TYPE d OPTIONAL
      RETURNING VALUE(rt_)   TYPE tt_session_info.

    CLASS-METHODS delete_session
      IMPORTING iv_session_id TYPE string.
ENDCLASS.
```

---

## Integration with Research Agent

```abap
METHOD investigate.
  " Create or resume session
  IF io_session IS BOUND.
    mo_session = io_session.
    mo_session->resume( ).
  ELSE.
    mo_session = zcl_llm_00_session_mgr=>new_session(
      iv_question = iv_question
      it_packages = mt_packages
    ).
  ENDIF.

  " Hypervisor loop
  WHILE lv_hyper_iteration < c_max_hyper_iterations.
    DATA(lv_hyper_id) = mo_session->start_hyper_run( ).

    " Run executor (tools are logged to session)
    DATA(ls_exec_result) = run_executor_with_session( ).

    " Evaluate with hypervisor
    DATA(ls_verdict) = mo_hypervisor->evaluate( ... ).

    mo_session->end_hyper_run(
      iv_verdict  = ls_verdict-status
      iv_feedback = ls_verdict-feedback
    ).

    IF ls_verdict-status = 'COMPLETE'.
      EXIT.
    ENDIF.

    " Handle appeals...
  ENDWHILE.

  " Save session (preserves all LEAN AI work!)
  mo_session->set_answer( ls_result-answer ).
  mo_session->save( ).

  rs_-session_id = mo_session->get_id( ).
ENDMETHOD.
```

---

## Persistence Options

### Option 1: Custom Table (ZLLM_SESSIONS)

```abap
" Header table
ZLLM_SESSIONS:
  SESSION_ID   TYPE CHAR32 KEY
  QUESTION     TYPE STRING
  STATUS       TYPE CHAR20
  CREATED_AT   TYPE TIMESTAMPL
  ANSWER       TYPE STRING
  JSON_DATA    TYPE STRING    " Full session as JSON (CLOB)

" Or separate detail tables for findings, tool calls, etc.
```

### Option 2: File-based (JSON)

```
/usr/sap/<SID>/sessions/
  INV_20260104_143022_001.json
  INV_20260104_150000_002.json
```

### Option 3: Application Log (SLG1)

Use SAP's built-in application log:
- Object: ZLLM
- Subobject: INVESTIGATION
- External ID: session_id

---

## Debug/Trace View

```abap
REPORT zllm_session_viewer.

" Load session
DATA(lo_session) = zcl_llm_00_session_mgr=>load_session( p_session ).
DATA(ls_data) = lo_session->get_session_data( ).

" Display hierarchical tree
cl_salv_tree=>...

" Or export to markdown for analysis
DATA(lv_md) = lo_session->export_markdown( ).

" Output:
" # Investigation: How does Vertex tax calculation work?
" Session: INV_20260104_143022_001
" Status: COMPLETE
"
" ## Hypervisor Iteration 1
" Verdict: INCOMPLETE
" Feedback: "Missing error handling analysis"
"
" ### Executor Run (5 iterations, 5 tool calls)
" | # | Tool | Arguments | Result |
" |---|------|-----------|--------|
" | 1 | search_object | "*VERTEX*" | 12 objects found |
" | 2 | get_source | "ZCL_TAX_VERTEX" | 450 lines |
" ...
"
" ### Findings
" - [CONFIG] Vertex uses RFC to external service
" - [CODE] Tax calculation in method CALCULATE_TAX
"
" ## Hypervisor Iteration 2
" Verdict: COMPLETE
" ...
"
" ## Final Answer
" Vertex tax calculation works by...
"
" ## Statistics
" - Total tool calls: 8
" - Total tokens: ~15000
" - Duration: 45 seconds
```

---

## Benefits

1. **LEAN AI** - Nothing is lost
   - All findings preserved
   - All conclusions captured
   - Tool results buffered
   - Can review/reuse later

2. **Debuggable**
   - Hierarchical view of entire investigation
   - See exactly what hypervisor asked for
   - See how executor responded
   - Trace every tool call

3. **Resumable**
   - Pause long investigations
   - Resume with full context
   - Handle user appeals mid-flow

4. **Auditable**
   - Full history of AI decisions
   - Why was this conclusion reached?
   - What evidence supports it?

---

## Implementation Priority

1. **Phase 1**: Basic session structure + logging
2. **Phase 2**: Persistence (JSON file or table)
3. **Phase 3**: Session viewer report
4. **Phase 4**: Resume functionality

---

*Design for consolidated investigation tracing*
