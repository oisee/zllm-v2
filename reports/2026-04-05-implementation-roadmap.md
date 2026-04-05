# Implementation Roadmap: Agent Runtime Upgrades

Date: 2026-04-05
Depends on: `reports/2026-04-05-gap-matrix.md`

---

## Phase 1: Compaction Engine

**Goal:** Long investigations no longer lose direction or blow token budgets.

### 1.1 Conversation message persistence in session

The current session tracks `tt_tool_trace` (tool calls and results) but does NOT store the actual LLM conversation messages. Compaction requires access to the message sequence.

**What to do:**

Add to `zif_llm_00_session`:

```abap
TYPES: BEGIN OF ts_content_block,
         type        TYPE string,   " text | tool_use | tool_result
         text        TYPE string,
         tool_use_id TYPE string,
         tool_name   TYPE string,
         input       TYPE string,
         output      TYPE string,
         is_error    TYPE abap_bool,
       END OF ts_content_block.
TYPES tt_content_blocks TYPE STANDARD TABLE OF ts_content_block WITH EMPTY KEY.

TYPES: BEGIN OF ts_message,
         role   TYPE string,   " user | assistant | tool | system
         blocks TYPE tt_content_blocks,
       END OF ts_message.
TYPES tt_messages TYPE STANDARD TABLE OF ts_message WITH EMPTY KEY.

METHODS push_message IMPORTING is_msg TYPE ts_message.
METHODS get_messages RETURNING VALUE(rt_) TYPE tt_messages.
METHODS replace_messages IMPORTING it_msg TYPE tt_messages.
```

Add `messages` field to `ts_session`.

**Integration point:** `zcl_llm_00_executor::run_claude()` and `run_openai()` — after building each `lt_messages` entry, also call `mo_session->push_message()`.

**Effort:** M | **Risk:** MED (touches executor + session boundary)

### 1.2 Compaction engine

**New class:** `zcl_llm_00_compactor`

```abap
CLASS zcl_llm_00_compactor DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ts_config,
             preserve_recent TYPE i VALUE 6,        " messages to keep verbatim
             token_threshold TYPE i VALUE 80000,     " trigger compaction above this
             summary_budget  TYPE i VALUE 2000,      " max summary chars
           END OF ts_config.

    TYPES: BEGIN OF ts_result,
             compacted   TYPE abap_bool,
             summary     TYPE string,
             messages    TYPE zif_llm_00_session=>tt_messages,  " new message list
             removed     TYPE i,                               " messages removed
           END OF ts_result.

    CLASS-METHODS new
      IMPORTING is_config  TYPE ts_config OPTIONAL
                io_llm     TYPE REF TO zif_llm_00_llm_lazy OPTIONAL  " for LLM-based summary
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_compactor.

    METHODS should_compact
      IMPORTING it_messages TYPE zif_llm_00_session=>tt_messages
      RETURNING VALUE(rv_)  TYPE abap_bool.

    METHODS compact
      IMPORTING it_messages        TYPE zif_llm_00_session=>tt_messages
                iv_prior_summary   TYPE string OPTIONAL
      RETURNING VALUE(rs_)         TYPE ts_result.

  PRIVATE SECTION.
    DATA ms_config TYPE ts_config.
    DATA mo_llm    TYPE REF TO zif_llm_00_llm_lazy.

    METHODS segment
      IMPORTING it_messages    TYPE zif_llm_00_session=>tt_messages
      EXPORTING et_old         TYPE zif_llm_00_session=>tt_messages
                et_recent      TYPE zif_llm_00_session=>tt_messages.

    METHODS summarize
      IMPORTING it_messages      TYPE zif_llm_00_session=>tt_messages
                iv_prior_summary TYPE string OPTIONAL
      RETURNING VALUE(rv_)       TYPE string.

    METHODS build_continuation_message
      IMPORTING iv_summary     TYPE string
      RETURNING VALUE(rs_)     TYPE zif_llm_00_session=>ts_message.
ENDCLASS.
```

**Summarization strategy (rule-based first, LLM-based optional):**

Rule-based `summarize()`:
1. Extract tool names used (from tool_use blocks)
2. Extract ABAP objects mentioned (grep `Z*`, `CL_*`, table names from tool arguments)
3. Extract findings and conclusions already in session
4. Extract last user requests
5. Identify pending plan items
6. Format as structured summary:

```
## Session Summary (compacted)
### Objects Investigated
- ZCL_SD_PRICING_ENGINE, VBAK, KONV, ...
### Tools Used
- search_object(12x), get_source(8x), get_callers(3x), ...
### Key Findings
- [from session.findings]
### Pending Work
- [from session.plan where status != completed]
### Last User Requests
- "investigate tax calculation in SD module"
```

**Continuation injection:**

```
You are continuing a previous investigation.
The earlier conversation has been summarized above.
Resume directly from where you left off.
Do NOT recap or re-explain previous findings.
Focus on completing pending plan items.
```

**Integration in executor:** After each LLM response in the while loop:
```abap
IF mo_compactor IS BOUND AND mo_compactor->should_compact( lt_messages ).
  DATA(ls_compact) = mo_compactor->compact( lt_messages ).
  lt_messages = ls_compact-messages.
  mo_session->replace_messages( lt_messages ).
ENDIF.
```

**Leverage existing infrastructure:**
- `zcl_llm_00_predictoken` — estimate token count for `should_compact()` trigger
- `zcl_llm_00_agent_buffer` — already does 8KB chunking; compaction is the message-level analogue
- `zif_llm_00_session::key_facts` — already captured, feed directly into summary

**Effort:** M | **Risk:** MED

---

## Phase 1.5: Hypervisor Activation

**Goal:** Quality control loop that actually evaluates executor output via LLM.

### 1.5.1 Hypervisor class

**New class:** `zcl_llm_00_hypervisor`

```abap
CLASS zcl_llm_00_hypervisor DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ts_verdict,
             status     TYPE string,   " COMPLETE | INCOMPLETE | CLARIFY
             feedback   TYPE string,   " what's missing or needs clarification
             confidence TYPE string,   " HIGH | MEDIUM | LOW
             missing    TYPE string_table,  " specific missing areas
           END OF ts_verdict.

    CLASS-METHODS new
      IMPORTING io_llm     TYPE REF TO zif_llm_00_llm_lazy
                io_trace   TYPE REF TO zif_llm_00_trace OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_hypervisor.

    METHODS evaluate
      IMPORTING iv_question  TYPE string
                iv_answer    TYPE string
                io_session   TYPE REF TO zif_llm_00_session
      RETURNING VALUE(rs_)   TYPE ts_verdict.

  PRIVATE SECTION.
    DATA mo_llm   TYPE REF TO zif_llm_00_llm_lazy.
    DATA mo_trace TYPE REF TO zif_llm_00_trace.

    METHODS build_eval_prompt
      IMPORTING iv_question TYPE string
                iv_answer   TYPE string
                io_session  TYPE REF TO zif_llm_00_session
      RETURNING VALUE(rv_)  TYPE string.

    METHODS parse_verdict
      IMPORTING iv_response TYPE string
      RETURNING VALUE(rs_)  TYPE ts_verdict.
ENDCLASS.
```

**Evaluation prompt structure:**
```
You are a quality evaluator for an ABAP research investigation.

## Original Question
{question}

## Investigation Summary
- Tool calls: {count}
- Findings: {count}
- Plan completion: {completed}/{total} items
- Key facts discovered: {count}

## Proposed Answer
{answer}

## Evaluation Criteria
1. Does the answer directly address the question?
2. Were sufficient sources investigated?
3. Are conclusions supported by evidence?
4. Are there obvious gaps in the investigation?

Respond in JSON:
{"status":"COMPLETE|INCOMPLETE|CLARIFY","feedback":"...","confidence":"HIGH|MEDIUM|LOW","missing":["..."]}
```

### 1.5.2 Integration into research_agent

Modify `zcl_llm_00_research_agent::investigate()`:

```abap
" After executor completes:
DATA(lo_hyper) = zcl_llm_00_hypervisor=>new( io_llm = mo_llm io_trace = mo_trace ).
DATA(ls_verdict) = lo_hyper->evaluate(
  iv_question = iv_question
  iv_answer   = ls_exec_result-answer
  io_session  = mo_session
).

mo_session->end_hyper_run(
  iv_verdict  = ls_verdict-status
  iv_feedback = ls_verdict-feedback
).

" If INCOMPLETE and we haven't exceeded max hyper runs (2):
IF ls_verdict-status = 'INCOMPLETE' AND lines( mo_session->get_hyper_runs( ) ) < 3.
  " Feed feedback back and run executor again
  DATA(lv_retry_prompt) = build_system_prompt( iv_question ) &&
    |\n## Evaluator Feedback\n{ ls_verdict-feedback }\n| &&
    |\nAddress the gaps identified above. Focus on: | &&
    concat_lines_of( table = ls_verdict-missing sep = ', ' ).
  mo_session->start_hyper_run( ).
  ls_exec_result = lo_executor->run( iv_prompt = lv_retry_prompt iv_max_iterations = 10 ).
  " ... repeat evaluation
ENDIF.
```

**The session types already support this.** `ts_hyper_run` has verdict, feedback, executor_run. `ts_appeal` has action, reason, evidence, limitation. This is just wiring up what was designed.

**Effort:** M | **Risk:** MED

---

## Phase 2: Policy Hooks + Prompt Builder

### 2.1 Hook interface (BAdI-style)

**New interface:** `zif_llm_00_hook`

```abap
INTERFACE zif_llm_00_hook PUBLIC.
  CONSTANTS:
    c_allow TYPE string VALUE 'ALLOW',
    c_warn  TYPE string VALUE 'WARN',
    c_deny  TYPE string VALUE 'DENY'.

  TYPES: BEGIN OF ts_result,
           decision TYPE string,     " ALLOW | WARN | DENY
           message  TYPE string,     " feedback (shown to agent and/or logged)
           reason   TYPE string,     " for audit trail
         END OF ts_result.

  METHODS pre_tool_use
    IMPORTING iv_tool_name TYPE string
              iv_input     TYPE string
    RETURNING VALUE(rs_)   TYPE ts_result.

  METHODS post_tool_use
    IMPORTING iv_tool_name TYPE string
              iv_input     TYPE string
              iv_output    TYPE string
              iv_is_error  TYPE abap_bool
    RETURNING VALUE(rs_)   TYPE ts_result.
ENDINTERFACE.
```

**New class:** `zcl_llm_00_hook_runner`

```abap
CLASS zcl_llm_00_hook_runner DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    METHODS register IMPORTING io_ TYPE REF TO zif_llm_00_hook.
    METHODS run_pre  IMPORTING iv_tool TYPE string iv_input TYPE string
                     RETURNING VALUE(rs_) TYPE zif_llm_00_hook=>ts_result.
    METHODS run_post IMPORTING iv_tool TYPE string iv_input TYPE string
                               iv_output TYPE string iv_is_error TYPE abap_bool
                     RETURNING VALUE(rs_) TYPE zif_llm_00_hook=>ts_result.
  PRIVATE SECTION.
    DATA mt_hooks TYPE STANDARD TABLE OF REF TO zif_llm_00_hook WITH EMPTY KEY.
ENDCLASS.
```

**Built-in hook implementations (examples):**
- `zcl_llm_00_hook_auth` — check S_TABU_DIS for `query_table`, block production client writes
- `zcl_llm_00_hook_audit` — log every tool call to application log (SLG1)
- `zcl_llm_00_hook_restrict` — deny `run_report` for dangerous programs, block FM calls to specific groups

**Integration in executor:** Before `mo_registry->invoke_call()`:
```abap
IF mo_hook_runner IS BOUND.
  DATA(ls_pre) = mo_hook_runner->run_pre( iv_tool = ls_call-name iv_input = ls_call-arguments ).
  IF ls_pre-decision = 'DENY'.
    " Return denial as tool_result error to LLM
    lv_tool_result = ... ls_pre-message ...
    CONTINUE. " skip actual invocation
  ENDIF.
ENDIF.
```

**Effort:** M | **Risk:** MED

### 2.2 Tool registry filtering (enables sub-agent roles in Phase 3)

**Add to `zcl_llm_00_tool_registry`:**

```abap
METHODS filter
  IMPORTING it_allowed TYPE string_table
  RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.
```

Returns a new registry containing only tools whose names appear in `it_allowed`. This is the foundation for role-enforced sub-agents.

**Effort:** S | **Risk:** LOW

### 2.3 Permission level on tool interface

**Add to `zif_llm_00_tool`:**

```abap
CONSTANTS:
  c_perm_readonly TYPE string VALUE 'READONLY',
  c_perm_write    TYPE string VALUE 'WRITE',
  c_perm_execute  TYPE string VALUE 'EXECUTE'.

METHODS get_required_permission
  RETURNING VALUE(rv_) TYPE string.
```

Default implementation in `zcl_llm_00_tool_custom`: return `READONLY`.
Override in write/execute tools: `save_document` -> `WRITE`, `run_report` -> `EXECUTE`.

**Effort:** S | **Risk:** LOW

### 2.4 Layered prompt builder

**New class:** `zcl_llm_00_prompt_builder`

```abap
CLASS zcl_llm_00_prompt_builder DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS c_max_section_chars TYPE i VALUE 4000.
    CONSTANTS c_max_total_chars   TYPE i VALUE 40000.

    METHODS add_section
      IMPORTING iv_name    TYPE string
                iv_content TYPE string
                iv_priority TYPE i DEFAULT 5   " 1=highest, 9=lowest (truncated first)
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_prompt_builder.

    METHODS add_environment
      IMPORTING iv_model    TYPE string
                iv_packages TYPE string_table OPTIONAL
      RETURNING VALUE(ro_)  TYPE REF TO zcl_llm_00_prompt_builder.

    METHODS add_session_summary
      IMPORTING io_session TYPE REF TO zif_llm_00_session
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_prompt_builder.

    METHODS build
      RETURNING VALUE(rv_) TYPE string.

  PRIVATE SECTION.
    TYPES: BEGIN OF ts_section,
             name     TYPE string,
             content  TYPE string,
             priority TYPE i,
             order    TYPE i,
           END OF ts_section.
    DATA mt_sections TYPE SORTED TABLE OF ts_section WITH UNIQUE KEY order.
    DATA mv_counter TYPE i.
ENDCLASS.
```

**Refactor** `zcl_llm_00_research_agent::build_system_prompt()` to use this builder instead of string concatenation.

**Effort:** M | **Risk:** LOW

### 2.5 Deferred tool search

**Add to `zcl_llm_00_tool_registry`:**

```abap
METHODS search
  IMPORTING iv_query       TYPE string
            iv_max_results TYPE i DEFAULT 5
  RETURNING VALUE(rt_)     TYPE string_table.  " matching tool names
```

Score by: exact name match (+10), name prefix (+4), description keyword (+2). Same algorithm as Claw Code.

Register a new agent tool `zcl_llm_00_agent_t_tool_search` that wraps this. Allows the LLM to discover tools not in the initial set.

**Effort:** S | **Risk:** LOW

---

## Phase 3: Sub-Agents + Full Hypervisor Loop

### 3.1 Role-typed sub-agents

**New class:** `zcl_llm_00_sub_agent`

```abap
CLASS zcl_llm_00_sub_agent DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS:
      c_role_explorer TYPE string VALUE 'EXPLORER',
      c_role_planner  TYPE string VALUE 'PLANNER',
      c_role_verifier TYPE string VALUE 'VERIFIER'.

    CLASS-METHODS new
      IMPORTING iv_role    TYPE string
                io_llm     TYPE REF TO zif_llm_00_llm_lazy
                io_trace   TYPE REF TO zif_llm_00_trace OPTIONAL
                io_session TYPE REF TO zif_llm_00_session OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_sub_agent.

    METHODS run
      IMPORTING iv_prompt TYPE string
      RETURNING VALUE(rs_) TYPE zcl_llm_00_executor=>ts_result.
ENDCLASS.
```

**Tool subsets by role (enforced via `zcl_llm_00_tool_registry::filter()`):**

| Role | Allowed Tools |
|---|---|
| EXPLORER | search_object, get_source, get_callers, get_callees, get_table, get_cds, grep_source, read_buffer, search_buffer, get_messages, get_domain_values, get_enhancements |
| PLANNER | write_plan, add_finding, create_doc, save_document, list_documents, search_documents, list_sessions, search_sessions |
| VERIFIER | run_report, get_source, search_object, query_table, get_enhancements |

**Integration:** Register a meta-tool `spawn_agent` in the research agent that the LLM can call to delegate sub-tasks.

### 3.2 Full hypervisor multi-pass

Enhance Phase 1.5 hypervisor to support:
- Configurable max passes (default 2)
- Quality score tracking across passes
- Automatic escalation to user if CLARIFY verdict
- Verdict history in session for analysis

### 3.3 Config-driven tool policy

Move tool allowlists and permission rules from code to configuration (customizing table or .env style):

```
TOOL_POLICY_EXPLORER=search_object,get_source,get_callers,...
TOOL_POLICY_VERIFIER=run_report,get_source,...
TOOL_DENY=run_report:RSPARAM00,query_table:USR02
```

---

## Dependency Graph

```
Phase 1.1 (message persistence)
    |
    v
Phase 1.2 (compaction) -----> Phase 2.4 (prompt builder)
    |                                |
    v                                v
Phase 1.5 (hypervisor) -----> Phase 3.2 (multi-pass)
                                     |
Phase 2.1 (hooks) ----------> Phase 2.2 (registry filter)
    |                                |
    v                                v
Phase 2.3 (permissions) ----> Phase 3.1 (sub-agents)
                                     |
Phase 2.5 (tool search)             v
                              Phase 3.3 (config-driven policy)
```

**Critical path:** 1.1 -> 1.2 -> 1.5 (everything else can be parallelized)

---

## Effort Summary

| Phase | Items | Total Effort | Cumulative |
|---|---|---|---|
| 1 (compaction) | 1.1 + 1.2 | ~3 days | 3 days |
| 1.5 (hypervisor) | 1.5.1 + 1.5.2 | ~2 days | 5 days |
| 2 (hooks + prompt) | 2.1-2.5 | ~4 days | 9 days |
| 3 (sub-agents) | 3.1-3.3 | ~4 days | 13 days |
