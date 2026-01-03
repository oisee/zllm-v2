# ABAP Research & Coding Agent - Implementation Plan

**Date:** 2026-01-03
**Status:** PROPOSED
**Package:** $ZLLM_AGENT (new)

---

## Executive Summary

Create an ABAP-native research and coding agent that can:
- Investigate codebases using "where-used", source code analysis, and CDS dependencies
- Traverse code graphs up/down (callers ↔ callees)
- Probe table contents and analyze data models
- Generate documentation and reports in markdown format
- Use existing infrastructure: ZRAY*, ZADT/ZADT_VSP, ZGIT_DEV

---

## Part 1: Agent Architecture Patterns

### ReAct Pattern (Reasoning + Acting)

Based on [Yao et al., 2022](https://www.promptingguide.ai/techniques/react), the ReAct framework interleaves:

```
┌─────────────────────────────────────────────────────────────────┐
│                         AGENT LOOP                               │
├─────────────────────────────────────────────────────────────────┤
│  1. THOUGHT  - Analyze current state, decide what to do next    │
│  2. ACTION   - Execute a tool (search, read, analyze)           │
│  3. OBSERVE  - Process tool result, update context              │
│  4. REPEAT   - Until task complete or max iterations            │
└─────────────────────────────────────────────────────────────────┘
```

### Plan-and-Execute Pattern

For complex research tasks, a two-phase approach:

```
┌─────────────────────────────────────────────────────────────────┐
│  PHASE 1: PLANNING                                              │
│  - Decompose question into sub-tasks                            │
│  - Identify required tools and data sources                     │
│  - Create execution plan                                        │
├─────────────────────────────────────────────────────────────────┤
│  PHASE 2: EXECUTION                                             │
│  - Execute each sub-task (possibly with smaller/cheaper LLM)    │
│  - Collect results                                              │
│  - Synthesize final answer                                      │
└─────────────────────────────────────────────────────────────────┘
```

### Recommended: Hybrid Approach

For ABAP codebase research, combine both:
1. **Planning phase**: LLM creates investigation plan
2. **Execution phase**: ReAct loop executes each step
3. **Synthesis phase**: LLM summarizes findings into report

---

## Part 2: Existing Infrastructure Analysis

### Package: $ZADT_VSP (WebSocket Services)

| Class | Purpose | Agent Use |
|-------|---------|-----------|
| `ZCL_VSP_APC_HANDLER` | WebSocket handler | Real-time communication |
| `ZCL_VSP_RFC_SERVICE` | RFC execution | Call FMs dynamically |
| `ZCL_VSP_DEBUG_SERVICE` | ABAP debugging | Step through code |
| `ZCL_VSP_GIT_SERVICE` | abapGit integration | Export/introspect objects |
| `ZCL_VSP_REPORT_SERVICE` | Report execution | Run programs, get output |

### Package: $ZXRAY / $ZRAY_* (Code Analysis)

| Class | Purpose | Agent Use |
|-------|---------|-----------|
| `ZCL_XRAY_GRAPH` | Call graph traversal | Where-used, callees |
| `ZCL_XRAY_NODE` | Node representation | Object metadata |
| `ZCL_XRAY_EDGE` | Edge representation | Relationships |
| `ZCL_RAY_00_DESCRIPTOR` | Object descriptor | Type/name resolution |

**Key Methods in ZCL_XRAY_GRAPH:**
- `BUILD_DOWN()` - Find what this object calls (callees)
- `BUILD_UP()` - Find what calls this object (callers/where-used)
- `STARTING_PACKAGE()` - Get all objects in a package
- `DETECT()` - Resolve object type (CLAS, FUNC, PROG, etc.)

### Package: $ZGIT_DEV (abapGit)

| Feature | Classes | Agent Use |
|---------|---------|-----------|
| Object serialization | `ZCL_ABAPGIT_OBJECTS_*` | Export source code |
| File formats | `ZCL_ABAPGIT_FILE_*` | Read/write files |
| Package traversal | `ZCL_ABAPGIT_PACKAGE` | List package contents |
| Object types | 158 supported types | Full introspection |

### MCP Tools Available (a4h-abap-adt)

| Tool | Purpose | Agent Use |
|------|---------|-----------|
| `GetSource` | Read ABAP source | Code analysis |
| `GetCallersOf` | Where-used | Impact analysis |
| `GetCalleesOf` | What it calls | Dependency analysis |
| `GetCDSDependencies` | CDS view deps | Data model analysis |
| `GetTableContents` | Read table data | Data investigation |
| `RunQuery` | Execute SQL | Data analysis |
| `SearchObject` | Find objects | Discovery |
| `GrepPackages` | Search in code | Pattern finding |
| `FindReferences` | Symbol references | Code navigation |
| `FindDefinition` | Go to definition | Code navigation |

---

## Part 3: Agent Tools Design

### Tool Categories

```
┌─────────────────────────────────────────────────────────────────┐
│                    RESEARCH AGENT TOOLS                         │
├─────────────────────────────────────────────────────────────────┤
│ DISCOVERY                                                        │
│   search_object      - Find objects by name pattern             │
│   search_code        - Grep for patterns in packages            │
│   list_package       - List all objects in package              │
│                                                                  │
│ NAVIGATION                                                       │
│   get_source         - Read source code                         │
│   get_definition     - Jump to symbol definition                │
│   get_references     - Find all references to symbol            │
│                                                                  │
│ ANALYSIS                                                         │
│   get_callers        - Who calls this? (where-used)             │
│   get_callees        - What does this call?                     │
│   get_cds_deps       - CDS view dependencies                    │
│   get_table_struct   - Table/structure definition               │
│   analyze_call_graph - Full graph analysis                      │
│                                                                  │
│ DATA                                                             │
│   query_table        - Read table contents                      │
│   run_sql            - Execute ABAP SQL                         │
│   count_records      - Get row counts                           │
│                                                                  │
│ REPORTING                                                        │
│   create_doc         - Generate markdown documentation          │
│   save_artifact      - Save file to output                      │
│   update_finding     - Add to findings list                     │
└─────────────────────────────────────────────────────────────────┘
```

### Tool Interface

```abap
INTERFACE zif_agent_tool PUBLIC.

  TYPES: BEGIN OF ts_tool_def,
           name        TYPE string,
           description TYPE string,
           category    TYPE string,  " discovery|navigation|analysis|data|reporting
           parameters  TYPE zif_llm_00_tool=>tt_tool_params,
         END OF ts_tool_def.

  METHODS get_definition
    RETURNING VALUE(rs_) TYPE ts_tool_def.

  METHODS execute
    IMPORTING iv_arguments TYPE string
              io_context   TYPE REF TO zif_agent_context
    RETURNING VALUE(rv_)   TYPE string
    RAISING   zcx_agent_error.

ENDINTERFACE.
```

---

## Part 4: Agent Context & State

### Research Context

```abap
INTERFACE zif_agent_context PUBLIC.

  " Current investigation state
  TYPES: BEGIN OF ts_finding,
           id          TYPE sysuuid_c32,
           timestamp   TYPE timestampl,
           category    TYPE string,
           title       TYPE string,
           description TYPE string,
           source      TYPE string,  " Tool/method that found it
           severity    TYPE string,  " info|warning|important
           metadata    TYPE string,  " JSON
         END OF ts_finding,
         tt_findings TYPE STANDARD TABLE OF ts_finding WITH KEY id.

  TYPES: BEGIN OF ts_artifact,
           id       TYPE sysuuid_c32,
           name     TYPE string,
           type     TYPE string,  " markdown|json|abap|csv
           content  TYPE string,
         END OF ts_artifact,
         tt_artifacts TYPE STANDARD TABLE OF ts_artifact WITH KEY id.

  " State management
  METHODS get_question    RETURNING VALUE(rv_) TYPE string.
  METHODS get_plan        RETURNING VALUE(rv_) TYPE string.
  METHODS set_plan        IMPORTING iv_ TYPE string.

  " Findings
  METHODS add_finding     IMPORTING is_ TYPE ts_finding.
  METHODS get_findings    RETURNING VALUE(rt_) TYPE tt_findings.

  " Artifacts (generated docs)
  METHODS add_artifact    IMPORTING is_ TYPE ts_artifact.
  METHODS get_artifacts   RETURNING VALUE(rt_) TYPE tt_artifacts.

  " Scope control
  METHODS get_packages    RETURNING VALUE(rt_) TYPE string_table.
  METHODS is_in_scope     IMPORTING iv_package TYPE devclass
                          RETURNING VALUE(rv_) TYPE abap_bool.

  " History (for context window)
  METHODS add_observation IMPORTING iv_tool TYPE string iv_result TYPE string.
  METHODS get_history     RETURNING VALUE(rv_) TYPE string.

ENDINTERFACE.
```

---

## Part 5: Agent Implementation

### Main Agent Class

```abap
CLASS zcl_research_agent DEFINITION PUBLIC FINAL.

  PUBLIC SECTION.
    CLASS-METHODS new
      IMPORTING io_llm      TYPE REF TO zif_llm_00_llm_lazy
                io_trace    TYPE REF TO zif_llm_00_trace OPTIONAL
                it_packages TYPE string_table OPTIONAL  " Scope
      RETURNING VALUE(ro_)  TYPE REF TO zcl_research_agent.

    " Main entry point
    METHODS investigate
      IMPORTING iv_question       TYPE string
                iv_max_iterations TYPE i DEFAULT 20
      RETURNING VALUE(rs_)        TYPE ts_result.

    TYPES: BEGIN OF ts_result,
             success   TYPE abap_bool,
             answer    TYPE string,
             findings  TYPE zif_agent_context=>tt_findings,
             artifacts TYPE zif_agent_context=>tt_artifacts,
             iterations TYPE i,
             tool_calls TYPE i,
           END OF ts_result.

  PRIVATE SECTION.
    DATA mo_llm      TYPE REF TO zif_llm_00_llm_lazy.
    DATA mo_trace    TYPE REF TO zif_llm_00_trace.
    DATA mo_registry TYPE REF TO zcl_llm_00_tool_registry.
    DATA mo_context  TYPE REF TO zif_agent_context.

    METHODS run_planning_phase
      IMPORTING iv_question TYPE string
      RETURNING VALUE(rv_)  TYPE string.

    METHODS run_execution_phase
      IMPORTING iv_plan           TYPE string
                iv_max_iterations TYPE i
      RETURNING VALUE(rv_)        TYPE abap_bool.

    METHODS run_synthesis_phase
      RETURNING VALUE(rv_) TYPE string.

    METHODS register_tools.

ENDCLASS.
```

### Agent Loop (ReAct Style)

```abap
METHOD run_execution_phase.
  DATA(lv_iteration) = 0.

  WHILE lv_iteration < iv_max_iterations.
    lv_iteration = lv_iteration + 1.

    " Build prompt with plan + history + available tools
    DATA(lv_prompt) = build_execution_prompt( iv_plan ).

    " Call LLM
    DATA(lo_response) = mo_llm->q( build_payload( lv_prompt ) ).
    DATA(lv_response) = lo_response->v( ).

    " Parse response for tool calls
    DATA(lt_tool_calls) = parse_tool_calls( lv_response ).

    IF lt_tool_calls IS INITIAL.
      " No more tool calls - agent is done
      rv_ = abap_true.
      RETURN.
    ENDIF.

    " Execute each tool call
    LOOP AT lt_tool_calls INTO DATA(ls_call).
      DATA(ls_result) = mo_registry->invoke(
        iv_name      = ls_call-name
        iv_arguments = ls_call-arguments
      ).

      " Add to context history
      mo_context->add_observation(
        iv_tool   = ls_call-name
        iv_result = COND #( WHEN ls_result-success
                            THEN ls_result-output
                            ELSE |ERROR: { ls_result-error }| )
      ).
    ENDLOOP.
  ENDWHILE.

  " Max iterations reached
  rv_ = abap_false.
ENDMETHOD.
```

---

## Part 6: Specific Tool Implementations

### Tool: get_callers (Where-Used)

```abap
CLASS zcl_agent_tool_callers DEFINITION INHERITING FROM zcl_llm_00_tool_custom.
  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.
ENDCLASS.

CLASS zcl_agent_tool_callers IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_callers'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Find all callers of an object (where-used analysis). ' &&
          'Input: object name like "ZCL_MY_CLASS" or "ZCL_MY_CLASS=>METHOD_NAME" or "Z_MY_FM". ' &&
          'Returns list of objects that call the specified object.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'object'
               iv_desc = 'Object name: class, method (CLASS=>METHOD), function module, or program' ).
    add_param( iv_name = 'max_depth'
               iv_type = 'integer'
               iv_desc = 'Maximum traversal depth (default: 3)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA(lv_object) = get_arg( 'object' ).
    DATA(lv_depth)  = get_arg_int( 'max_depth' ).
    IF lv_depth = 0. lv_depth = 3. ENDIF.

    " Use existing XRAY infrastructure
    DATA(lo_graph) = zcl_xray_graph=>new(
      iv_level_limit = lv_depth
    ).

    " Build starting edge
    DATA(lt_start) = VALUE zcl_xray_graph=>tt_edge(
      ( from = lv_object to = ',' )
    ).

    " Traverse UP (callers)
    DATA(lt_edges) = lo_graph->build_up( lt_start ).

    " Format result
    DATA lt_callers TYPE string_table.
    LOOP AT lt_edges INTO DATA(ls_edge) WHERE to IS NOT INITIAL AND to <> ','.
      APPEND |{ ls_edge-to } → { ls_edge-from }| TO lt_callers.
    ENDLOOP.

    IF lt_callers IS INITIAL.
      rv_ = |No callers found for { lv_object }|.
    ELSE.
      rv_ = |Found { lines( lt_callers ) } callers:\n| &&
            concat_lines_of( table = lt_callers sep = |\n| ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
```

### Tool: analyze_call_graph

```abap
CLASS zcl_agent_tool_call_graph DEFINITION INHERITING FROM zcl_llm_00_tool_custom.
  " ... similar pattern ...

  METHOD execute.
    DATA(lv_object)    = get_arg( 'object' ).
    DATA(lv_direction) = get_arg( 'direction' ).  " up|down|both
    DATA(lv_depth)     = get_arg_int( 'max_depth' ).

    " Use MCP tool directly
    DATA(lv_result) = COND string(
      WHEN lv_direction = 'up'
      THEN mcp_get_callers_of( lv_object )
      WHEN lv_direction = 'down'
      THEN mcp_get_callees_of( lv_object )
      ELSE mcp_analyze_call_graph( lv_object )
    ).

    rv_ = lv_result.
  ENDMETHOD.

ENDCLASS.
```

### Tool: create_doc (Generate Markdown)

```abap
CLASS zcl_agent_tool_create_doc DEFINITION INHERITING FROM zcl_llm_00_tool_custom.

  METHOD execute.
    DATA(lv_title)   = get_arg( 'title' ).
    DATA(lv_content) = get_arg( 'content' ).
    DATA(lv_type)    = get_arg( 'type' ).  " finding|summary|analysis

    " Get context to access findings
    DATA(lo_ctx) = get_context( ).

    " Build markdown document
    DATA(lv_doc) = |# { lv_title }\n\n|.
    lv_doc = lv_doc && |**Generated:** { sy-datum DATE = ISO }\n\n|.
    lv_doc = lv_doc && |---\n\n|.
    lv_doc = lv_doc && lv_content.

    " If summary, append findings
    IF lv_type = 'summary'.
      lv_doc = lv_doc && |\n\n## Findings\n\n|.
      LOOP AT lo_ctx->get_findings( ) INTO DATA(ls_finding).
        lv_doc = lv_doc && |### { ls_finding-title }\n\n|.
        lv_doc = lv_doc && |{ ls_finding-description }\n\n|.
      ENDLOOP.
    ENDIF.

    " Save artifact
    lo_ctx->add_artifact( VALUE #(
      id      = cl_system_uuid=>create_uuid_c32_static( )
      name    = lv_title
      type    = 'markdown'
      content = lv_doc
    ) ).

    rv_ = |Document "{ lv_title }" created ({ strlen( lv_doc ) } chars)|.
  ENDMETHOD.

ENDCLASS.
```

---

## Part 7: System Prompt Template

```markdown
You are an ABAP Research Agent specialized in investigating SAP codebases.

## Your Capabilities
You can explore ABAP systems using these tools:
- **Discovery**: search_object, search_code, list_package
- **Navigation**: get_source, get_definition, get_references
- **Analysis**: get_callers, get_callees, get_cds_deps, analyze_call_graph
- **Data**: query_table, run_sql, count_records
- **Reporting**: create_doc, save_artifact, update_finding

## Current Investigation
**Question:** {question}
**Scope:** Packages {packages}

## Your Plan
{plan}

## Investigation History
{history}

## Instructions
1. Follow your plan step by step
2. Use tools to gather information
3. Record important findings using `update_finding`
4. When investigation is complete, create a summary document using `create_doc`
5. Be thorough but efficient - don't make redundant tool calls

## Response Format
Think through what you need to do next, then call the appropriate tool.
If investigation is complete, respond with your final synthesis.
```

---

## Part 8: Example Usage

### Demo Report: ZLLM_AGENT_DEMO

```abap
REPORT zllm_agent_demo.

PARAMETERS: p_env    TYPE zllm_00_bin-name DEFAULT '.env' LOWER CASE.
PARAMETERS: p_quest  TYPE char255 DEFAULT 'What are the main dependencies of package $ZLLM_00?' LOWER CASE.
SELECT-OPTIONS: s_pack FOR tadir-devclass DEFAULT '$ZLLM*'.

START-OF-SELECTION.

  " 1. Create LLM
  DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file(
    zcl_llm_00_file_bin=>new( iv_bin = 'ZLLM' iv_name = p_env )
  ).

  " 2. Create trace
  DATA(lo_trace) = zcl_llm_00_trace=>new( iv_level = 2 iv_console = abap_true ).

  " 3. Collect packages from selection
  DATA(lt_packages) = VALUE string_table( FOR ls_ IN s_pack[] ( CONV #( ls_-low ) ) ).

  " 4. Create agent
  DATA(lo_agent) = zcl_research_agent=>new(
    io_llm      = lo_llm
    io_trace    = lo_trace
    it_packages = lt_packages
  ).

  " 5. Run investigation
  DATA(ls_result) = lo_agent->investigate(
    iv_question       = CONV #( p_quest )
    iv_max_iterations = 20
  ).

  " 6. Display results
  cl_demo_output=>begin_section( 'Investigation Result' ).
  cl_demo_output=>write_text( |Success: { ls_result-success }| ).
  cl_demo_output=>write_text( |Iterations: { ls_result-iterations }| ).
  cl_demo_output=>write_text( |Tool Calls: { ls_result-tool_calls }| ).
  cl_demo_output=>line( ).

  cl_demo_output=>begin_section( 'Answer' ).
  cl_demo_output=>write_text( ls_result-answer ).
  cl_demo_output=>end_section( ).

  " 7. Display artifacts
  cl_demo_output=>begin_section( 'Generated Documents' ).
  LOOP AT ls_result-artifacts INTO DATA(ls_artifact).
    cl_demo_output=>write_text( |--- { ls_artifact-name } ---| ).
    cl_demo_output=>write_text( ls_artifact-content ).
  ENDLOOP.
  cl_demo_output=>end_section( ).

  cl_demo_output=>display( ).
```

---

## Part 9: Implementation Phases

### Phase 1: Core Infrastructure
```
- [ ] Create package $ZLLM_AGENT
- [ ] Create ZIF_AGENT_CONTEXT interface
- [ ] Create ZCL_AGENT_CONTEXT implementation
- [ ] Create ZIF_AGENT_TOOL interface (extends ZIF_LLM_00_TOOL)
```

### Phase 2: Discovery & Navigation Tools
```
- [ ] ZCL_AGENT_TOOL_SEARCH_OBJECT
- [ ] ZCL_AGENT_TOOL_SEARCH_CODE
- [ ] ZCL_AGENT_TOOL_LIST_PACKAGE
- [ ] ZCL_AGENT_TOOL_GET_SOURCE
- [ ] ZCL_AGENT_TOOL_GET_DEFINITION
- [ ] ZCL_AGENT_TOOL_GET_REFERENCES
```

### Phase 3: Analysis Tools
```
- [ ] ZCL_AGENT_TOOL_GET_CALLERS (integrates XRAY)
- [ ] ZCL_AGENT_TOOL_GET_CALLEES (integrates XRAY)
- [ ] ZCL_AGENT_TOOL_GET_CDS_DEPS
- [ ] ZCL_AGENT_TOOL_ANALYZE_CALL_GRAPH
- [ ] ZCL_AGENT_TOOL_GET_TABLE_STRUCT
```

### Phase 4: Data Tools
```
- [ ] ZCL_AGENT_TOOL_QUERY_TABLE
- [ ] ZCL_AGENT_TOOL_RUN_SQL
- [ ] ZCL_AGENT_TOOL_COUNT_RECORDS
```

### Phase 5: Reporting Tools
```
- [ ] ZCL_AGENT_TOOL_CREATE_DOC
- [ ] ZCL_AGENT_TOOL_SAVE_ARTIFACT
- [ ] ZCL_AGENT_TOOL_UPDATE_FINDING
```

### Phase 6: Agent Core
```
- [ ] ZCL_RESEARCH_AGENT (main orchestrator)
- [ ] Planning prompt templates
- [ ] Execution prompt templates
- [ ] Synthesis prompt templates
```

### Phase 7: Demo & Testing
```
- [ ] ZLLM_AGENT_DEMO report
- [ ] Unit tests for each tool
- [ ] Integration test scenarios
```

---

## Part 10: Integration with Existing Tools

### Using MCP Tools via Wrapper

The a4h-abap-adt MCP server provides ready-made tools. Wrap them:

```abap
CLASS zcl_agent_tool_mcp_wrapper DEFINITION ABSTRACT.
  PROTECTED SECTION.
    " Call MCP tool via internal API or HTTP
    METHODS call_mcp_tool
      IMPORTING iv_tool_name TYPE string
                iv_params    TYPE string  " JSON
      RETURNING VALUE(rv_)   TYPE string.
ENDCLASS.
```

### Using XRAY Graph Directly

```abap
" Example: Find all objects in package that call external FMs
DATA(lo_graph) = zcl_xray_graph=>new(
  itr_pa_filter = VALUE #( ( sign = 'I' option = 'EQ' low = '$ZLLM_00' ) )
  itr_fm_filter = VALUE #( ( sign = 'E' option = 'CP' low = 'Z*' ) )  " Exclude Z* FMs
  iv_level_limit = 5
).

DATA(lt_start) = zcl_xray_graph=>starting_package( '$ZLLM_00' ).
DATA(lt_edges) = lo_graph->build_down( lt_start ).
```

### Using abapGit for Export

```abap
" Export package to files using abapGit serializers
DATA(lo_repo) = zcl_abapgit_repo=>new( ... ).
DATA(lt_files) = lo_repo->get_files_local( ).
```

---

## Summary

| Component | Purpose | Status |
|-----------|---------|--------|
| Agent Core | Orchestrates investigation | To implement |
| Context | Manages state, findings, artifacts | To implement |
| Discovery Tools | Find objects, search code | Wrapper over MCP |
| Navigation Tools | Read source, definitions | Wrapper over MCP |
| Analysis Tools | Call graphs, dependencies | Integrates XRAY |
| Data Tools | Query tables, run SQL | Wrapper over MCP |
| Reporting Tools | Generate markdown docs | New implementation |

**Key Reuse:**
- `ZCL_XRAY_GRAPH` - Call graph traversal
- `ZCL_LLM_00_TOOL_CUSTOM` - Tool base class
- `ZCL_LLM_00_EXECUTOR` - Agent loop pattern
- MCP tools (a4h-abap-adt) - ADT operations
- abapGit classes - Object introspection

---

## Sources

- [ReAct Prompting Guide](https://www.promptingguide.ai/techniques/react)
- [IBM - What is a ReAct Agent?](https://www.ibm.com/think/topics/react-agent)
- [Plan-and-Execute Agents - LangChain](https://blog.langchain.com/planning-agents/)
- [ReAct vs Plan-and-Execute Comparison](https://dev.to/jamesli/react-vs-plan-and-execute-a-practical-comparison-of-llm-agent-patterns-4gh9)
