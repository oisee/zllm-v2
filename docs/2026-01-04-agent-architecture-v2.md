# Agent Architecture v2 - Context, Compact, Hypervisor

**Date:** 2026-01-04
**Status:** DESIGN

---

## Current State

```
┌─────────────────────────────────────────────────────┐
│                  Research Agent                      │
├─────────────────────────────────────────────────────┤
│  User Question                                       │
│       ↓                                             │
│  ┌─────────────┐    ┌──────────────┐               │
│  │  Executor   │───▶│  Tool Call   │               │
│  │  (loop)     │◀───│  Results     │               │
│  └─────────────┘    └──────────────┘               │
│       ↓                                             │
│  Final Answer                                       │
└─────────────────────────────────────────────────────┘

Context Storage:
- ZCL_LLM_00_AGENT_CTX: findings[], artifacts[]
- ZCL_LLM_00_AGENT_BUFFER: large outputs (truncated)
- Conversation history: in-memory (tt_messages)
```

**Problems:**
1. No summarization - context grows until overflow
2. No evaluation of answer quality
3. No way to continue if answer is incomplete
4. Intermediate conclusions lost between iterations

---

## Proposed Architecture v2

```
┌──────────────────────────────────────────────────────────────┐
│                      HYPERVISOR                               │
│  ┌────────────────────────────────────────────────────────┐  │
│  │ Evaluates: "Is the question fully answered?"           │  │
│  │ Actions: COMPLETE | CONTINUE(feedback) | APPEAL        │  │
│  │ Max iterations: 2                                      │  │
│  └────────────────────────────────────────────────────────┘  │
│       ↑ answer + findings              ↓ feedback            │
├──────────────────────────────────────────────────────────────┤
│                       EXECUTOR                                │
│  ┌──────────────┐   ┌──────────────┐   ┌──────────────┐     │
│  │   Compact    │   │    Tools     │   │   Context    │     │
│  │   Manager    │   │   (12+)      │   │   Store      │     │
│  └──────────────┘   └──────────────┘   └──────────────┘     │
│       │                   │                   │              │
│       ▼                   ▼                   ▼              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              Working Memory                          │    │
│  │  - Conversation history (compacted)                  │    │
│  │  - Key facts extracted                               │    │
│  │  - Intermediate conclusions                          │    │
│  │  - Tool result buffer                                │    │
│  └─────────────────────────────────────────────────────┘    │
└──────────────────────────────────────────────────────────────┘
```

---

## 1. Context Store (Enhanced)

### Current: ZCL_LLM_00_AGENT_CTX
```abap
TYPES: BEGIN OF ts_finding,
         category TYPE string,
         title    TYPE string,
         content  TYPE string,
       END OF ts_finding.
```

### Enhanced: Add Intermediate Storage

```abap
TYPES: BEGIN OF ts_conclusion,
         iteration   TYPE i,
         topic       TYPE string,
         conclusion  TYPE string,
         confidence  TYPE string,  " HIGH/MEDIUM/LOW
         sources     TYPE string,  " object names used
       END OF ts_conclusion.

TYPES: BEGIN OF ts_key_fact,
         fact_id   TYPE string,
         category  TYPE string,
         fact      TYPE string,
         source    TYPE string,
       END OF ts_key_fact.

DATA mt_conclusions TYPE TABLE OF ts_conclusion.
DATA mt_key_facts   TYPE TABLE OF ts_key_fact.
DATA mv_summary     TYPE string.  " Running summary
```

### Methods

```abap
METHODS add_conclusion
  IMPORTING iv_topic      TYPE string
            iv_conclusion TYPE string
            iv_confidence TYPE string DEFAULT 'MEDIUM'.

METHODS add_key_fact
  IMPORTING iv_category TYPE string
            iv_fact     TYPE string
            iv_source   TYPE string.

METHODS get_context_summary
  RETURNING VALUE(rv_) TYPE string.

METHODS export_for_hypervisor
  RETURNING VALUE(rv_) TYPE string.  " Compact representation
```

---

## 2. Compact Strategy

### Strategy: Hierarchical Summarization

```
Level 0: Raw conversation (all messages)
    ↓ After N messages or K tokens
Level 1: Tool results summarized, keep conclusions
    ↓ After M iterations
Level 2: Key facts only + running summary
```

### Trigger Conditions

| Condition | Action |
|-----------|--------|
| Messages > 20 | Summarize oldest 10 into facts |
| Tool result > 8KB | Already truncated by buffer |
| Iteration complete | Extract conclusions |
| Context > 80% limit | Emergency compact |

### Compact Manager

```abap
CLASS zcl_llm_00_compact_manager DEFINITION.
  PUBLIC SECTION.
    CONSTANTS c_max_messages TYPE i VALUE 20.
    CONSTANTS c_max_context_tokens TYPE i VALUE 50000.

    METHODS should_compact
      IMPORTING it_messages TYPE tt_messages
      RETURNING VALUE(rv_) TYPE abap_bool.

    METHODS compact
      IMPORTING it_messages TYPE tt_messages
                io_context  TYPE REF TO zif_llm_00_agent_ctx
      RETURNING VALUE(rt_) TYPE tt_messages.  " Compacted

  PRIVATE SECTION.
    METHODS summarize_messages
      IMPORTING it_messages TYPE tt_messages
      RETURNING VALUE(rv_) TYPE string.

    METHODS extract_key_facts
      IMPORTING iv_tool_result TYPE string
      RETURNING VALUE(rt_) TYPE tt_key_facts.
ENDMETHOD.
```

### Compact Algorithm

```
1. Count messages and estimate tokens
2. If over threshold:
   a. Take oldest N messages (not system prompt)
   b. Call LLM: "Summarize these exchanges, extract key facts"
   c. Replace N messages with 1 summary message
   d. Store key facts in context
3. Return compacted message list
```

### Summary Message Format

```
[CONTEXT SUMMARY - Iteration 1-3]
Key Facts:
- TAXUSVER table contains Vertex configuration
- Condition type UTXJ handles external tax
- BAdI BADI_TAX_CALC has 2 implementations

Conclusions:
- Tax calculation uses Vertex for US orders (HIGH confidence)
- Pricing procedure ZSTAND includes tax conditions (HIGH confidence)

Previous tool calls: search_object(3), get_source(5), get_table(2)
```

---

## 3. Hypervisor Pattern

### Role

The Hypervisor is a **separate LLM call** that evaluates the executor's work:

```
Input:
- Original question
- Executor's answer
- Findings list
- Key facts
- Tool call count / iterations

Output:
- Verdict: COMPLETE | INCOMPLETE | NEEDS_CLARIFICATION
- If INCOMPLETE: What's missing?
- If NEEDS_CLARIFICATION: What to ask user?
```

### Hypervisor Prompt Template

```
You are a Quality Evaluator for an ABAP Research Agent.

ORIGINAL QUESTION:
{question}

EXECUTOR'S ANSWER:
{answer}

FINDINGS RECORDED:
{findings}

KEY FACTS DISCOVERED:
{key_facts}

INVESTIGATION STATS:
- Iterations: {iterations}
- Tool calls: {tool_calls}
- Objects examined: {object_count}

EVALUATE:
1. Does the answer fully address the question?
2. Are there obvious gaps in the investigation?
3. Were enough sources examined?

RESPOND WITH ONE OF:
- COMPLETE: The answer is satisfactory
- INCOMPLETE: <what's missing>
- CLARIFY: <question for user>
```

### Implementation

```abap
CLASS zcl_llm_00_hypervisor DEFINITION.
  PUBLIC SECTION.
    TYPES: BEGIN OF ts_verdict,
             status   TYPE string,  " COMPLETE/INCOMPLETE/CLARIFY
             feedback TYPE string,
             score    TYPE i,       " 1-10
           END OF ts_verdict.

    METHODS evaluate
      IMPORTING iv_question  TYPE string
                iv_answer    TYPE string
                io_context   TYPE REF TO zif_llm_00_agent_ctx
                is_stats     TYPE ts_stats
      RETURNING VALUE(rs_) TYPE ts_verdict.

  PRIVATE SECTION.
    DATA mo_llm TYPE REF TO zif_llm_00_llm_lazy.

    METHODS build_eval_prompt
      IMPORTING ...
      RETURNING VALUE(rv_) TYPE string.
ENDCLASS.
```

### Hypervisor Loop

```abap
METHOD investigate_with_hypervisor.
  DATA(lv_max_hyper_iterations) = 2.
  DATA(lv_hyper_iteration) = 0.

  WHILE lv_hyper_iteration < lv_max_hyper_iterations.
    " Run executor
    DATA(ls_result) = run_executor( iv_question = lv_current_question ).

    " Evaluate
    DATA(ls_verdict) = mo_hypervisor->evaluate(
      iv_question = iv_original_question
      iv_answer   = ls_result-answer
      io_context  = mo_context
      is_stats    = get_stats( ) ).

    CASE ls_verdict-status.
      WHEN 'COMPLETE'.
        RETURN ls_result.

      WHEN 'INCOMPLETE'.
        " Continue with feedback
        lv_current_question = iv_original_question &&
          |\n\n[HYPERVISOR FEEDBACK: { ls_verdict-feedback }]|.
        lv_hyper_iteration = lv_hyper_iteration + 1.

      WHEN 'CLARIFY'.
        " Return to user for clarification
        ls_result-needs_clarification = abap_true.
        ls_result-clarification_question = ls_verdict-feedback.
        RETURN ls_result.
    ENDCASE.
  ENDWHILE.

  " Max iterations reached
  RETURN ls_result.
ENDMETHOD.
```

### Appeal Mechanism (3-tier)

```
┌─────────────────────────────────────────────────────────────┐
│                         USER                                 │
│   (Final arbiter - can override hypervisor)                 │
└─────────────────────────────────────────────────────────────┘
        ↑ APPEAL_TO_USER                    ↓ User decision
┌─────────────────────────────────────────────────────────────┐
│                      HYPERVISOR                              │
│   - Evaluates executor answer                               │
│   - Can be appealed by executor                             │
│   - Accepts/rejects appeal                                  │
└─────────────────────────────────────────────────────────────┘
        ↑ answer + appeal         ↓ COMPLETE/INCOMPLETE/ACCEPT_APPEAL
┌─────────────────────────────────────────────────────────────┐
│                       EXECUTOR                               │
│   - Does investigation                                      │
│   - Can appeal if thinks hypervisor is too harsh            │
│   - Provides justification for appeal                       │
└─────────────────────────────────────────────────────────────┘
```

### Executor Actions

The executor has these special actions available:

| Action | When to Use |
|--------|-------------|
| `APPEAL_TO_HYPERVISOR` | Disagree with hypervisor's INCOMPLETE verdict |
| `APPEAL_TO_USER` | Bypass hypervisor entirely, ask user directly |
| `REQUEST_CLARIFICATION` | Need more information from user |

### Executor Appeal to Hypervisor

Executor can signal it disagrees with INCOMPLETE verdict:

```abap
TYPES: BEGIN OF ts_appeal,
         action     TYPE string,   " APPEAL_TO_HYPERVISOR | APPEAL_TO_USER
         reason     TYPE string,   " Why executor thinks it's complete
         evidence   TYPE string,   " What was found
         limitation TYPE string,   " Why more investigation won't help
       END OF ts_appeal.

" In executor final answer
IF executor_confident( ) AND hypervisor_said_incomplete( ).
  ls_appeal-reason = |I believe the question is fully answered.|.
  ls_appeal-evidence = |Examined { lv_count } objects, found { lv_findings } relevant findings.|.
  ls_appeal-limitation = |Further investigation unlikely to yield new insights - | &&
                         |all relevant objects in scope have been examined.|.
ENDIF.
```

### Direct User Appeal (APPEAL_TO_USER)

Executor can bypass hypervisor and go directly to user when:
- Hypervisor has already rejected the same appeal twice
- Executor believes hypervisor is being unreasonably harsh
- Task requires subjective judgment only user can make

```abap
" Direct appeal to user
IF lv_hypervisor_rejections >= 2.
  ls_appeal-action = 'APPEAL_TO_USER'.
  ls_appeal-reason = |Hypervisor has rejected my work { lv_hypervisor_rejections } times. | &&
                     |I believe the investigation is thorough and complete.|.
  ls_appeal-evidence = |Found { lv_findings } findings across { lv_objects } objects.|.
  ls_appeal-limitation = |I have exhausted all investigation avenues within scope.|.
ENDIF.
```

User sees:
```
┌────────────────────────────────────────────────────────┐
│ Executor Appeals Directly to You                       │
│                                                        │
│ The executor has investigated your question and        │
│ believes the work is complete, but the quality         │
│ evaluator disagrees.                                   │
│                                                        │
│ Executor's answer: [summary...]                        │
│ Executor's argument: "I found 15 relevant findings..." │
│                                                        │
│ What would you like to do?                            │
│ [1] Accept the answer (looks good enough)             │
│ [2] Side with evaluator (continue investigating)      │
│ [3] Ask me a question first                           │
└────────────────────────────────────────────────────────┘
```

### Hypervisor Appeal Evaluation

```
[EXECUTOR APPEAL]
The executor believes the investigation is complete despite your INCOMPLETE verdict.

EXECUTOR'S ARGUMENT:
{appeal_reason}

EVIDENCE:
{appeal_evidence}

LIMITATION:
{appeal_limitation}

EVALUATE THE APPEAL:
- ACCEPT_APPEAL: Executor has a point, mark as COMPLETE
- REJECT_APPEAL: Investigation genuinely incomplete, provide specific guidance
- ESCALATE_TO_USER: Unclear, let user decide
```

### Escalation to User

When executor and hypervisor disagree (or hypervisor uncertain):

```abap
TYPES: BEGIN OF ts_escalation,
         question         TYPE string,
         executor_answer  TYPE string,
         executor_appeal  TYPE string,
         hypervisor_view  TYPE string,
         options          TYPE string_table,  " User choices
       END OF ts_escalation.

" Present to user
ls_escalation-question = iv_original_question.
ls_escalation-executor_answer = ls_result-answer.
ls_escalation-executor_appeal = |I found { lv_count } relevant objects and believe | &&
                                |the question is answered.|.
ls_escalation-hypervisor_view = |Hypervisor notes: { ls_verdict-feedback }|.
ls_escalation-options = VALUE #(
  ( `Accept executor's answer (it's good enough)` )
  ( `Continue investigation (hypervisor is right)` )
  ( `Ask me a clarifying question first` )
).
```

### User Response Handling

```abap
CASE lv_user_choice.
  WHEN 1.  " Accept
    " Mark complete, return executor answer
    ls_result-status = 'COMPLETE'.
    ls_result-resolved_by = 'USER_OVERRIDE'.

  WHEN 2.  " Continue
    " Give hypervisor feedback to executor
    lv_feedback = ls_verdict-feedback && | [USER CONFIRMED: Continue investigation]|.
    " Resume executor loop

  WHEN 3.  " Clarify
    " Get user's question, add to context, resume
ENDCASE.
```

### Full Flow Example

```
1. User: "How does Vertex tax calculation work?"

2. Executor (iteration 1-5):
   - Searches, reads source, finds config
   - Answer: "Vertex uses RFC to external service, configured in TAXUSVER..."

3. Hypervisor: INCOMPLETE
   - "Missing: error handling, fallback behavior, retry logic"

4. Executor (iteration 6-8):
   - Finds error handling
   - APPEALS: "I've examined all Vertex-related classes. The error handling
     uses standard exceptions. No custom retry logic exists in this system."

5. Hypervisor evaluates appeal:
   - ESCALATE_TO_USER: "Executor claims complete, but I expected retry logic.
     User should decide if this is acceptable."

6. User sees:
   ┌────────────────────────────────────────────────────────┐
   │ Investigation Dispute                                  │
   │                                                        │
   │ Question: "How does Vertex tax calculation work?"      │
   │                                                        │
   │ Executor says: "Found RFC config, error handling uses  │
   │ standard exceptions, no custom retry logic exists."    │
   │                                                        │
   │ Hypervisor notes: "Expected retry logic documentation" │
   │                                                        │
   │ What would you like to do?                            │
   │ [1] Accept answer (good enough)                       │
   │ [2] Continue investigating                            │
   │ [3] Let me clarify what I need                        │
   └────────────────────────────────────────────────────────┘

7. User: [1] Accept
   → Final answer delivered with note: "Resolved by user override"
```

---

## 4. Tax/Vertex Investigation Tools

### Priority Tools for Tax Investigation

| Tool | Purpose | Tables/APIs |
|------|---------|-------------|
| `get_tax_config` | Tax procedure & codes | T007A, T007S, T007V |
| `get_pricing_procedure` | Condition types, sequence | T683, T683S, T682 |
| `get_condition_types` | Pricing condition details | T685, T685T |
| `get_vertex_config` | Vertex-specific settings | TAXUSVER, custom |
| `get_badi_implementations` | Tax calculation BAdIs | SXC_EXIT_INFO |
| `get_messages` | Tax error messages | T100 (TXUS*, VTX*) |

### Tax Investigation Scenario

```
Question: "How does tax calculation work for US sales orders?"

Hypervisor Iteration 1:
  Executor finds:
  - Pricing procedure ZSTAND
  - Condition type UTXJ (external tax)
  - TAXUSVER config for Vertex

  Hypervisor: INCOMPLETE - "Check BAdI implementations and error handling"

Hypervisor Iteration 2:
  Executor adds:
  - BAdI BADI_SD_TAX implementations
  - Message class TXUS errors
  - RFC destination for Vertex

  Hypervisor: COMPLETE
```

---

## 5. Implementation Plan

### Phase 1: Context Enhancement (4h)
- [ ] Add ts_conclusion, ts_key_fact to ZCL_LLM_00_AGENT_CTX
- [ ] Implement add_conclusion, add_key_fact methods
- [ ] Add get_context_summary for compact representation

### Phase 2: Compact Manager (1d)
- [ ] Create ZCL_LLM_00_COMPACT_MANAGER
- [ ] Implement should_compact logic
- [ ] Implement summarize_messages (LLM call)
- [ ] Integrate into executor loop

### Phase 3: Hypervisor (1d)
- [ ] Create ZCL_LLM_00_HYPERVISOR class
- [ ] Design evaluation prompt
- [ ] Implement evaluate method
- [ ] Add hypervisor loop to research agent
- [ ] Add appeal mechanism

### Phase 4: Tax Tools (4h)
- [ ] Implement get_tax_config
- [ ] Implement get_pricing_procedure
- [ ] Implement get_vertex_config
- [ ] Implement get_badi_implementations

---

## Open Questions

1. **Compact LLM**: Use same model or smaller/cheaper model for summarization?

2. **Hypervisor model**: Same model or different? (Different might give fresh perspective)

3. **User interaction**: Should hypervisor be able to ask user questions mid-investigation?

4. **Persistence**: Store context across sessions? (Resume investigation)

5. **Parallel tools**: Can executor call multiple tools in parallel to speed up?

---

*Architecture design for ZLLM v2*
