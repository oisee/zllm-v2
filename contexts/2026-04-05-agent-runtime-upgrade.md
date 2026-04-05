# Session Context: Agent Runtime Upgrade Analysis

Date: 2026-04-05
Session goal: Investigate zllm-v2 through the lens of agentic frameworks, produce gap matrix and implementation roadmap.

---

## What Was Done

1. Deep analysis of zllm-v2 codebase (ABAP LLM framework with tool calling, research agent, session tracking)
2. Deep analysis of Claw Code Rust runtime (`~/dev/claw-code/rust/crates/runtime/`) — conversation loop, compaction, hooks, permissions, prompt builder, sub-agents, tool registry
3. Read and synthesized three external reports from `~/dev/claw-code/reports/`
4. Reviewed existing analysis report `reports/2026-04-05-agent-framework-analysis.md`
5. Produced gap matrix: `reports/2026-04-05-gap-matrix.md`
6. Produced implementation roadmap: `reports/2026-04-05-implementation-roadmap.md`

## Key Decisions Made

- **Compaction first** — biggest runtime gap, immediate quality improvement for long investigations
- **Hypervisor at Phase 1.5** (not Phase 3) — session types already exist (`ts_hyper_run`, `ts_appeal`), just needs LLM-based evaluate + wiring
- **Hooks as BAdI/interface** (not shell analogues) — natural SAP pattern, `zif_llm_00_hook` with allow/warn/deny
- **Deferred tool discovery** is a small evolutionary step — `zcl_llm_00_tool_registry::search()` + `filter()`, not a separate epic
- **Sub-agents enforced by tool subsets in registry**, not by prompt text alone
- **"Orchestration patterns, not more business tools"** — 29 agent tools already cover the research surface

## Critical Insight: Message Persistence Gap

The current session (`zif_llm_00_session`) tracks `tt_tool_trace` but does NOT store the actual conversation messages. The executor builds `lt_messages` as a local variable and discards it after the run. **This is the #1 blocker for compaction** — you can't compress what you don't persist.

Phase 1.1 must add `ts_message` / `ts_content_block` types to `zif_llm_00_session` and wire `push_message()` calls into `zcl_llm_00_executor::run_claude()` (line 240, 308) and `run_openai()` (line 394, 453).

## What Exists and Should NOT Be Rebuilt

| Capability | Class | Status |
|---|---|---|
| Agent execution loop | `zcl_llm_00_executor` | Solid, Claude + OpenAI + Ollama |
| Tool registry with fluent API | `zcl_llm_00_tool_registry` | Works, needs `filter()` and `search()` |
| Tool result buffering (8KB chunks) | `zcl_llm_00_agent_buffer` | Production-ready |
| Token estimation | `zcl_llm_00_predictoken` + family | Works, not yet wired as compaction trigger |
| Session with hyper_runs | `zif_llm_00_session` / `zcl_llm_00_session` | Rich model, missing messages |
| Session persistence | `zcl_llm_00_session_store`, `_v2` | File/table storage |
| Plan items with status | `zif_llm_00_session::ts_plan_item` | pending/in_progress/completed/blocked |
| Continuation from prior session | `zcl_llm_00_research_agent::continue()` | Restores plan + findings |
| Provider payload adapters | `zcl_llm_00_payload_adapter_cl`, `_4o`, `_o3` | Factory routing |
| Model capability detection | `zcl_llm_00_capabilities` | Auto-detects from model name |
| Research agent (29 tools) | `zcl_llm_00_research_agent` | Full ABAP investigation surface |

## SAP System Access

- MCP connection live: `a4h.desude.su:50000` client `001`, user `AVINOGRADOVA`
- Features available: abapgit, source read/write, unit tests, ATC, object search
- Features NOT available: HANA, RAP, transport, AMDP, UI5

---

## Seed for Next Session

### Immediate Task: Phase 1 — Compaction Engine

Start coding. The plan is fully specified in `reports/2026-04-05-implementation-roadmap.md`.

### Step 1.1: Message persistence in session

**Files to modify:**
- `src/00/zif_llm_00_session.intf.abap` — add `ts_content_block`, `ts_message`, `tt_messages` types + methods `push_message`, `get_messages`, `replace_messages`. Add `messages` to `ts_session`.
- `src/00/zcl_llm_00_session.clas.abap` — implement the new methods. Store `mt_messages` as instance data.
- `src/00/zcl_llm_00_executor.clas.abap` — after building each message entry in `run_claude()` (lines 240, 308) and `run_openai()` (lines 394, 453), also call `mo_session->push_message()`.
- `src/00/zcl_llm_00_session_store.clas.abap` / `_v2` — ensure messages serialize/deserialize in `to_json` / `from_json`.

### Step 1.2: Compaction engine

**New file:** `src/00/zcl_llm_00_compactor.clas.abap`

**Design spec:** See `reports/2026-04-05-implementation-roadmap.md` Phase 1.2. Rule-based summarization first (extract tool names, objects, findings, pending plan items). LLM-based summary as optional enhancement.

**Integration point:** `zcl_llm_00_executor` — add optional `mo_compactor` field, check `should_compact()` after each LLM response in the while loop.

**Leverage:**
- `zcl_llm_00_predictoken` for token estimation (trigger threshold)
- `zcl_llm_00_agent_buffer` as pattern reference for chunking logic
- `zif_llm_00_session::key_facts` / `findings` / `plan` — already captured, feed into summary

### Step 1.5: Hypervisor activation

**New file:** `src/00/zcl_llm_00_hypervisor.clas.abap`

**Integration:** `zcl_llm_00_research_agent::investigate()` — after executor completes, call hypervisor, use verdict to decide continue/complete/escalate. Max 2 hyper passes.

### Reference Documents

| Document | Path | What It Contains |
|---|---|---|
| Gap matrix | `reports/2026-04-05-gap-matrix.md` | 27 DONE / 4 PARTIAL / 21 MISSING with classes and effort |
| Implementation roadmap | `reports/2026-04-05-implementation-roadmap.md` | Phase 1/1.5/2/3 with class signatures, integration points, dependency graph |
| Prior analysis report | `reports/2026-04-05-agent-framework-analysis.md` | High-level assessment of zllm-v2 strengths/weaknesses |
| Claw Code compaction | `~/dev/claw-code/rust/crates/runtime/src/compact.rs` | Reference implementation: segment, summarize, merge, continuation injection |
| Claw Code hooks | `~/dev/claw-code/rust/crates/runtime/src/hooks.rs` | Reference: HookEvent, HookRunResult, allow/deny/warn, env vars, JSON payload |
| Claw Code permissions | `~/dev/claw-code/rust/crates/runtime/src/permissions.rs` | Reference: PermissionMode, PermissionPolicy, rule matching |
| Claw Code prompt builder | `~/dev/claw-code/rust/crates/runtime/src/prompt.rs` | Reference: SystemPromptBuilder, ordered sections, 4K/12K budgets, instruction discovery |
| Claw Code session model | `~/dev/claw-code/rust/crates/runtime/src/session.rs` | Reference: MessageRole, ContentBlock, Session, SessionCompaction, fork |
| Claw Code conversation loop | `~/dev/claw-code/rust/crates/runtime/src/conversation.rs` | Reference: ConversationRuntime, run_turn, auto-compaction trigger |
| Claw Code tool registry | `~/dev/claw-code/rust/crates/tools/src/lib.rs` | Reference: ToolSpec, GlobalToolRegistry, search(), permission enforcement |
| External report (comprehensive) | `~/dev/claw-code/reports/abap_agentic_harness_reuse_report.md` | Full technical deep dive, 5 key innovations, phased blueprint |
| External report (harness) | `~/dev/claw-code/reports/2026-04-01-gemini-abap-harness-deep-dive.md` | Session/Block/Hook/Compact pipeline |
| External report (tools+prompts) | `~/dev/claw-code/reports/2026-04-01-gemini-abap-agentic-harness-reuse-report.md` | Deterministic tools, sub-agents, instruction discovery |
| Architecture design doc | `docs/2026-01-04-agent-architecture-v2.md` | Original v2 vision (compaction, hypervisor — designed but not implemented) |
| Tool security design | `docs/2026-01-05-tool-security-design.md` | Greenlist/discovery constraints design |

### User Preferences

- Prefers gap matrix + roadmap before coding (measure twice, cut once)
- Agrees hooks should be BAdI-style, not shell analogues
- Wants hypervisor at Phase 1.5, not deferred to Phase 3
- Views deferred tool discovery as evolutionary, not epic-sized
- Bilingual (Russian/English), technical communication in mixed language is fine
- Has SAP MCP access and intends to code directly on the system
