# Trace & Q-A Persistence - Implementation Report

**Date:** 2026-01-03
**Package:** $ZLLM_00
**Status:** Complete

---

## Summary

Added persistence capabilities for traces and Q-A pairs to enable:
- Trace replay and debugging
- Q-A dataset building for evaluation
- Session correlation across calls

---

## Objects Modified/Created

### Modified

| Object | Changes |
|--------|---------|
| `ZIF_LLM_00_TRACE` | Added persistence methods: `persist_to_bin`, `persist_to_file`, `load_from_bin`, `load_from_file`, `get_as_json`, `get_as_markdown`, `set/get_session_id` |
| `ZCL_LLM_00_TRACE` | Implemented all persistence methods, added session_id tracking |

### Created

| Object | Type | Description |
|--------|------|-------------|
| `ZIF_LLM_00_QA_STORE` | Interface | Q-A pair storage with session/thread support |
| `ZCL_LLM_00_QA_STORE` | Class | BIN-based Q-A storage implementation |

---

## Trace Persistence

### Storage Options

```abap
DATA(lo_trace) = zcl_llm_00_trace=>new( iv_session = 'my-session-001' ).

" ... run agent / LLM calls ...

" Option 1: Save to BIN (ZLLM_00_BIN table)
lo_trace->persist_to_bin( iv_name = 'trace-2026-01-03-001' ).

" Option 2: Save to server filesystem
lo_trace->persist_to_file( iv_path = '/tmp/trace-001.json' ).

" Option 3: Get as string for client-side save
DATA(lv_json) = lo_trace->get_as_json( ).
DATA(lv_markdown) = lo_trace->get_as_markdown( ).
```

### Loading Traces

```abap
DATA(lo_trace) = zcl_llm_00_trace=>new( ).

" Load from BIN
lo_trace->load_from_bin( iv_name = 'trace-2026-01-03-001' ).

" Load from file
lo_trace->load_from_file( iv_path = '/tmp/trace-001.json' ).

" Access restored entries
DATA(lt_entries) = lo_trace->get_entries( ).
DATA(lv_session) = lo_trace->get_session_id( ).
```

---

## Q-A Storage

### Interface: `ZIF_LLM_00_QA_STORE`

```abap
TYPES: BEGIN OF ts_qa_pair,
         id          TYPE sysuuid_c32,    " Unique ID
         session_id  TYPE string,          " Groups related calls
         parent_id   TYPE sysuuid_c32,     " For tool results -> parent
         seq         TYPE i,               " Sequence in session
         direction   TYPE string,          " REQUEST/RESPONSE/TOOL_CALL/TOOL_RESULT
         request     TYPE string,          " Full request JSON
         response    TYPE string,          " Full response JSON
         hash        TYPE hash160,         " Hash of request for lookup
         model       TYPE string,
         timestamp   TYPE timestampl,
         duration    TYPE i,               " Milliseconds
         tokens_in   TYPE i,
         tokens_out  TYPE i,
         metadata    TYPE string,          " Extra JSON
       END OF ts_qa_pair.
```

### Usage

```abap
" Create store
DATA(lo_qa) = zcl_llm_00_qa_store=>new( ).

" Store a Q-A pair
DATA(lv_id) = lo_qa->store(
  iv_session_id = 'investigation-001'
  iv_request    = lv_request_json
  iv_response   = lv_response_json
  iv_model      = 'claude-3-5-sonnet'
  iv_duration   = 1500
).

" Retrieve by hash (for caching)
DATA(ls_qa) = lo_qa->get_by_request( lv_request_json ).
IF ls_qa IS NOT INITIAL.
  " Cache hit - use cached response
  lv_response = ls_qa-response.
ENDIF.

" Get full session for replay
DATA(lt_pairs) = lo_qa->get_session( 'investigation-001' ).

" Export for evaluation dataset
DATA(lv_export) = lo_qa->export_session_json( 'investigation-001' ).
```

---

## Storage Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                      PERSISTENCE LAYER                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────────┐      ┌──────────────┐      ┌──────────────┐  │
│  │   TRACE      │      │   Q-A STORE  │      │   CACHE      │  │
│  │ (in-memory)  │      │ (in-memory)  │      │ (hash→resp)  │  │
│  └──────┬───────┘      └──────┬───────┘      └──────┬───────┘  │
│         │                      │                     │          │
│         ▼                      ▼                     ▼          │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                    ZLLM_00_BIN Table                     │   │
│  │  bin='ZLLM'     │  bin='ZLLM_QA'   │  (not used)        │   │
│  │  name=trace-id  │  name=session-id │                     │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                 Server Filesystem (AL11)                 │   │
│  │  /tmp/traces/*.json                                      │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                  │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              Client (get_as_json/markdown)               │   │
│  │  → Can be saved locally via MCP/Claude Code              │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## Key Capabilities Now Available

| Capability | How |
|------------|-----|
| **Trace Replay** | `load_from_bin()` / `load_from_file()` |
| **Request Caching** | `qa_store->get_by_request()` returns cached response |
| **Session Correlation** | `session_id` groups all calls in one investigation |
| **Parent-Child Linking** | `parent_id` links tool results to parent LLM call |
| **Export for Evaluation** | `export_session_json()` creates dataset |
| **Markdown Reports** | `get_as_markdown()` for human-readable traces |

---

## Next Steps

- [ ] Integrate Q-A store into executor for automatic capture
- [ ] Add anonymization/generalization for evaluation datasets
- [ ] Create dedicated DDIC table for better performance (vs BIN)
- [ ] Add search/filter capabilities for Q-A pairs
