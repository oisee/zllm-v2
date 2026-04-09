# ZLLM-V2 Through The Lens of Agent Frameworks

Date: 2026-04-05
Repo: `zllm-v2`
Reference reports:
- `/home/alice/dev/claw-code/reports/abap_agentic_harness_reuse_report.md`
- `/home/alice/dev/claw-code/reports/2026-04-01-gemini-abap-agentic-harness-reuse-report.md`
- `/home/alice/dev/claw-code/reports/2026-04-01-gemini-abap-harness-deep-dive.md`

## Executive Summary

`zllm-v2` is already beyond a simple ABAP LLM wrapper. It contains the core of a real agent runtime:

- a research-agent orchestrator with a broad tool surface
- a model-to-tool execution loop
- structured session persistence
- provider-aware tool calling for Claude and OpenAI-style APIs
- A2A exposure and a web terminal surface

Through the lens of modern agent frameworks, the repository is strongest in its runtime fundamentals and weakest in its control plane. The main opportunity is not to add more tools. The main opportunity is to add better orchestration discipline around the existing tools.

The highest-value adaptations from the external reports are:

1. Context compaction with continuation instructions
2. Pre/post-tool policy hooks
3. Role-specific sub-agents with enforced tool subsets
4. Layered, budgeted prompt construction

## What Already Exists

### 1. Real agent loop

The repository already has a concrete executor loop that:

- builds provider-specific tool payloads
- sends messages to the LLM
- parses tool calls
- invokes tools
- feeds tool results back into the next iteration

Key implementation:

- `src/00/zcl_llm_00_executor.clas.abap`

This is a genuine harness primitive, not just an embellished prompt.

### 2. Structured tool runtime

The tool registry already supports:

- tool registration
- JSON tool definitions
- Claude/OpenAI export formats
- call dispatch by tool name

Key implementation:

- `src/00/zcl_llm_00_tool_registry.clas.abap`

This aligns well with the external reports' emphasis on deterministic tool contracts and provider-neutral execution surfaces.

### 3. Session persistence and investigation state

The repository already models sessions with:

- `hyper_runs`
- per-executor tool traces
- findings
- conclusions
- key facts
- plan items
- final answer

Key implementation:

- `src/00/zif_llm_00_session.intf.abap`
- `src/00/zcl_llm_00_session.clas.abap`
- `src/00/zcl_llm_00_session_store.clas.abap`

This is one of the strongest parts of the codebase. It already resembles the stateful session architecture recommended in the external reports.

### 4. Typed content-block support

The repository already supports content block modeling for Claude-style tool calling:

- `text`
- `tool_use`
- `tool_result`

Key implementation:

- `src/00/zcl_llm_00_claude_in.clas.abap`
- `src/00/zcl_llm_00_claude_out.clas.abap`

This means one major recommendation from the reports has effectively already been implemented.

### 5. Strong research-agent surface

The research agent registers a substantial toolset:

- discovery
- source reading
- dependency analysis
- dictionary and CDS inspection
- buffer access
- session/document knowledge reuse
- plan writing
- document creation and persistence

Key implementation:

- `src/00/zcl_llm_00_research_agent.clas.abap`

This is already close to a usable ABAP investigation harness.

## What Is Still Missing

### 1. Context compaction is mostly still design, not runtime

The repository has a design for compaction and hypervisor behavior, but the compaction engine is not yet a clear runtime primitive in the current execution flow.

Key design doc:

- `docs/2026-01-04-agent-architecture-v2.md`

This is the biggest runtime gap relative to the external reports.

### 2. Hypervisor exists more as a session shape than an active evaluator

The session model already has `hyper_runs`, verdicts, feedback, and appeal structures. That is good groundwork. But the repository does not yet appear to enforce a full second-pass evaluator loop that judges executor completeness in the way the reports recommend.

### 3. Tool security is designed, but control-plane policy is not fully implemented

The repository has good thinking around greenlists and dynamic discovery constraints, but this is still largely captured as a design.

Key doc:

- `docs/2026-01-05-tool-security-design.md`

What is still missing is a generalized hook plane:

- pre-tool allow/warn/deny
- post-tool audit/enrichment
- policy feedback injected back into the agent loop

### 4. No role-gated sub-agent model yet

The external reports strongly recommend sub-agents whose role is enforced by allowed-tool subsets, not only by prompt text. `zllm-v2` does not yet appear to have that orchestration layer.

This matters because it is the cleanest path to safe delegation in ABAP:

- exploration agents stay read-only
- planning agents stay documentation-oriented
- verification agents get execution-heavy tools

### 5. Prompt construction is still monolithic

The current research-agent system prompt is largely built as one large string. That works, but it is less scalable than a layered prompt builder with budgets and source precedence.

This is weaker than the report's recommended model of:

- global instructions
- local/package instructions
- runtime environment
- session summary
- current task

## Best Reuse From The External Reports

## 1. Compaction with "resume directly" continuation

This is the most valuable adaptation.

Recommended implementation:

- add a compact manager class
- trigger compaction based on message count and approximate token budget
- summarize old turns into key facts and pending work
- preserve the last 4-6 turns verbatim
- inject a continuation system message telling the model to resume directly and not recap

Why first:

- it raises session quality immediately
- it reduces token waste
- it enables longer investigations without losing direction

## 2. Policy hooks as a first-class runtime layer

Recommended implementation:

- add a hook interface with `PRE_TOOL` and `POST_TOOL`
- allow `ALLOW`, `WARN`, `DENY`
- append hook feedback into trace and optionally into agent-visible context

Best initial ABAP use cases:

- block unsafe table reads/writes
- gate dynamic FM/method tools
- restrict production-client actions
- enrich failed execution results with contextual diagnostics

## 3. Role-specific sub-agents with enforced tool subsets

Recommended initial agent types:

- `EXPLORER`
- `PLANNER`
- `VERIFIER`

Minimal ABAP-safe mapping:

- `EXPLORER`: search/source/callers/callees/grep/read/table/cds
- `PLANNER`: write_plan, docs, sessions, document search
- `VERIFIER`: run_report, selected checks, selected execution tools

Critical principle:

Role must be enforced in the registry or executor by allowed tool names. Prompt-only role separation is not enough.

## 4. Layered prompt builder

Recommended sections:

1. stable agent behavior
2. environment metadata
3. package or repo-local instructions
4. session summary
5. current task and scope

Also add:

- size budgets
- deduplication
- deterministic ordering

This will improve maintainability more than further prompt tuning.

## Practical Recommendation Order

### Phase 1

- Implement compaction
- Implement hook interfaces
- Connect hook outcomes to trace and session

### Phase 2

- Refactor prompt building into layered sections
- Add tool policy config to the runtime, not only docs
- Add deferred tool discovery with allowlists

### Phase 3

- Introduce sub-agent types with enforced tool subsets
- Add a true hypervisor/evaluator pass
- Use hypervisor verdicts to continue, complete, or escalate

## Bottom Line

`zllm-v2` already has the hard base layer:

- structured tools
- typed tool calling
- stateful sessions
- cross-provider runtime support
- broad ABAP research capabilities

What it lacks is the next layer of agent discipline:

- context compression
- policy hooks
- enforced delegation roles
- prompt assembly governance

That means the best ideas to import from the external reports are orchestration patterns, not more business tools.

If these are added carefully, `zllm-v2` can move from a capable single-agent ABAP research harness to a more modern, controlled, framework-grade agent runtime.
