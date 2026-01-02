# ZLLM Trace Integration & Evaluation Vision

**Date:** 2026-01-02
**Status:** PROPOSED

---

## Part 1: Current Trace Integration

### How Traces Flow Through ZLLM Classes

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              USER CODE                                       │
│   lo_llm->q( io_payload )                                                   │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                        ZCL_LLM_00_LLM_LAZY                                  │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │ CLASS-DATA: go_trace TYPE REF TO zif_llm_00_trace                   │    │
│  │ CLASS-DATA: gv_debug TYPE sap_bool                                  │    │
│  │                                                                     │    │
│  │ METHOD q:                                                           │    │
│  │   lv_json = io_->to_json( )                                        │    │
│  │   lv_k = lv_json  ←─── Cache key = REQUEST JSON                    │    │
│  │   IF mo_cache->get( lv_k ) → return cached                         │    │
│  │   lo_http = api_send( lv_json )  ──→ _in( lv_json )  ──→ TRACE IN  │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                      ZCL_LLM_00_LLM_RESPONSE                                │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │ CLASS-DATA: go_trace TYPE REF TO zif_llm_00_trace                   │    │
│  │                                                                     │    │
│  │ METHOD v:                                                           │    │
│  │   mv_v = api_receive( )  ──→ _out( rv_ )  ──→ TRACE OUT            │    │
│  │   mo_cache->put( k = mv_k, v = mv_v )  ←── Stores RESPONSE only    │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                        ZCL_LLM_00_EXECUTOR                                  │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │ DATA: mo_trace TYPE REF TO zif_llm_00_trace                         │    │
│  │                                                                     │    │
│  │ Agent loop:                                                         │    │
│  │   WHILE has_tool_calls:                                             │    │
│  │     Parse tool calls from response                                  │    │
│  │     FOR EACH tool_call:                                             │    │
│  │       mo_trace->tool_call( )  ──→ TRACE TOOL_CALL                  │    │
│  │       result = registry->invoke( )                                  │    │
│  │       mo_trace->tool_result( )  ──→ TRACE TOOL_RESULT              │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                        ZCL_LLM_00_TOOL_*                                    │
│  ┌─────────────────────────────────────────────────────────────────────┐    │
│  │ DATA: mo_trace TYPE REF TO zif_llm_00_trace                         │    │
│  │                                                                     │    │
│  │ METHOD invoke:                                                      │    │
│  │   mo_trace->tool_call( )    ← if called directly                   │    │
│  │   ... execute ...                                                   │    │
│  │   mo_trace->tool_result( )  ← with duration                        │    │
│  └─────────────────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Trace Entry Structure

```abap
TYPES: BEGIN OF ts_trace_entry,
         timestamp TYPE timestampl,    " When it happened
         level     TYPE i,             " 1=basic, 2=tools, 3=detail
         direction TYPE string,        " IN|OUT|TOOL_CALL|TOOL_RESULT|ERROR|TIMING
         id        TYPE string,        " Correlation ID (call_id for tools)
         content   TYPE string,        " The actual data
         duration  TYPE i,             " Execution time in ms
         metadata  TYPE string,        " JSON for extra data
       END OF ts_trace_entry.
```

### Current Limitations

1. **No Request-Response Correlation ID**
   - Trace `IN` and `OUT` use same `iv_id = 'ZCL_LLM_00_LLM_LAZY'`
   - In parallel scenarios, impossible to match which response belongs to which request

2. **Cache Stores Response Only**
   - Key = Hash of request JSON
   - Value = Response JSON
   - No way to query "what was the original request for this response?"

3. **No Persistent Trace Storage**
   - `ZCL_LLM_00_TRACE` is in-memory only
   - Lost when session ends

---

## Part 2: Current Cache Architecture

### Table: ZLLM_00_CACHE

```sql
key mandt   : mandt not null
key seed    : int4 not null        -- Environment/context isolation
key k       : hash160 not null     -- SHA1 hash of REQUEST JSON
    v       : rawstring            -- RESPONSE (compressed via codec)
    ts      : timestamp            -- Created timestamp
    cdate   : datum                -- Created date
    accessed: int4                 -- Access counter
    adate   : datum                -- Last access date
```

### How Cache Key is Computed

```abap
" In ZCL_LLM_00_LLM_LAZY=>q()
DATA(lv_json) = io_->to_json( ).     " Serialize request payload
DATA(lv_k) = lv_json.                " Key = full JSON string
DATA(lv_hash) = zcl_llm=>string_hash( lv_k ).  " SHA1 hash

" Later in ZCL_LLM_00_LLM_RESPONSE=>v()
mo_cache->put( k = mv_k, v = mv_v ).  " Stores response under request hash
```

### Problem: Request is Not Stored

The cache stores:
- **Key**: Hash(Request JSON) - one-way, cannot recover original
- **Value**: Response JSON

We **cannot** answer:
- "What request produced this response?"
- "Show me all Q-A pairs for evaluation"
- "Find similar requests"

---

## Part 3: Proposed Vision - Request-Response Correlation

### New Table: ZLLM_00_QA (Question-Answer Pairs)

```sql
define table zllm_00_qa {
  key mandt       : mandt not null;
  key qa_id       : sysuuid_c32 not null;     -- Unique ID for this Q-A pair

  -- Request side
  req_hash        : hash160;                   -- SHA1 of request (links to cache)
  req_json        : abap.rawstring(0);         -- Full request JSON (compressed)
  req_prompt_hash : hash160;                   -- Hash of just the prompt text
  req_model       : abap.char(100);            -- Model name
  req_ts          : timestampl;                -- Request timestamp

  -- Response side
  resp_json       : abap.rawstring(0);         -- Full response JSON (compressed)
  resp_content    : abap.string(0);            -- Extracted text content
  resp_tokens_in  : int4;                      -- Input tokens
  resp_tokens_out : int4;                      -- Output tokens
  resp_duration   : int4;                      -- Response time in ms
  resp_ts         : timestampl;                -- Response timestamp

  -- Correlation & Context
  session_id      : sysuuid_c32;               -- Group related Q-A pairs
  parent_qa_id    : sysuuid_c32;               -- For multi-turn conversations
  tool_calls      : int4;                      -- Number of tool calls
  iteration       : int4;                      -- Iteration in agent loop

  -- Evaluation & Classification
  seed            : int4;                      -- Environment seed
  category        : abap.char(50);             -- User-defined category
  eval_score      : abap.dec(5,2);            -- Evaluation score (0-100)
  eval_notes      : abap.string(0);           -- Evaluation notes
  is_anonymized   : abap_bool;                 -- Has been anonymized

  -- Metadata
  cdate           : datum;
  ctime           : uzeit;
  created_by      : uname;
}
```

### New Table: ZLLM_00_QA_TOOLS (Tool Calls within Q-A)

```sql
define table zllm_00_qa_tools {
  key mandt       : mandt not null;
  key qa_id       : sysuuid_c32 not null;      -- Links to ZLLM_00_QA
  key tool_seq    : int4 not null;             -- Sequence number

  tool_name       : abap.char(100);
  tool_args       : abap.rawstring(0);         -- Arguments JSON
  tool_result     : abap.rawstring(0);         -- Result JSON
  tool_success    : abap_bool;
  tool_duration   : int4;                      -- Duration in ms
}
```

### How Correlation Works

```
                    ┌──────────────────────────────────────────┐
                    │           SESSION (session_id)           │
                    └──────────────────────────────────────────┘
                                        │
          ┌─────────────────────────────┼─────────────────────────────┐
          ▼                             ▼                             ▼
   ┌─────────────┐               ┌─────────────┐               ┌─────────────┐
   │   QA #1     │──parent_qa──▶│   QA #2     │──parent_qa──▶│   QA #3     │
   │  (initial)  │               │  (follow-up)│               │  (final)    │
   └─────────────┘               └─────────────┘               └─────────────┘
          │                             │                             │
          ▼                             ▼                             ▼
   ┌─────────────┐               ┌─────────────┐               ┌─────────────┐
   │ req_hash ───┼───────────────┼─────────────┼───────────────┼▶ CACHE     │
   │ (SHA1)      │               │             │               │  lookup     │
   └─────────────┘               └─────────────┘               └─────────────┘
          │
          ▼
   ┌─────────────────────────────────────┐
   │     ZLLM_00_QA_TOOLS               │
   │  ┌──────────┬──────────┬────────┐  │
   │  │ tool #1  │ tool #2  │ tool#3 │  │
   │  └──────────┴──────────┴────────┘  │
   └─────────────────────────────────────┘
```

---

## Part 4: Implementation - Enhanced Trace Interface

### Extended Interface

```abap
INTERFACE zif_llm_00_trace PUBLIC.

  " ... existing methods ...

  " NEW: Session management for correlation
  METHODS begin_session
    RETURNING VALUE(rv_session_id) TYPE sysuuid_c32.

  METHODS end_session.

  " NEW: Q-A pair tracking
  METHODS begin_qa
    IMPORTING iv_session_id TYPE sysuuid_c32 OPTIONAL
              iv_parent_id  TYPE sysuuid_c32 OPTIONAL
    RETURNING VALUE(rv_qa_id) TYPE sysuuid_c32.

  METHODS set_request
    IMPORTING iv_qa_id   TYPE sysuuid_c32
              iv_json    TYPE string
              iv_model   TYPE string OPTIONAL.

  METHODS set_response
    IMPORTING iv_qa_id     TYPE sysuuid_c32
              iv_json      TYPE string
              iv_duration  TYPE i OPTIONAL.

  METHODS end_qa
    IMPORTING iv_qa_id TYPE sysuuid_c32.

  " NEW: Persistence
  METHODS persist
    IMPORTING iv_qa_id TYPE sysuuid_c32 OPTIONAL.  " Persist specific or all

  " NEW: Retrieval for evaluation
  METHODS get_qa_pairs
    IMPORTING iv_session_id TYPE sysuuid_c32 OPTIONAL
              iv_category   TYPE string OPTIONAL
              iv_from_date  TYPE datum OPTIONAL
              iv_to_date    TYPE datum OPTIONAL
    RETURNING VALUE(rt_)    TYPE tt_qa_pairs.

ENDINTERFACE.
```

### Usage in Executor

```abap
METHOD run.
  " Start tracking
  DATA(lv_session) = mo_trace->begin_session( ).

  DATA(lv_iteration) = 0.
  DATA(lv_parent_qa) = VALUE sysuuid_c32( ).

  WHILE lv_iteration < iv_max_iterations.
    lv_iteration = lv_iteration + 1.

    " Begin Q-A tracking
    DATA(lv_qa_id) = mo_trace->begin_qa(
      iv_session_id = lv_session
      iv_parent_id  = lv_parent_qa
    ).

    " Build and track request
    DATA(lv_request_json) = build_request( ).
    mo_trace->set_request(
      iv_qa_id = lv_qa_id
      iv_json  = lv_request_json
      iv_model = mv_model
    ).

    " Execute
    DATA(lo_response) = mo_llm->q( lv_request_json ).
    DATA(lv_response_json) = lo_response->v( ).

    " Track response
    mo_trace->set_response(
      iv_qa_id = lv_qa_id
      iv_json  = lv_response_json
    ).

    " Track tool calls
    LOOP AT lt_tool_calls INTO DATA(ls_call).
      mo_trace->tool_call( ... ).
      " ... execute ...
      mo_trace->tool_result( ... ).
    ENDLOOP.

    mo_trace->end_qa( lv_qa_id ).
    lv_parent_qa = lv_qa_id.  " Chain for next iteration

    IF no_more_tool_calls( ).
      EXIT.
    ENDIF.
  ENDWHILE.

  " Persist all Q-A pairs from this session
  mo_trace->persist( ).
  mo_trace->end_session( ).
ENDMETHOD.
```

---

## Part 5: Evaluation & Dataset Preparation

### Evaluation Workflow

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  1. COLLECTION                                                              │
│     - Q-A pairs stored in ZLLM_00_QA during normal operation               │
│     - Tool calls stored in ZLLM_00_QA_TOOLS                                │
│     - Automatic correlation via session_id and parent_qa_id                │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  2. CATEGORIZATION                                                          │
│     - Assign categories: 'code_generation', 'analysis', 'qa', etc.         │
│     - Tag by model, date range, session type                               │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  3. ANONYMIZATION                                                           │
│     - Replace user names, system IDs, sensitive data                       │
│     - Generalize specific values: "AVINOGRADOVA" → "<USER>"                │
│     - Hash or remove API keys, tokens                                       │
│     - Mark is_anonymized = true                                            │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  4. EVALUATION                                                              │
│     - Manual scoring: eval_score (0-100)                                   │
│     - Notes: eval_notes                                                     │
│     - Automated metrics: response time, token efficiency                   │
│     - Compare models: same prompt, different models                        │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  5. EXPORT                                                                  │
│     - JSONL format for fine-tuning                                         │
│     - CSV for analysis                                                      │
│     - Filter: only anonymized, score > threshold                           │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Anonymization Rules

```abap
CLASS zcl_llm_00_anonymizer DEFINITION.
  PUBLIC SECTION.
    TYPES: BEGIN OF ts_rule,
             pattern     TYPE string,  " Regex or fixed string
             replacement TYPE string,  " Replacement
             type        TYPE string,  " 'regex' | 'fixed' | 'hash'
           END OF ts_rule.

    CLASS-METHODS default_rules
      RETURNING VALUE(rt_) TYPE tt_rules.

    METHODS anonymize
      IMPORTING iv_json    TYPE string
      RETURNING VALUE(rv_) TYPE string.
ENDCLASS.

" Default rules:
" - User names → <USER>
" - System IDs → <SYSTEM>
" - Client numbers → <CLIENT>
" - API keys → <API_KEY>
" - Timestamps → <TIMESTAMP>
" - IP addresses → <IP>
" - Email addresses → <EMAIL>
```

### Dataset Export Format

```json
// JSONL format for fine-tuning
{"messages": [
  {"role": "user", "content": "Get user details for <USER>"},
  {"role": "assistant", "content": null, "tool_calls": [
    {"id": "call_1", "function": {"name": "BAPI_USER_GET_DETAIL", "arguments": "{\"username\":\"<USER>\"}"}}
  ]},
  {"role": "tool", "tool_call_id": "call_1", "content": "{\"address\":{...}}"},
  {"role": "assistant", "content": "The user <USER> has the following details: ..."}
]}
{"messages": [...]}
```

---

## Part 6: Implementation Plan

### Phase 1: Core Tables
```
- [ ] Create ZLLM_00_QA table
- [ ] Create ZLLM_00_QA_TOOLS table
- [ ] Create ZCL_LLM_00_QA_STORE class
```

### Phase 2: Enhanced Trace
```
- [ ] Extend ZIF_LLM_00_TRACE with session/QA methods
- [ ] Create ZCL_LLM_00_TRACE_PERSISTENT (implements interface, persists to DB)
- [ ] Update ZCL_LLM_00_EXECUTOR to use new trace methods
```

### Phase 3: Anonymization
```
- [ ] Create ZIF_LLM_00_ANONYMIZER interface
- [ ] Create ZCL_LLM_00_ANONYMIZER with default rules
- [ ] Create ZLLM_00_ANON_RULES config table
```

### Phase 4: Evaluation UI
```
- [ ] Create ZLLM_00_QA_EVAL report
  - List Q-A pairs with filters
  - View request/response side by side
  - Score and annotate
- [ ] Create ZLLM_00_QA_EXPORT report
  - Export to JSONL/CSV
  - Apply anonymization
  - Filter by score/category
```

---

## Summary

| Feature | Current State | Proposed |
|---------|---------------|----------|
| Request-Response Correlation | None (lost in parallel) | `qa_id` + `session_id` |
| Request Storage | Hash only (one-way) | Full JSON in ZLLM_00_QA |
| Persistent Traces | In-memory only | ZLLM_00_QA + ZLLM_00_QA_TOOLS |
| Multi-turn Tracking | Not supported | `parent_qa_id` chain |
| Tool Call History | In-memory trace | ZLLM_00_QA_TOOLS |
| Evaluation | Not supported | `eval_score` + `eval_notes` |
| Anonymization | Not supported | ZCL_LLM_00_ANONYMIZER |
| Dataset Export | Not supported | JSONL/CSV export |

**Key Insight:** The cache hash (`req_hash`) still works for fast lookup, but we now also store the original request for traceability and evaluation.
