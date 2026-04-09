# Session Context: Project Memory Refresh

Date: 2026-04-09
Scope: Consolidated project memory from the 2026-04-05 analysis/review sessions.

---

## Current Architectural Reality

`zllm-v2` already has a real agent-runtime foundation, not just an LLM wrapper.

What is already solid:

- `zcl_llm_00_executor` — real model/tool execution loop
- `zcl_llm_00_tool_registry` — deterministic tool registry with Claude/OpenAI export
- `zif_llm_00_session` / `zcl_llm_00_session` — typed investigation/session model with `hyper_runs`, plans, findings, conclusions
- `zcl_llm_00_session_store` — persistence
- `zcl_llm_00_research_agent` — broad ABAP investigation surface
- `zcl_llm_00_agent_buffer` — large-result buffering
- `zcl_llm_00_predictoken` — token estimation
- `zcl_llm_00_a2a_*` and `zcl_llm_05_*` — A2A and web-terminal integration

This means the project does **not** need more business tools first. It needs better orchestration and runtime discipline.

---

## Highest-Value Runtime Gaps

The main missing pieces are still:

1. Canonical provider-neutral message/content-block model
2. Message persistence in session
3. Compaction engine
4. Hypervisor activation
5. Hook/policy plane
6. Tool subset filtering / deferred tool discovery

The biggest blocker is unchanged:

- session tracks tool traces, but not the actual conversation message sequence
- executor builds message history locally and discards it
- without persisted messages, proper compaction is impossible

---

## Confirmed Priorities

Priority order from the analysis sessions:

1. Compaction
2. Hypervisor at Phase 1.5
3. Hooks as SAP-style interface/BAdI pattern
4. Tool filtering/search
5. Sub-agents later

Important framing:

- `orchestration patterns > more business tools`
- `generic abstraction later, concrete value first`
- `behavior preservation over cleanup`

---

## Foundation Layer Decisions

Three-layer diagnosis remains the right mental model:

1. Agent runtime core — improve
2. Utility substrate — mostly keep
3. Legacy template/flow layer — freeze as legacy

Concrete implications:

- `zcl_llm_00_llm_lazy` should be improved surgically, not rewritten wholesale
- `zcl_llm_00_tool_custom` / tool interface should gain permission/result contracts
- `pat` / `formula` / `step_lazy` / `flow_lazy` should not drive the new runtime design
- `zcl_llm` facade is overloaded, but that is not on the critical path

---

## Key Reports and Context Files

Core reports:

- `reports/2026-04-05-agent-framework-analysis.md`
- `reports/2026-04-05-foundation-infrastructure-review.md`
- `reports/2026-04-05-gap-matrix.md`
- `reports/2026-04-05-implementation-roadmap.md`

Existing context files:

- `contexts/2026-04-05-agent-runtime-upgrade.md`
- `contexts/2026-04-05-infrastructure-review-addendum.md`

These already contain the detailed file/class references. Use them as the detailed map; this file is the compressed memory layer.

---

## Constraints and Preferences Preserved

Project-level working preferences from the sessions:

- measure first, code second
- gap matrix and roadmap are preferred before broad implementation
- avoid speculative generalization
- preserve behavior over cleanup
- prefer narrow helper extraction over architecture theater
- use SAP-native extension patterns where possible

---

## What Not To Forget

- Phase 1 really starts at **Phase 1.0**: canonical content-block model
- compaction should reuse existing facts/plans/findings instead of trying to infer everything from raw text
- hypervisor is not a Phase 3 fantasy; the session model already prepared for it
- utility substrate is mostly good enough; do not derail into broad refactors
- legacy flow/template subsystem is useful, but should remain outside the active agent-runtime critical path
