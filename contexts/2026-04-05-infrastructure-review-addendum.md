# Session Context: Infrastructure Review — Claw Code Perspective Addendum

Date: 2026-04-05
Depends on:
- `reports/2026-04-05-foundation-infrastructure-review.md` (foundation review)
- `reports/2026-04-05-gap-matrix.md`
- `reports/2026-04-05-implementation-roadmap.md`
- `contexts/2026-04-05-agent-runtime-upgrade.md` (main session context)

---

## What This Adds

Cross-reference of the foundation infrastructure review against Claw Code Rust runtime internals. Separates "confirmed by external evidence" from "opinion" and adds concrete mapping of where Claw Code solves the same problems differently.

---

## Confirmed: Three-Layer Diagnosis Is Correct

The foundation review correctly identifies three coexisting layers:

1. **Agent runtime core** (executor, session, tool_registry, research_agent, A2A, web terminal) — active path, improve
2. **Utility substrate** (json, file, cache, codec, predictoken, markdown) — keep stable
3. **Legacy template/flow** (pat, formula, step_lazy, flow_lazy) — freeze as legacy

Claw Code has NO analogue of layer 3. Their entire runtime is conversation loop + tools. The pat/formula/step/flow subsystem is a different paradigm and should not influence the agent runtime roadmap.

---

## Key Finding 1: Canonical Content Block Model Is Prerequisite, Not Improvement

The foundation review mentions provider-neutral content blocks in sections 2 and 7, but treats it as a "near-term improvement." Through the Claw Code lens, it is the **single most important architectural primitive**.

**Claw Code reference:** `claw-code/rust/crates/runtime/src/session.rs`

```rust
pub enum ContentBlock {
    Text { text: String },
    ToolUse { id: String, name: String, input: String },
    ToolResult { tool_use_id: String, tool_name: String, output: String, is_error: bool },
}

pub struct ConversationMessage {
    pub role: MessageRole,       // User | Assistant | Tool | System
    pub blocks: Vec<ContentBlock>,
    pub usage: Option<TokenUsage>,
}
```

Every downstream system operates on this single type:
- Executor builds `ConversationMessage` from streaming events
- Session stores `Vec<ConversationMessage>`
- Compaction reads and replaces messages
- Hypervisor evaluates message history
- Session persistence serializes/deserializes messages

**No downstream system ever sees Claude-specific or OpenAI-specific types.**

**zllm-v2 current state:** `zcl_llm_00_executor` parses responses into provider-specific types (`ts_claude_response`, `ts_oai_response`) and builds provider-specific JSON strings for message history (`lt_messages` as `zif_llm_00_types=>tt_message_in` with raw JSON content). This works for the executor loop but blocks compaction, hypervisor, and session message persistence.

**Decision:** Define `ts_content_block` and `ts_message` as the canonical internal model BEFORE wiring them into session. The conversion from Claude/OpenAI response to canonical blocks should happen in ONE place (executor, after parsing LLM response), not spread across consumers.

This is Phase 1.0 (pre-requisite to Phase 1.1 message persistence).

---

## Key Finding 2: `zcl_llm_00_llm_lazy` Decomposition Map

The foundation review says "too many responsibilities" but doesn't propose a cut. Claw Code provides the reference:

| Concern | Claw Code Location | zllm-v2 Current Location | Action |
|---|---|---|---|
| Provider detection | `api/src/providers/mod.rs::detect_provider_kind()` | `zcl_llm_00_llm_lazy::constructor` lines 166-180 | Already solved — `zcl_llm_00_capabilities` does this. Remove duplication from llm_lazy. |
| Auth headers | `api/src/client.rs` per-provider branch | `zcl_llm_00_llm_lazy::api_send` lines 115-140 | Move to payload adapter. Each adapter knows its provider's auth scheme. |
| URL construction | `api/src/providers/anthropic.rs`, `openai_compat.rs` | `zcl_llm_00_llm_lazy` lines 183-207 | Move to provider config or payload adapter. |
| Rate limiting | Separate concern in Claw Code | `zcl_llm_00_llm_lazy` class-level `gt_lim` | Keep in llm_lazy. Document that `gt_lim` is CLASS-DATA shared across all instances. |
| HTTP transport | `reqwest` client | `zcl_llm_00_llm_lazy::api_send` | Keep in llm_lazy. SAP HTTP client (`cl_http_client`) is inherently coupled to transport. |
| Cache orchestration | Not in client | `zcl_llm_00_llm_lazy` + `zcl_llm_00_llm_response` | Keep in llm_lazy. Cache is a cross-cutting concern at this level. |

**Cheapest valuable first step:** Move auth header logic from `api_send()` into payload adapters. Then `llm_lazy` becomes pure: HTTP transport + cache + throttle. No provider-specific knowledge.

**Priority:** Medium. Not blocking Phase 1, but makes provider-neutral content blocks cleaner.

---

## Key Finding 3: Tool Result Envelope Is Optional

The foundation review recommends standardizing tool output as `{success, data, error, meta}`.

**Claw Code does NOT do this.** Tools return `Result<String, ToolError>` — plain string or error. The `is_error` flag lives in `ContentBlock::ToolResult`, not in the tool output itself.

This works because:
- Permission enforcement is a separate layer (pre-tool hook), not part of tool result
- Hook feedback is injected as additional messages, not embedded in tool output
- Compaction summarizes tool NAMES and ARGUMENTS (from `ToolUse` blocks), not tool output text

**Decision:** Tool result envelope is NOT a prerequisite for any Phase 1/1.5/2 work. The existing `zif_llm_00_tool=>ts_tool_result` with `success`/`output`/`error` fields is adequate. Invest in hook feedback injection (Phase 2.1) instead.

---

## Key Finding 4: Payload Adapter Factory/Interface Code Smell

The foundation review correctly identifies that `zcl_llm_00_payload_adapter` acts as both factory AND pseudo-adapter.

**Claw Code reference:** `api/src/client.rs`
```rust
pub enum ProviderClient {
    Anthropic(AnthropicClient),
    Xai(OpenAiCompatClient),
    OpenAi(OpenAiCompatClient),
}

impl ProviderClient {
    pub fn from_model(model: &str) -> Result<Self, ApiError> { ... }  // Pure factory
}
```

Clean separation: `ProviderClient` is an enum (factory via `from_model`), each variant holds a typed client. No shared base with placeholder methods.

**In zllm-v2 terms:** `zcl_llm_00_payload_adapter` should be either:
- A pure factory class with only `new()` method, OR
- An abstract base with `input()`, `input_with_tools()`, `output()` as abstract methods

Not both. Current mix is confusing but NOT blocking. Fix when touching this layer for auth header extraction.

---

## Key Finding 5: What NOT to Touch

Confirmed by both the foundation review and Claw Code analysis:

| Class | Verdict | Rationale |
|---|---|---|
| `zcl_llm_00_json_base` | DO NOT TOUCH | 31K tokens, auto-generated, opaque. But it works. Claw Code's `serde_json` is equally opaque to non-Rust developers. No alternative in ABAP. |
| `zcl_llm_00_codec` | DO NOT TOUCH | XOR is not encryption. But for API key obfuscation in `ZLLM_00_BIN` it's sufficient. Real security is SAP authorization objects. |
| `zcl_llm_00_cache` | DO NOT TOUCH | Seed-based partitioning works. No Claw Code analogue (they don't cache LLM responses). |
| `zcl_llm_00_predictoken` | USE MORE, DON'T REWRITE | Wire as compaction trigger. The estimation logic is solid. |
| `zcl_llm_00_agent_buffer` | USE AS PATTERN | 8KB chunking pattern is the message-level analogue for compaction segmentation. |
| `pat/formula/step/flow` | FREEZE | Legacy. Useful for template-driven workflows. Not the foundation for agent runtime. |

---

## Updated Phase Sequence

Based on this review, Phase 1 gets a sub-step:

### Phase 1.0: Canonical content block model (NEW)
- Define `ts_content_block` (text / tool_use / tool_result) and `ts_message` (role + blocks) as provider-neutral types
- Location: `zif_llm_00_types` or new `zif_llm_00_content_block`
- Add conversion methods in executor: Claude response -> canonical, OpenAI response -> canonical
- This is a refactoring of executor internals, no external API change

### Phase 1.1: Message persistence in session (unchanged)
- Add `tt_messages` to `zif_llm_00_session` using the canonical types from 1.0
- Wire `push_message()` in executor after conversion to canonical form
- Single write point per message, not per-field

### Phase 1.2: Compaction engine (unchanged)
- Operates on canonical `tt_messages`, knows nothing about Claude or OpenAI

### Phase 1.5: Hypervisor (unchanged)
- Evaluates canonical message history, not provider-specific responses

---

## Work Tracks

This context supports three parallel tracks:

### Track A: Agent Runtime (critical path)
Phase 1.0 -> 1.1 -> 1.2 -> 1.5 -> 2.1 (hooks) -> 2.2 (registry filter) -> 3.1 (sub-agents)

Documents:
- `reports/2026-04-05-implementation-roadmap.md` — full spec
- `reports/2026-04-05-gap-matrix.md` — what exists vs missing
- `contexts/2026-04-05-agent-runtime-upgrade.md` — session seed with file references
- This file — infrastructure alignment

### Track B: Infrastructure Cleanup (parallel, non-blocking)
- Move auth headers from `llm_lazy` to payload adapters
- Split payload adapter factory from interface
- Move URL construction to provider config
- Document `gt_lim` class-level scope

Documents:
- `reports/2026-04-05-foundation-infrastructure-review.md` — full assessment
- This file — Claw Code decomposition map

### Track C: Legacy Stabilization (low priority)
- Document pat/formula/step/flow boundary
- Ensure no new runtime features leak into legacy layer
- Bug fixes only

Documents:
- `reports/2026-04-05-foundation-infrastructure-review.md` section 6

---

## Reference: Claw Code File Map for Each Track

### Track A references
| Topic | Claw Code file |
|---|---|
| Canonical content blocks | `rust/crates/runtime/src/session.rs` lines 28-51 |
| Conversation loop with canonical messages | `rust/crates/runtime/src/conversation.rs` lines 296-485 |
| Compaction on canonical messages | `rust/crates/runtime/src/compact.rs` lines 96-271 |
| Hook integration in loop | `rust/crates/runtime/src/hooks.rs` lines 309-411 |
| Permission policy | `rust/crates/runtime/src/permissions.rs` lines 175-292 |
| Prompt builder | `rust/crates/runtime/src/prompt.rs` lines 140-162 |
| Tool registry with filtering | `rust/crates/tools/src/lib.rs` lines 69-367 |
| Deferred tool search | `rust/crates/tools/src/lib.rs` lines 3795-3912 |

### Track B references
| Topic | Claw Code file |
|---|---|
| Provider client factory | `rust/crates/api/src/client.rs` — `ProviderClient::from_model()` |
| Provider-specific adapters | `rust/crates/api/src/providers/anthropic.rs`, `openai_compat.rs` |
| Auth per provider | `rust/crates/api/src/client.rs` — per-variant auth handling |
| Model metadata | `rust/crates/api/src/providers/mod.rs` — `detect_provider_kind()`, `metadata_for_model()` |
