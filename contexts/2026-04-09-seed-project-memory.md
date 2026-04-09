# Seed: Project Memory Refresh

Date: 2026-04-09
Purpose: Fast start for the next session without redoing project discovery.

---

## Read First

1. `contexts/2026-04-09-project-memory.md`
2. `contexts/2026-04-05-agent-runtime-upgrade.md`
3. `contexts/2026-04-05-infrastructure-review-addendum.md`
4. `reports/2026-04-05-gap-matrix.md`
5. `reports/2026-04-05-implementation-roadmap.md`

These five files are the current project memory stack.

---

## Current Best Understanding

`zllm-v2` is already a capable ABAP agent runtime with:

- executor loop
- tool registry
- session model
- persistence
- research agent
- A2A
- web terminal

The project is blocked not by missing domain tools, but by missing runtime-control primitives:

- canonical message model
- persisted message history
- compaction
- hypervisor
- hooks

---

## Default Next Step

If resuming implementation work, the safest default entry point is:

### Phase 1.0 / 1.1

Define canonical internal message/content-block types and wire them into session persistence.

Target files:

- `src/00/zif_llm_00_types.intf.abap` or a new narrow interface for canonical message blocks
- `src/00/zif_llm_00_session.intf.abap`
- `src/00/zcl_llm_00_session.clas.abap`
- `src/00/zcl_llm_00_executor.clas.abap`

Success condition:

- executor produces canonical internal messages
- session persists them
- no provider-specific history format leaks into compaction-facing code

---

## Guardrails For Next Session

- do not start with broad cleanup of `zcl_llm`
- do not refactor legacy `pat/formula/step/flow` unless fixing a local bug
- do not invent more tools before runtime control-plane work
- keep behavior stable when touching executor/session boundaries
- prefer narrow, testable increments

---

## If The Session Is About Design Instead Of Code

Use this order of discussion:

1. confirm the concrete user job
2. identify the narrowest runtime gap blocking it
3. map to existing classes first
4. only then decide whether a new class/interface is justified

---

## Compression Of The Wisdom

- The project is stronger than it looks.
- The runtime base already exists.
- The real work is orchestration discipline.
- Message persistence is the main missing primitive.
- Compaction and hypervisor are the next meaningful steps.
- Freeze legacy layers unless they are directly on the execution path.
