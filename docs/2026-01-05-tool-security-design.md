# Tool Security & Dynamic Discovery

**Date:** 2026-01-05
**Status:** DESIGN

---

## Current State

```abap
" Static registration in research agent
mo_registry->register( NEW zcl_llm_00_agent_t_search( ) ).
mo_registry->register( NEW zcl_llm_00_agent_t_source( ) ).

" Dynamic registration (already exists!)
mo_registry->register_fm( 'Z_MY_FUNCTION' ).
mo_registry->register_method( iv_class = 'ZCL_MY_CLASS' iv_method = 'DO_SOMETHING' ).
```

**Problem:** No security - any FM/class can be registered!

---

## Proposed: Tool Config with Greenlist

### Configuration Structure

```abap
TYPES: BEGIN OF ts_tool_config,
         " Static tools (always available)
         enable_search      TYPE abap_bool VALUE abap_true,
         enable_source      TYPE abap_bool VALUE abap_true,
         enable_callers     TYPE abap_bool VALUE abap_true,
         enable_table       TYPE abap_bool VALUE abap_true,
         enable_query       TYPE abap_bool VALUE abap_true,
         enable_grep        TYPE abap_bool VALUE abap_true,
         enable_buffer      TYPE abap_bool VALUE abap_true,
         enable_findings    TYPE abap_bool VALUE abap_true,
         enable_doc         TYPE abap_bool VALUE abap_true,
         enable_messages    TYPE abap_bool VALUE abap_true,
         enable_domain      TYPE abap_bool VALUE abap_true,
         enable_badi        TYPE abap_bool VALUE abap_true,
         enable_pricing     TYPE abap_bool VALUE abap_true,

         " Dynamic tool discovery
         allow_fm_discovery    TYPE abap_bool VALUE abap_false,
         allow_class_discovery TYPE abap_bool VALUE abap_false,

         " Greenlist patterns (ZCL_LLM_00_LIST format)
         fm_greenlist    TYPE string,  " 'ZSCR*;ZCOL*;!*_ADMIN*'
         class_greenlist TYPE string,  " 'ZCL_MY_*;!ZCL_*_SEC*'

         " Tool execution limits
         max_tool_calls  TYPE i VALUE 100,
         max_query_rows  TYPE i VALUE 1000,
       END OF ts_tool_config.
```

### Usage with Greenlist

```abap
" Create config
DATA(ls_config) = VALUE ts_tool_config(
  " Enable static tools
  enable_search  = abap_true
  enable_source  = abap_true
  enable_callers = abap_true

  " Allow FM discovery with greenlist
  allow_fm_discovery = abap_true
  fm_greenlist = 'ZSCR_*;ZCOL_*;Z_TAX_*;!*_DELETE*;!*_ADMIN*'

  " Allow class method discovery
  allow_class_discovery = abap_true
  class_greenlist = 'ZCL_TAX_*;ZCL_VERTEX_*;!*_TEST*'
).

" Create agent with config
DATA(lo_agent) = zcl_llm_00_research_agent=>new(
  io_llm    = lo_llm
  is_config = ls_config
).
```

---

## Tool Discovery Mechanisms

### 1. Agent Requests Tool (Dynamic)

The LLM can request to use a tool that's not pre-registered:

```
LLM: I need to call function ZSCR_GET_TAX_RATE to get the tax rate.
     call_tool("ZSCR_GET_TAX_RATE", {"country": "US"})

Agent: Check greenlist → ZSCR_* matches → register_fm → invoke
```

### 2. Pre-Discovery (Search and Register)

Agent searches for matching FMs/classes at startup:

```abap
" In register_tools
IF ms_config-allow_fm_discovery = abap_true AND ms_config-fm_greenlist IS NOT INITIAL.
  DATA(lo_list) = zcl_llm_00_list=>new_from_string( ms_config-fm_greenlist ).
  DATA(ltr_) = lo_list->ru( ).

  SELECT funcname FROM tfdir
    WHERE funcname IN @ltr_
    INTO TABLE @DATA(lt_fms).

  LOOP AT lt_fms INTO DATA(lv_fm).
    mo_registry->register_fm( lv_fm ).
  ENDLOOP.
ENDIF.
```

### 3. On-Demand Discovery

Only discover when LLM asks:

```abap
METHOD invoke.
  " First try existing tools
  DATA(lo_tool) = get_tool( iv_name ).

  IF lo_tool IS NOT BOUND AND ms_config-allow_fm_discovery = abap_true.
    " Check if it's an allowed FM
    IF is_fm_allowed( iv_name ).
      register_fm( iv_name ).
      lo_tool = get_tool( iv_name ).
    ENDIF.
  ENDIF.

  IF lo_tool IS NOT BOUND AND ms_config-allow_class_discovery = abap_true.
    " Check if it looks like CLASS=>METHOD
    parse_class_method( iv_name ).
    IF is_class_allowed( lv_class ) AND is_method_public( lv_class lv_method ).
      register_method( lv_class lv_method ).
      lo_tool = get_tool( iv_name ).
    ENDIF.
  ENDIF.

  IF lo_tool IS NOT BOUND.
    rs_-error = |Tool not found and not in greenlist: { iv_name }|.
    RETURN.
  ENDIF.

  rs_ = lo_tool->invoke( ... ).
ENDMETHOD.
```

---

## Security Checks

### FM Greenlist Check

```abap
METHOD is_fm_allowed.
  " Must have greenlist defined
  IF ms_config-fm_greenlist IS INITIAL.
    rv_ = abap_false.
    RETURN.
  ENDIF.

  " Check against greenlist
  DATA(lo_list) = zcl_llm_00_list=>new_from_string( ms_config-fm_greenlist ).
  DATA(ltr_) = lo_list->ru( ).

  DATA(lv_fm_upper) = to_upper( iv_fm ).
  rv_ = xsdbool( lv_fm_upper IN ltr_ ).

  " Additional safety: FM must exist
  IF rv_ = abap_true.
    SELECT SINGLE funcname FROM tfdir
      WHERE funcname = @lv_fm_upper
      INTO @DATA(lv_dummy).
    rv_ = xsdbool( sy-subrc = 0 ).
  ENDIF.
ENDMETHOD.
```

### Class/Method Greenlist Check

```abap
METHOD is_class_allowed.
  IF ms_config-class_greenlist IS INITIAL.
    rv_ = abap_false.
    RETURN.
  ENDIF.

  DATA(lo_list) = zcl_llm_00_list=>new_from_string( ms_config-class_greenlist ).
  DATA(ltr_) = lo_list->ru( ).

  DATA(lv_class_upper) = to_upper( iv_class ).
  rv_ = xsdbool( lv_class_upper IN ltr_ ).

  " Method must be PUBLIC
  IF rv_ = abap_true.
    rv_ = is_method_public( iv_class iv_method ).
  ENDIF.
ENDMETHOD.

METHOD is_method_public.
  SELECT SINGLE exposure FROM seocompo
    WHERE clsname = @iv_class
      AND cmpname = @iv_method
    INTO @DATA(lv_exposure).

  rv_ = xsdbool( sy-subrc = 0 AND lv_exposure = 2 ). " 2 = PUBLIC
ENDMETHOD.
```

---

## Safety Defaults

```abap
" No dynamic discovery by default
allow_fm_discovery    = abap_false
allow_class_discovery = abap_false

" Empty greenlist = nothing allowed dynamically
fm_greenlist    = ''
class_greenlist = ''

" Only static tools enabled by default
enable_search = abap_true
enable_source = abap_true
...
```

---

## Config Storage Options

### Option 1: In-Code Config

```abap
DATA(ls_config) = VALUE ts_tool_config( ... ).
```

### Option 2: Table-Based (ZLLM_00_TOOL_CFG)

```
CONFIG_ID  | KEY           | VALUE
RESEARCH   | FM_GREENLIST  | ZSCR*;ZCOL*
RESEARCH   | MAX_TOOLS     | 100
TAX_AGENT  | FM_GREENLIST  | Z_TAX_*;Z_VERTEX_*
```

### Option 3: Bin-Based (JSON)

```
bin: TOOL-CONFIG
name: research_agent.json
{
  "allow_fm_discovery": true,
  "fm_greenlist": "ZSCR*;ZCOL*",
  "class_greenlist": "ZCL_TAX_*"
}
```

---

## Implementation Plan

1. **Add ts_tool_config to ZIF_LLM_00_TOOL** or new interface
2. **Extend ZCL_LLM_00_TOOL_REGISTRY**:
   - Add `set_config( is_ TYPE ts_tool_config )`
   - Add `is_fm_allowed( iv_fm ) RETURNING rv_ TYPE abap_bool`
   - Add `is_class_allowed( iv_class iv_method ) RETURNING rv_ TYPE abap_bool`
   - Modify `invoke()` for on-demand discovery
3. **Extend ZCL_LLM_00_RESEARCH_AGENT**:
   - Accept config in constructor
   - Pass config to registry
4. **Create config loader** (optional):
   - `ZCL_LLM_00_TOOL_CONFIG=>load( 'RESEARCH' )`

---

## Native Tool Discovery (ZIF_LLM_00_TOOL implementers)

### Discovery Query

```abap
" Find all classes implementing ZIF_LLM_00_TOOL
SELECT clsname FROM seometarel
  WHERE refclsname = 'ZIF_LLM_00_TOOL'
    AND reltype = 1  " interface implementation
  INTO TABLE @DATA(lt_tool_classes).

" Filter by greenlist
DATA(lo_list) = zcl_llm_00_list=>new_from_string( ms_config-tool_greenlist ).
DATA(ltr_) = lo_list->ru( ).

LOOP AT lt_tool_classes INTO DATA(lv_class) WHERE table_line IN ltr_.
  " Instantiate and register
  TRY.
      CREATE OBJECT DATA(lo_tool) TYPE (lv_class).
      mo_registry->register( lo_tool ).
    CATCH cx_root.
  ENDTRY.
ENDLOOP.
```

### Config Extension

```abap
TYPES: BEGIN OF ts_tool_config,
         " ... existing fields ...

         " Native tool discovery (classes implementing ZIF_LLM_00_TOOL)
         allow_tool_discovery TYPE abap_bool VALUE abap_false,
         tool_greenlist       TYPE string,  " 'ZCL_LLM_00_AGENT_T_*;ZCL_MY_TOOL_*'

         " Dynamic FM/method discovery (unchanged)
         allow_fm_discovery    TYPE abap_bool VALUE abap_false,
         fm_greenlist          TYPE string,
         allow_class_discovery TYPE abap_bool VALUE abap_false,
         class_greenlist       TYPE string,
       END OF ts_tool_config.
```

### Three Types of Tools

| Type | Config | Example | Discovery |
|------|--------|---------|-----------|
| **Native** | `tool_greenlist` | `ZCL_LLM_00_AGENT_T_*` | SEOMETAREL → instantiate |
| **FM** | `fm_greenlist` | `ZSCR_*;Z_TAX_*` | TFDIR → wrap with ZCL_LLM_00_TOOL_FM |
| **Method** | `class_greenlist` | `ZCL_*=>GET_*` | SEOCOMPO → wrap with ZCL_LLM_00_TOOL_METHOD |

### Registry Extension

```abap
" Add to ZCL_LLM_00_TOOL_REGISTRY

METHODS register_tool_class
  IMPORTING iv_class TYPE seoclsname
  RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

METHODS discover_tools
  IMPORTING iv_pattern TYPE string  " 'ZCL_LLM_00_AGENT_T_*'
  RETURNING VALUE(rv_count) TYPE i.

METHOD register_tool_class.
  TRY.
      DATA lo_tool TYPE REF TO zif_llm_00_tool.
      CREATE OBJECT lo_tool TYPE (iv_class).
      register( lo_tool ).
    CATCH cx_root.
  ENDTRY.
  ro_ = me.
ENDMETHOD.

METHOD discover_tools.
  DATA(lo_list) = zcl_llm_00_list=>new_from_string( iv_pattern ).
  DATA(ltr_) = lo_list->ru( ).

  " Find implementers of ZIF_LLM_00_TOOL
  SELECT clsname FROM seometarel
    WHERE refclsname = 'ZIF_LLM_00_TOOL'
      AND reltype = 1
      AND clsname IN @ltr_
    INTO TABLE @DATA(lt_classes).

  LOOP AT lt_classes INTO DATA(lv_class).
    register_tool_class( lv_class ).
    rv_count = rv_count + 1.
  ENDLOOP.
ENDMETHOD.
```

### Usage Examples

```abap
" Discover all standard agent tools
mo_registry->discover_tools( 'ZCL_LLM_00_AGENT_T_*' ).

" Discover custom project tools
mo_registry->discover_tools( 'ZCL_MYTOOL_*;ZCL_PROJECT_TOOL_*' ).

" Discover with exclusions
mo_registry->discover_tools( 'ZCL_*_TOOL_*;!ZCL_*_TEST*;!ZCL_*_MOCK*' ).
```

### Full Config Example

```abap
DATA(ls_config) = VALUE ts_tool_config(
  " Auto-discover native tools
  allow_tool_discovery = abap_true
  tool_greenlist = 'ZCL_LLM_00_AGENT_T_*;ZCL_MYTOOL_*'

  " Also allow dynamic FM discovery
  allow_fm_discovery = abap_true
  fm_greenlist = 'Z_TAX_*;Z_VERTEX_*;!*_DELETE*'

  " No dynamic class/method discovery
  allow_class_discovery = abap_false
).
```

---

## Example Configs

### Minimal (No Dynamic Discovery)
```abap
VALUE ts_tool_config( ).  " All defaults
```

### Tax Investigation
```abap
VALUE ts_tool_config(
  allow_fm_discovery = abap_true
  fm_greenlist = 'Z*TAX*;Z*VERTEX*;BAPI_*;!*DELETE*;!*CHANGE*'
  allow_class_discovery = abap_true
  class_greenlist = 'ZCL_TAX_*;ZCL_VERTEX_*;CL_ABAP_*'
).
```

### Development/Testing (Careful!)
```abap
VALUE ts_tool_config(
  allow_fm_discovery = abap_true
  fm_greenlist = 'Z*;Y*;!*DELETE*;!*ADMIN*;!*SEC*'
  allow_class_discovery = abap_true
  class_greenlist = 'ZCL_*;YCL_*'
).
```

---

*Design for secure tool discovery and registration*
