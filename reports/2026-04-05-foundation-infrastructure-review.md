# Foundation Infrastructure Review: ZLLM Core, Base Classes, Templates

Date: 2026-04-05
Repo: `zllm-v2`
Scope:
- core ZLLM facade and provider/runtime infrastructure
- tool base abstractions
- legacy template/pattern/formula/flow layer

## Executive Summary

The `zllm-v2` foundation is not in bad shape. The main issue is not that the base infrastructure is broken. The main issue is that different generations of architecture coexist in the same package:

1. A newer agent-runtime stack:
   - `research_agent`
   - `executor`
   - `tool_registry`
   - `session`
   - `A2A`
   - `web terminal`

2. An older prompt-template and lazy-flow stack:
   - `pat`
   - `formula`
   - `step_lazy`
   - `flow_lazy`

3. A broad utility substrate:
   - `json`
   - `file`
   - `cache`
   - `codec`
   - `predictoken`
   - `markdown`
   - various wrappers and helpers

The correct strategy is not a broad refactor of everything called "ZLLM". The correct strategy is:

- strengthen the current agent-runtime core
- standardize a few missing contracts
- keep the old template/flow subsystem stable but mostly out of the new architecture

## High-Level Assessment

| Area | Assessment | Action |
|---|---|---|
| Agent runtime core | Strong base, active path | Improve |
| Provider abstraction | Good, but mixed concerns | Improve |
| Tool abstraction | Good, but missing policy/result contracts | Improve |
| Utility substrate | Mostly fine | Keep |
| ZLLM facade | Useful, but overloaded | Refactor later |
| Template/flow/formula subsystem | Functional, but legacy relative to new agent runtime | Freeze as legacy |

## 1. Core ZLLM Facade

### Current

Primary class:

- `src/00/zcl_llm.clas.abap`

This class currently combines:

- general utility functions
- token prediction helpers
- hashing / string conversion helpers
- default folder detection
- LLM factory behavior
- flow/step/pattern factory behavior

### Assessment

This is an overloaded facade. It is still useful as a compatibility entry point, but it is no longer a clean architectural center for the system.

### Recommendation

Do not remove or aggressively rewrite it now.

Instead:

- keep `zcl_llm` as a backward-compatible facade
- avoid adding new architecture into it
- route new runtime work through specialized classes instead

### Suggested future split

- `zcl_llm_00_runtime_facade`
- `zcl_llm_00_text_util`
- `zcl_llm_00_token_util`
- `zcl_llm_00_factory`

### Priority

Low. This is cleanup, not a blocker.

## 2. LLM Core and Provider Layer

### Current

Primary classes:

- `src/00/zcl_llm_00_llm_lazy.clas.abap`
- `src/00/zcl_llm_00_payload_adapter.clas.abap`
- `src/00/zcl_llm_00_payload_adapter_cl.clas.abap`
- `src/00/zcl_llm_00_payload_adapter_4o.clas.abap`
- `src/00/zcl_llm_00_payload_adapter_o3.clas.abap`

### What is good

- multiple provider families are already supported
- model-family detection exists
- payload adaptation is separated at least partially
- caching and throttling are already integrated

### What is weak

`zcl_llm_00_llm_lazy` still mixes several responsibilities:

- provider detection
- URL construction
- auth headers
- transport sending
- cache lookup/write orchestration
- throttling

The payload adapter factory is also structurally awkward:

- `zcl_llm_00_payload_adapter` acts as a factory
- but it also implements the adapter interface with placeholder methods

That is a code smell.

### Recommendation

Improve this layer, but do it surgically.

#### Near-term improvements

1. Introduce a clearer internal provider contract:
   - model family
   - endpoint strategy
   - auth strategy
   - payload adapter selection

2. Stop treating the factory class as a pseudo-adapter:
   - either make it a pure factory
   - or create an abstract base adapter and a separate factory

3. Add a provider-neutral internal content-block/message model:
   - this is needed for compaction
   - this is needed for session persistence
   - this is needed for hypervisor-friendly evaluation flows

### Priority

Medium-high. This is one of the better infrastructure investments because it directly supports the agent-runtime roadmap.

## 3. Tool Base Infrastructure

### Current

Primary classes:

- `src/00/zif_llm_00_tool.intf.abap`
- `src/00/zcl_llm_00_tool_registry.clas.abap`
- `src/00/zcl_llm_00_tool_custom.clas.abap`
- `src/00/zcl_llm_00_tool_fm.clas.abap`
- `src/00/zcl_llm_00_tool_method.clas.abap`

### What is good

- the tool model is already deterministic enough
- JSON schema export exists
- dispatch by tool name is simple and effective
- custom-tool inheritance is pragmatic

### What is missing

The tool contract still lacks two important things:

1. Permission semantics
   - read-only
   - write
   - execute
   - dangerous

2. Standardized result envelope
   - many tools still return free text
   - this makes downstream policy and summarization harder

### Recommendation

This layer should be improved.

#### Proposed additions

- `zif_llm_00_tool~get_required_permission()`
- optional structured result contract:
  - `success`
  - `data`
  - `error`
  - `meta`

These changes will directly support:

- hooks
- policy enforcement
- deferred tool discovery
- sub-agent tool filtering
- better compaction summaries

### Priority

High. This is foundation work that directly enables the next runtime phase.

## 4. Session and Runtime Contracts

### Current

Primary classes:

- `src/00/zif_llm_00_session.intf.abap`
- `src/00/zcl_llm_00_session.clas.abap`
- `src/00/zcl_llm_00_session_store.clas.abap`
- `src/00/zcl_llm_00_executor.clas.abap`

### Assessment

This is the strongest foundation layer in the repository.

The main architectural weakness is not quality. The weakness is one missing capability:

- sessions do not persist the actual conversation message sequence

Without that, the runtime cannot do proper:

- compaction
- provider-neutral replay
- robust continuation
- evaluation over exact message history

### Recommendation

Prioritize evolution here, not redesign.

Add:

- typed message storage
- content blocks
- replace/update methods for compacted message history

### Priority

Very high. This is the key infrastructure blocker for the next runtime phase.

## 5. Utility Substrate

### Current

Representative classes:

- `zcl_llm_00_json`
- `zcl_llm_00_codec`
- `zcl_llm_00_cache`
- `zcl_llm_00_file*`
- `zcl_llm_00_list`
- `zcl_llm_00_predictoken`
- `zcl_llm_00_markdown`

### Assessment

This area mostly does not need large changes.

These classes provide the "boring infrastructure" that a runtime needs. They do not appear to be the source of the main architectural bottlenecks.

### Recommendation

Keep this layer mostly stable.

The only major action item here is to make better use of what already exists:

- use `predictoken` in compaction triggers
- reuse `agent_buffer` patterns at message-summary level
- keep JSON conversion as the central serialization path

### Priority

Low. Improve by reuse, not by refactor.

## 6. Template / Pattern / Formula / Flow Layer

### Current

Primary classes:

- `src/00/zcl_llm_00_pat.clas.abap`
- `src/00/zcl_llm_00_formula.clas.abap`
- `src/00/zcl_llm_00_step_lazy.clas.abap`
- `src/00/zcl_llm_00_flow_lazy.clas.abap`
- `src/00/zcl_llm_00_step_lazy_parallel.clas.abap`
- `src/00/zcl_llm_00_flow_lazy_parallel.clas.abap`

### Assessment

This subsystem is capable and nontrivial, but architecturally it belongs to an earlier generation of the project.

It appears to be:

- prompt-template oriented
- step/flow oriented
- file/pattern driven

It is not the main execution substrate of the new research-agent runtime.

That matters because it means this subsystem is not the best place to spend current architecture effort.

### What is good

- useful for demos and template-driven prompt workflows
- flexible composition model
- still relevant for some existing programs

### What is weak

- many factory entry points
- heavier conceptual model than the new runtime needs
- prompt construction and execution concerns are mixed
- it is not the clearest foundation for modern tool-calling agents

### Recommendation

Do not refactor this layer aggressively now.

Treat it as:

- a legacy-compatible subsystem
- still supported
- not the primary base for new agent-runtime features

If it is touched later, do it only for:

- bug fixes
- documentation
- compatibility shims
- isolation from the new runtime

### Priority

Low for refactor. Medium for documentation and boundary clarification.

## 7. What Should Be Improved Now

### Immediate infrastructure improvements worth doing

1. Add provider-neutral message/content-block model
2. Add message persistence into session
3. Add permission semantics to tool contracts
4. Add tool-registry filtering and search
5. Clean up payload adapter boundary

These are foundational improvements that directly support:

- compaction
- hypervisor
- hooks
- role-based sub-agents

## 8. What Should Wait

### Good candidates for later cleanup

1. Split `zcl_llm` facade
2. Normalize utility naming and layering
3. Rationalize old `new_from_*` factory proliferation
4. Revisit flow/formula subsystem design

These would improve maintainability, but they do not unlock the next runtime capabilities.

## 9. Recommended Decision Matrix

| Component | Decision | Why |
|---|---|---|
| `zcl_llm` | Refactor later | Overloaded facade, but not a blocker |
| `zcl_llm_00_llm_lazy` | Improve | Too many responsibilities in active runtime path |
| `zcl_llm_00_payload_adapter*` | Improve | Factory/interface boundary is weak |
| `zif_llm_00_tool` and registry | Improve | Missing permission and filtering contracts |
| `session` + `executor` contracts | Improve now | Main blocker for compaction/hypervisor |
| `json/cache/file/predictoken` utilities | Keep | Mostly good enough and reusable |
| `pat/formula/step/flow` | Freeze as legacy | Useful, but not the foundation for the modern agent runtime |

## Bottom Line

The base infrastructure does not need a broad rewrite.

What it needs is selective strengthening around the active runtime path:

- session message model
- provider-neutral internal protocol
- tool permission/result contracts
- cleaner provider boundary

The older template/flow layer should not drive the next architecture phase. It should remain supported, but it should not dictate the design of compaction, hooks, hypervisor logic, or sub-agent orchestration.

In short:

- strengthen the new runtime core
- keep utility substrate stable
- freeze the legacy prompt/flow subsystem instead of refactoring it first
