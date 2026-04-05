# Gap Matrix: zllm-v2 vs Modern Agent Runtime Patterns

Date: 2026-04-05
Reference: Claw Code Rust runtime (`claw-code/rust/crates/runtime/`)
Baseline: zllm-v2 current main branch

## Reading Guide

- **Status**: DONE = production-ready, PARTIAL = skeleton or design exists, MISSING = not started
- **Effort**: S = <1 day, M = 1-3 days, L = 3-5 days
- **Risk**: LOW = isolated change, MED = touches executor/session boundary, HIGH = cross-cutting

---

## 1. Core Execution

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| Agent loop (tool call cycle) | DONE | `zcl_llm_00_executor` | -- | -- | -- | Solid. Claude + OpenAI + Ollama. |
| Provider-specific payload adapters | DONE | `zcl_llm_00_payload_adapter_cl`, `_4o`, `_o3` | -- | -- | -- | Factory routing via `zcl_llm_00_payload_adapter::new()` |
| Model capability detection | DONE | `zcl_llm_00_capabilities` | -- | -- | -- | Auto-detects family from model name |
| Bounded iteration | DONE | `zcl_llm_00_executor::run()` | -- | -- | -- | `iv_max_iterations` param |
| Tool result truncation + buffering | DONE | `zcl_llm_00_agent_buffer` | -- | -- | -- | 8KB chunks, `read_buffer`/`search_buffer` tools |
| Token counting / prediction | DONE | `zcl_llm_00_predictoken` + family | -- | -- | -- | Claude, GPT-4, Mistral, Qwen |
| Error-aware tool results (is_error flag) | DONE | `zcl_llm_00_executor` lines 288-291 | -- | -- | -- | `is_error:true` in Claude tool_result blocks |

## 2. Session & State

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| Typed session model | DONE | `zif_llm_00_session` | -- | -- | -- | Rich: hyper_runs, plan, findings, conclusions, key_facts |
| Session persistence | DONE | `zcl_llm_00_session_store`, `_v2` | -- | -- | -- | File/table storage |
| Human-readable session IDs | DONE | `zcl_llm_00_session` | -- | -- | -- | `YYYY-MM-DD-HH-MM-SS-<topic>` |
| Hyper-run tracking | DONE | `zif_llm_00_session::start_hyper_run` | -- | -- | -- | Nested executor_run inside hyper_run |
| Plan items with status tracking | DONE | `zif_llm_00_session::ts_plan_item` | -- | -- | -- | pending/in_progress/completed/blocked |
| Investigation continuation | DONE | `zcl_llm_00_research_agent::continue` | -- | -- | -- | Restores plan + findings from prior run |
| **Conversation message persistence** | **MISSING** | -- | `zif_llm_00_session::tt_messages` | M | MED | Session tracks tool_calls but NOT the actual message sequence. Claw Code persists full `Vec<ConversationMessage>` with typed ContentBlocks. Needed for compaction. |
| **Session forking** | **MISSING** | -- | `zif_llm_00_session::fork()` | S | LOW | Claw Code supports session branching with parent provenance. Low priority. |

## 3. Context Compression (Compaction)

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| **Token-budget trigger** | **MISSING** | `zcl_llm_00_predictoken` (exists, not wired) | `zcl_llm_00_compactor` | S | LOW | Token counter exists. Need threshold check in executor loop. |
| **Message segmentation** | **MISSING** | -- | `zcl_llm_00_compactor::segment()` | M | MED | Split messages into [old \| to_summarize \| recent_tail]. Preserve last 4-6 turns verbatim. |
| **Summary generation** | **MISSING** | -- | `zcl_llm_00_compactor::summarize()` | M | MED | Sub-LLM call or rule-based: objects touched, tools used, pending work, key facts. |
| **Continuation injection** | **MISSING** | -- | `zcl_llm_00_compactor::inject_continuation()` | S | LOW | System message: "Resume directly. Do not recap." Claw Code uses `COMPACT_DIRECT_RESUME_INSTRUCTION`. |
| **Merge with prior compaction** | **MISSING** | -- | `zcl_llm_00_compactor::merge_summaries()` | S | LOW | If already compacted, merge old summary with new one instead of discarding. |
| **Auto-compaction in executor** | **MISSING** | `zcl_llm_00_executor::run_claude()` (integration point) | executor loop check | S | MED | After each LLM response, check `predictoken.estimate() >= threshold` then compact. |

## 4. Hypervisor / Quality Evaluator

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| Session shape for hypervisor | DONE | `zif_llm_00_session::ts_hyper_run` | -- | -- | -- | verdict, feedback, executor_run nested |
| Start/end hyper_run lifecycle | DONE | `zif_llm_00_session::start_hyper_run`, `end_hyper_run` | -- | -- | -- | |
| Verdict stamping | PARTIAL | `zcl_llm_00_research_agent::investigate()` line 302 | `zif_llm_00_hypervisor` | M | MED | Currently hardcoded: success=COMPLETE, max_iter=PAUSED, else=ERROR. No LLM-based evaluation. |
| **LLM-based quality evaluation** | **MISSING** | -- | `zcl_llm_00_hypervisor` | M | MED | Separate LLM call: "Given question X and answer Y, is this COMPLETE or INCOMPLETE?" Return verdict + feedback. |
| **Multi-pass appeal loop** | **MISSING** | -- | `zcl_llm_00_research_agent` (integration) | M | MED | If INCOMPLETE: feed feedback into executor, run again (max 2 passes). Session `ts_appeal` already has the type. |
| **Evaluation criteria extraction** | **MISSING** | -- | `zcl_llm_00_hypervisor::evaluate()` | S | LOW | Extract what's missing, what was well-covered, quality score. |

## 5. Policy Hooks

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| **Pre-tool-use hook** | **MISSING** | -- | `zif_llm_00_hook` | M | MED | BAdI-style interface: `check(tool_name, input) -> allow/warn/deny + message`. Called in executor before `invoke_call`. |
| **Post-tool-use hook** | **MISSING** | -- | `zif_llm_00_hook` | M | LOW | BAdI-style: `after(tool_name, input, output, is_error) -> message`. Audit, enrichment, annotation. |
| **Hook feedback to agent** | **MISSING** | -- | executor integration | S | MED | Append hook messages to tool result so the LLM sees policy feedback. Claw Code's hooks can return `messages[]` and `updated_input`. |
| **Permission levels per tool** | **MISSING** | -- | `zif_llm_00_tool::get_required_permission()` | S | LOW | Add `READONLY` / `WRITE` / `EXECUTE` to tool interface. Enforce in registry before dispatch. |
| **Config-driven tool allowlist** | **MISSING** | -- | `zcl_llm_00_tool_registry::set_allowed()` | S | LOW | Filter tools by name list. Supports sub-agent role enforcement. |

## 6. Sub-Agent Delegation

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| **Role-typed sub-agents** | **MISSING** | -- | `zcl_llm_00_sub_agent` | L | MED | Spawn executor with filtered tool registry. Roles: EXPLORER (read-only), PLANNER (docs), VERIFIER (execute). |
| **Tool subset enforcement** | **MISSING** | -- | `zcl_llm_00_tool_registry::filter()` | S | LOW | Return new registry with only allowed tools. One method. |
| **Sub-agent result aggregation** | **MISSING** | -- | `zcl_llm_00_research_agent` integration | M | MED | Collect sub-agent results into parent session context. |

## 7. Prompt Construction

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| System prompt building | PARTIAL | `zcl_llm_00_research_agent::build_system_prompt()` | `zcl_llm_00_prompt_builder` | M | LOW | Currently one monolithic string. Works, but not layered. |
| **Ordered section composition** | **MISSING** | -- | `zcl_llm_00_prompt_builder::add_section()` | M | LOW | Claw Code: intro > system > tasks > actions > boundary > env > context > instructions > config. |
| **Character budget enforcement** | **MISSING** | -- | `zcl_llm_00_prompt_builder::build()` | S | LOW | Claw Code: 4K per instruction file, 12K total. Truncate least-specific first. |
| **Dynamic boundary marker** | **MISSING** | -- | constant in prompt_builder | S | LOW | Separates static (cacheable) from dynamic (per-session) prompt. Enables prefix caching. |
| **Instruction discovery** | **MISSING** | -- | `zcl_llm_00_prompt_builder::discover_instructions()` | M | LOW | ABAP analogue: package-level customizing, not filesystem walk. Lower priority. |

## 8. Tool Layer

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| Tool interface (name, schema, invoke) | DONE | `zif_llm_00_tool` | -- | -- | -- | |
| Tool registry (register, invoke, JSON export) | DONE | `zcl_llm_00_tool_registry` | -- | -- | -- | Fluent API, Claude + OpenAI formats |
| FM/method wrapping | DONE | `zcl_llm_00_tool_fm`, `_method` | -- | -- | -- | Reflection-based |
| Custom tool base class | DONE | `zcl_llm_00_tool_custom` | -- | -- | -- | |
| Agent research tools (29) | DONE | `zcl_llm_00_agent_t_*` | -- | -- | -- | Comprehensive ABAP investigation surface |
| **Deferred tool search** | **MISSING** | -- | `zcl_llm_00_tool_registry::search()` | S | LOW | Query tools by keyword, return subset. Claw Code scores by name/description match. Avoids overwhelming LLM with full tool list. |
| **Structured JSON output contract** | **PARTIAL** | varies per tool | -- | S | LOW | Most tools return free text. Could standardize `{success, data, error}` envelope. Low priority. |

## 9. Provider Abstraction

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| Multi-provider support | DONE | `zcl_llm_00_llm_lazy` + payload adapters | -- | -- | -- | Claude, GPT, O3, Ollama |
| Provider-neutral types | DONE | `zif_llm_00_types` | -- | -- | -- | `tt_message_in`, model configs |
| Throttling/rate limiting | DONE | `zcl_llm_00_llm_lazy` | -- | -- | -- | Per-instance configurable |
| **Provider-neutral content block model** | **PARTIAL** | `zcl_llm_00_claude_in/out` (Claude only) | `zif_llm_00_content_block` | M | MED | Currently provider-specific. Internal protocol would unify. Needed for compaction operating on messages regardless of provider. |

## 10. External Integration

| Capability | Status | Current Class | Target Class/Interface | Effort | Risk | Notes |
|---|---|---|---|---|---|---|
| A2A protocol | DONE | `zcl_llm_00_a2a_*` | -- | -- | -- | Agent card, task manager, handler |
| Web terminal (xterm.js + WebSocket) | DONE | `zcl_llm_05_*` | -- | -- | -- | Real-time streaming |
| Document store | DONE | `zif_llm_00_doc_store` | -- | -- | -- | SESSION/USER/GLOBAL scope |
| **MCP bridge** | **MISSING** | -- | -- | L | HIGH | Low priority for SAP. Claw Code has full MCP integration. |

---

## Summary Counts

| Status | Count |
|---|---|
| DONE | 27 |
| PARTIAL | 4 |
| MISSING | 21 |

**Critical missing (blocks other work):**
1. Conversation message persistence in session (blocks compaction)
2. Compaction engine (blocks long investigations)
3. Hypervisor LLM evaluation (blocks quality control loop)
4. Tool registry filtering (blocks sub-agent roles)

**Quick wins (S effort, LOW risk):**
1. Token-budget trigger for compaction
2. Continuation injection message
3. Tool registry `filter()` method
4. Permission levels on tool interface
5. Deferred tool search
