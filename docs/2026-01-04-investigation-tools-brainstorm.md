# Investigation Tools Brainstorm

**Date:** 2026-01-04
**Status:** DRAFT - Ideas for future ZLLM agent tools

---

## Current Tools (12)

| Tool | Category | Purpose |
|------|----------|---------|
| `search_object` | Discovery | Find objects by pattern |
| `get_source` | Discovery | Read source code |
| `get_callers` | Analysis | Where-used (up) |
| `get_callees` | Analysis | Dependencies (down) |
| `get_table` | Dictionary | Table/structure definition |
| `query_table` | Dictionary | SELECT data |
| `get_cds` | Dictionary | CDS source & dependencies |
| `grep_source` | Search | Cross-package pattern search |
| `read_buffer` | Buffer | Chunked reading |
| `search_buffer` | Buffer | Search in buffered content |
| `add_finding` | Reporting | Record discoveries |
| `create_doc` | Reporting | Generate markdown |

---

## Proposed New Tools

### Category: BRF+ (Business Rules)

| Tool | Purpose | Implementation |
|------|---------|----------------|
| `get_brf_applications` | List BRF+ applications in package | FDT_GET_APPLICATION_LIST |
| `get_brf_function` | Get function details & signature | FDT_GET_FUNCTION |
| `get_brf_ruleset` | Get ruleset structure & rules | FDT_GET_RULESET |
| `get_brf_decision_table` | Read decision table content | FDT_GET_DECISION_TABLE |
| `get_brf_expression` | Get expression definition | FDT_GET_EXPRESSION |
| `trace_brf_decision` | Simulate/trace rule execution | FDT_TRACE_* |

**Use Cases:**
- "What business rules apply to pricing?"
- "How is discount calculated in BRF+?"
- "Show me the decision table for credit check"

---

### Category: CDS / Data Modeling

| Tool | Purpose | Implementation |
|------|---------|----------------|
| `get_cds_annotations` | Read all CDS annotations | DDDDLSRC + parsing |
| `get_cds_associations` | List associations/compositions | DDLDEPENDENCY |
| `get_cds_hierarchy` | Full dependency tree (recursive) | Recursive DDLDEPENDENCY |
| `get_cds_fields` | Field list with types & annotations | CDS metadata |
| `get_entity_graph` | E-R style relationship data | Cross-reference analysis |
| `get_view_stack` | CDS view layering (I_ → C_ → Z_) | Name pattern + deps |

**Use Cases:**
- "What annotations does this CDS view have?"
- "Show the full data model for Sales Order"
- "What's the view stack from VBAK to the Fiori app?"

---

### Category: Documentation / Help

| Tool | Purpose | Implementation |
|------|---------|----------------|
| `get_spro_help` | IMG node documentation | TCONN + DOKH/DOKT |
| `get_transaction_help` | Transaction F1 help | TSTC + DOKH/DOKT |
| `get_function_doc` | FM documentation | TFTIT + long text |
| `get_class_doc` | ABAP Doc for class/method | SEO_CLASS_INFO + DOKH |
| `get_table_doc` | Table/field descriptions | DD02T, DD03T, DD04T |
| `get_bapi_doc` | BAPI documentation | SWO1 metadata |
| `get_data_element_doc` | Data element F4 help texts | DD04T, DTEL long text |

**Use Cases:**
- "What does this SPRO node configure?"
- "Show documentation for BAPI_SALESORDER_CREATEFROMDAT2"
- "What are the field descriptions for VBAK?"

---

### Category: Configuration / Customizing

| Tool | Purpose | Implementation |
|------|---------|----------------|
| `get_spro_node` | IMG activity details | CUS_IMGACH, CUS_ACTH |
| `get_customizing_tables` | Tables linked to IMG node | CUS_IMGACT |
| `get_config_values` | Read customizing data | Dynamic SELECT on config tables |
| `get_number_range` | Number range object definition | NRIV, TNRO |
| `get_feature` | HR feature definition | T549A, T549D |

**Use Cases:**
- "What tables does this SPRO node update?"
- "Show current pricing procedure configuration"
- "What's the number range for sales orders?"

---

### Category: Enhancement Analysis

| Tool | Purpose | Implementation |
|------|---------|----------------|
| `get_enhancement_spots` | Enhancement spot implementations | ENHOBJ, ENH_SPOT_READ |
| `get_badi_implementations` | BAdI implementations | SXC_EXIT_HANDLER |
| `get_user_exits` | Classic user exits | MODSAP, MODSAPT |
| `get_implicit_enhancements` | Implicit enhancement points | ENH_GET_EPOINTS |
| `get_modifications` | SAP modifications (SMOD) | TADIR object analysis |

**Use Cases:**
- "What enhancements exist for sales order creation?"
- "Show all BAdI implementations in this package"
- "Are there any user exits for delivery processing?"

---

### Category: Message & Text

| Tool | Purpose | Implementation |
|------|---------|----------------|
| `get_messages` | Message class texts (SE91) | T100 |
| `get_domain_values` | Domain fixed values | DD07T |
| `get_text_pool` | Program text elements | READ TEXTPOOL |
| `get_oo_texts` | Class/method descriptions | SEOCOMPODF |
| `get_search_help` | Search help definition | DD30T, DD32T |

**Use Cases:**
- "What messages can this program raise?"
- "What are the valid values for ORDER_TYPE domain?"
- "Show selection screen texts for this report"

---

### Category: Runtime & History

| Tool | Purpose | Implementation |
|------|---------|----------------|
| `get_runtime_errors` | Recent dumps for object/user | SNAP |
| `get_change_history` | Object change log | VRSD, VRSO |
| `get_transport_history` | Transport log for object | E070, E071 |
| `get_usage_statistics` | How often code is executed | SWNC* tables |
| `get_code_coverage` | Unit test coverage data | SCOV_* |

**Use Cases:**
- "Has this class caused any dumps recently?"
- "Who changed this program and when?"
- "What transports moved this object to production?"

---

### Category: Cross-References (Enhanced)

| Tool | Purpose | Implementation |
|------|---------|----------------|
| `get_include_hierarchy` | Full include tree | D010INC recursive |
| `get_dynpro_flow` | Screen flow logic | D020S, D021S |
| `get_auth_checks` | Authority checks in code | Cross-ref + parsing |
| `get_db_operations` | SELECT/UPDATE/DELETE analysis | Code parsing |
| `get_rfc_calls` | RFC destinations used | Cross-ref CALL FUNCTION DEST |

**Use Cases:**
- "What includes does this program use?"
- "What authority objects does this code check?"
- "What database tables does this function modify?"

---

### Category: Integration Analysis

| Tool | Purpose | Implementation |
|------|---------|----------------|
| `get_idoc_structure` | IDoc type segments & fields | EDISEGMENT |
| `get_rfc_interface` | RFC-enabled FM details | TFDIR + parameters |
| `get_proxy_details` | Enterprise Services/SPROXY | SPRX* tables |
| `get_odata_service` | OData service metadata | /IWBEP/I_SBD_GA |
| `get_api_hub_service` | SAP API Business Hub info | If available |

**Use Cases:**
- "What's the structure of ORDERS05 IDoc?"
- "What RFC functions are available for material master?"
- "Show the OData service definition for this app"

---

## Implementation Priority

### Phase 1: Quick Wins (1-2 days each)

| Tool | Effort | Value | Direct ABAP |
|------|--------|-------|-------------|
| `get_messages` | 2h | High | SELECT T100 |
| `get_domain_values` | 2h | High | SELECT DD07T |
| `get_table_doc` | 2h | High | SELECT DD02T/DD03T |
| `get_change_history` | 3h | Medium | SELECT VRSD |
| `get_enhancement_spots` | 4h | High | ENHOBJ query |

### Phase 2: Medium Effort (3-5 days each)

| Tool | Effort | Value |
|------|--------|-------|
| `get_badi_implementations` | 1d | High |
| `get_spro_help` | 1d | Medium |
| `get_cds_annotations` | 1d | High |
| `get_brf_applications` | 1d | Medium |
| `get_include_hierarchy` | 4h | Medium |

### Phase 3: Complex (1 week+)

| Tool | Effort | Value |
|------|--------|-------|
| `get_entity_graph` | 1w | High |
| `trace_brf_decision` | 1w | Medium |
| `get_odata_service` | 1w | Medium |

---

## Tool Design Patterns

### Pattern 1: Simple Table Read

```abap
METHOD invoke.
  " Parse input
  DATA(lv_name) = get_param( 'name' ).

  " Query
  SELECT * FROM dd07t
    WHERE domname = @lv_name AND ddlanguage = 'E'
    INTO TABLE @DATA(lt_values).

  " Format output
  rv_output = format_as_table( lt_values ).
ENDMETHOD.
```

### Pattern 2: Recursive Analysis

```abap
METHOD get_include_hierarchy.
  " Start with root
  APPEND iv_program TO mt_visited.

  " Get direct includes
  SELECT include FROM d010inc WHERE master = @iv_program
    INTO TABLE @DATA(lt_includes).

  " Recurse
  LOOP AT lt_includes INTO DATA(lv_inc).
    IF NOT line_exists( mt_visited[ table_line = lv_inc ] ).
      get_include_hierarchy( lv_inc ).
    ENDIF.
  ENDLOOP.
ENDMETHOD.
```

### Pattern 3: Cross-Reference with Context

```abap
METHOD get_auth_checks.
  " Get source
  DATA(lv_source) = get_source( iv_object ).

  " Find AUTHORITY-CHECK patterns
  FIND ALL OCCURRENCES OF REGEX
    'AUTHORITY-CHECK\s+OBJECT\s+''(\w+)'''
    IN lv_source
    RESULTS DATA(lt_matches).

  " Extract and enrich with object descriptions
  LOOP AT lt_matches...
ENDMETHOD.
```

---

## Integration with Buffer System

Large results from new tools automatically use the buffer:

```
Agent: get_cds_hierarchy("I_SALESORDER")
Tool:  [Returns 50KB of CDS dependency tree]
Executor: [Auto-truncates to 12KB, stores full in BUF_003]
Agent: search_buffer("BUF_003", "VBAK")
Tool:  [Returns matching lines with context]
```

---

## Questions for Discussion

1. **BRF+ Priority**: How important is BRF+ for investigations? It's complex to implement.

2. **SPRO Documentation**: Should we try to extract IMG help texts? Format varies widely.

3. **Enhancement Analysis**: Focus on BAdI/BADI2 or also support classic exits?

4. **CDS Depth**: Current `get_cds` shows direct deps. Need recursive?

5. **Authorization**: Should tools check user authorization before exposing config data?

---

## Next Steps

1. [ ] Prioritize tools based on investigation scenarios
2. [ ] Implement Phase 1 quick wins
3. [ ] Test with real investigation questions
4. [ ] Iterate based on agent effectiveness

---

*Brainstorm document for ZLLM investigation capabilities*
