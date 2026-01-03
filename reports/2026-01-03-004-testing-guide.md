# Testing Guide - 2026-01-03 Session

**Date:** 2026-01-03
**Status:** Ready for Testing

---

## Quick Smoke Test Order

1. **Cache Q** - simplest, just `put()` + check SE16 for Q field
2. **Trace persistence** - `in()`/`out()` + `persist_to_bin()` + `load_from_bin()`
3. **Q-A store** - `store()` + `get_session()`
4. **Agent demo** - full E2E with real LLM call

---

## 1. Research Agent (`ZLLM_00_AGENT_DEMO`)

```
SE38 → ZLLM_00_AGENT_DEMO

Test scenarios:
- p_quest = "What objects are in package $ZLLM_00?"
- p_quest = "How does ZCL_LLM_00_EXECUTOR work?"
- p_quest = "What classes call ZCL_LLM_00_TOOL_CUSTOM?"
```

**Verify:**
- Agent uses tools (search, source, callers)
- Records findings in context
- Generates coherent response
- Trace shows tool_call / tool_result entries

---

## 2. Trace Persistence

```abap
" Test in any report or SE80
DATA(lo_trace) = zcl_llm_00_trace=>new( ).
lo_trace->set_session_id( 'test-001' ).
lo_trace->zif_llm_00_trace~in( 'test input' ).
lo_trace->zif_llm_00_trace~out( 'test output' ).

" Save to BIN
lo_trace->zif_llm_00_trace~persist_to_bin( iv_bin = 'ZLLM' iv_name = 'trace-test-001' ).

" Verify in SE16
" Table: ZLLM_00_BIN, bin='ZLLM', name='trace-test-001'

" Load back
DATA(lo_trace2) = zcl_llm_00_trace=>new( ).
lo_trace2->zif_llm_00_trace~load_from_bin( iv_bin = 'ZLLM' iv_name = 'trace-test-001' ).
DATA(lv_session) = lo_trace2->zif_llm_00_trace~get_session_id( ).
" Should be 'test-001'

" Test export formats
DATA(lv_json) = lo_trace->zif_llm_00_trace~get_as_json( ).
DATA(lv_md) = lo_trace->zif_llm_00_trace~get_as_markdown( ).
```

**Verify:**
- BIN entry created with compressed data
- Load restores session_id and entries
- JSON is valid parseable JSON
- Markdown is human-readable

---

## 3. Cache Q Field

```abap
" Test put with Q storage
DATA(lo_cache) = zcl_llm_00_cache=>new( iv_seed = 'TEST' ).
lo_cache->put( k = '{"model":"test","prompt":"hello"}' v = '{"response":"world"}' ).

" Verify in SE16
" Table: ZLLM_00_CACHE, check Q field is populated (not empty)

" Test get_qa_pair
DATA(ls_pair) = lo_cache->get_qa_pair( '{"model":"test","prompt":"hello"}' ).
" ls_pair-k should contain original request
" ls_pair-v should contain response

" Test exists
IF lo_cache->exists( '{"model":"test","prompt":"hello"}' ).
  WRITE: / 'Cache hit - exists works'.
ENDIF.

" Test get_request by hash
DATA(lv_hash) = zcl_llm_00_hash=>hash( '{"model":"test","prompt":"hello"}' ).
DATA(lv_original) = lo_cache->get_request( lv_hash ).
" Should return original request string
```

**Verify:**
- Q field in ZLLM_00_CACHE is populated (check SE16)
- `get_qa_pair()` returns both k and v
- `exists()` returns true for cached entries
- `get_request()` recovers original request from hash

---

## 4. Q-A Store

```abap
DATA(lo_qa) = zcl_llm_00_qa_store=>new( ).

" Store a Q-A pair
DATA(lv_id) = lo_qa->store(
  iv_session_id = 'qa-test-001'
  iv_request    = '{"prompt":"test"}'
  iv_response   = '{"answer":"result"}'
  iv_model      = 'test-model'
  iv_duration   = 1500
).

" Store another in same session
lo_qa->store(
  iv_session_id = 'qa-test-001'
  iv_request    = '{"prompt":"test2"}'
  iv_response   = '{"answer":"result2"}'
  iv_model      = 'test-model'
).

" Get session
DATA(lt_pairs) = lo_qa->get_session( 'qa-test-001' ).
" Should have 2 entries

" Get by request hash
DATA(ls_qa) = lo_qa->get_by_request( '{"prompt":"test"}' ).
" Should return first entry

" Export for evaluation
DATA(lv_json) = lo_qa->export_session_json( 'qa-test-001' ).
" Should be valid JSON array with 2 objects
```

**Verify:**
- Session groups multiple Q-A pairs
- Sequence numbers increment
- `get_by_request()` finds by hash
- Export produces valid JSON for evaluation datasets

---

## 5. Full E2E Agent Test

```abap
" Run ZLLM_00_AGENT_DEMO with:
" - p_env = '.env' (or your env file)
" - p_quest = 'Analyze ZCL_LLM_00_EXECUTOR - what does it do?'
" - s_pack = '$ZLLM*'
" - p_maxitr = 15

" After execution, check:
" 1. Output shows findings and answer
" 2. Trace shows tool calls (search, source, callers)
" 3. BIN table has trace entry (if persist enabled)
```

---

## Expected Test Results

| Test | Expected Outcome |
|------|------------------|
| Cache Q put | Q field populated in ZLLM_00_CACHE |
| Cache get_qa_pair | Returns both original request and response |
| Trace persist_to_bin | Entry in ZLLM_00_BIN with compressed data |
| Trace load_from_bin | Restores entries and session_id |
| Q-A store | Session groups pairs, export produces JSON |
| Agent demo | Uses tools, records findings, generates answer |

---

## Troubleshooting

| Issue | Likely Cause | Fix |
|-------|--------------|-----|
| Q field empty | Table not activated | SE11 → Activate ZLLM_00_CACHE |
| BIN save fails | Missing codec | Check zcl_llm_00_codec exists |
| Agent no tools | Registry empty | Check tool registration in research_agent |
| Trace empty after load | Wrong bin/name | Verify bin='ZLLM' and exact name match |

---

## Next Steps After Testing

- [ ] Integrate Q-A store into executor for automatic capture
- [ ] Add Phase 2 agent tools (grep_code, get_table_struct)
- [ ] Create evaluation framework using Q-A exports
- [ ] Add anonymization for evaluation datasets
