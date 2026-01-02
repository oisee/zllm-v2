# ZLLM Custom Tool - Simple & Powerful Vision

**Date:** 2026-01-02
**Status:** PROPOSED

---

## Philosophy

> **Instance IS the state. No magic. Just ABAP.**

The simplest approach: tool state = instance variables. Registry holds instance → state persists across calls.

---

## Design: Abstract Base Class

```abap
CLASS zcl_llm_00_tool_custom DEFINITION ABSTRACT.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_tool.

  PROTECTED SECTION.
    " User implements these (simple!)
    METHODS get_name        ABSTRACT RETURNING VALUE(rv_) TYPE string.
    METHODS get_description ABSTRACT RETURNING VALUE(rv_) TYPE string.
    METHODS define_params   ABSTRACT.  " Call add_param() here
    METHODS execute         ABSTRACT RETURNING VALUE(rv_) TYPE string.

    " Helpers provided by base class
    METHODS add_param
      IMPORTING iv_name     TYPE string
                iv_type     TYPE string DEFAULT 'string'
                iv_desc     TYPE string OPTIONAL
                iv_required TYPE abap_bool DEFAULT abap_true.

    METHODS get_arg IMPORTING iv_name TYPE string RETURNING VALUE(rv_) TYPE string.
    METHODS get_arg_int IMPORTING iv_name TYPE string RETURNING VALUE(rv_) TYPE i.
    METHODS get_arg_bool IMPORTING iv_name TYPE string RETURNING VALUE(rv_) TYPE abap_bool.
    METHODS has_arg IMPORTING iv_name TYPE string RETURNING VALUE(rv_) TYPE abap_bool.

    " Error helpers
    METHODS fail IMPORTING iv_msg TYPE string.
    METHODS ok IMPORTING iv_msg TYPE string OPTIONAL.

  PRIVATE SECTION.
    DATA mt_params TYPE zif_llm_00_tool=>tt_tool_params.
    DATA ms_args   TYPE REF TO data.  " Parsed JSON arguments
    DATA mo_trace  TYPE REF TO zif_llm_00_trace.
    DATA mv_error  TYPE string.

ENDCLASS.
```

---

## Usage Example: Counter Tool

```abap
CLASS zcl_tool_counter DEFINITION INHERITING FROM zcl_llm_00_tool_custom.
  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.
  PRIVATE SECTION.
    DATA mv_count TYPE i VALUE 0.  " <-- STATE = instance variable
ENDCLASS.

CLASS zcl_tool_counter IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'counter'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'A simple counter. Actions: increment, decrement, get, reset'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'action' iv_desc = 'increment|decrement|get|reset' ).
  ENDMETHOD.

  METHOD execute.
    CASE get_arg( 'action' ).
      WHEN 'increment'. mv_count = mv_count + 1.
      WHEN 'decrement'. mv_count = mv_count - 1.
      WHEN 'reset'.     mv_count = 0.
      WHEN 'get'.       " just return
      WHEN OTHERS.      fail( 'Unknown action' ). RETURN.
    ENDCASE.
    rv_ = |Counter value: { mv_count }|.
  ENDMETHOD.

ENDCLASS.
```

**Registration:**
```abap
lo_registry->register( NEW zcl_tool_counter( ) ).
```

**That's it.**

---

## Usage Example: Shopping Cart

```abap
CLASS zcl_tool_cart DEFINITION INHERITING FROM zcl_llm_00_tool_custom.
  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.
  PRIVATE SECTION.
    TYPES: BEGIN OF ts_item,
             product  TYPE string,
             quantity TYPE i,
             price    TYPE p LENGTH 10 DECIMALS 2,
           END OF ts_item.
    DATA mt_items TYPE STANDARD TABLE OF ts_item WITH EMPTY KEY.
ENDCLASS.

CLASS zcl_tool_cart IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'shopping_cart'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Manage shopping cart. Actions: add, remove, list, clear, total'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'action' iv_desc = 'add|remove|list|clear|total' ).
    add_param( iv_name = 'product' iv_required = abap_false ).
    add_param( iv_name = 'quantity' iv_type = 'integer' iv_required = abap_false ).
    add_param( iv_name = 'price' iv_type = 'number' iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    CASE get_arg( 'action' ).
      WHEN 'add'.
        APPEND VALUE #(
          product  = get_arg( 'product' )
          quantity = get_arg_int( 'quantity' )
          price    = get_arg( 'price' )
        ) TO mt_items.
        rv_ = |Added { get_arg( 'product' ) } to cart|.

      WHEN 'remove'.
        DELETE mt_items WHERE product = get_arg( 'product' ).
        rv_ = |Removed { get_arg( 'product' ) } from cart|.

      WHEN 'list'.
        rv_ = zcl_llm_00_json=>to_json( mt_items ).

      WHEN 'clear'.
        CLEAR mt_items.
        rv_ = 'Cart cleared'.

      WHEN 'total'.
        DATA(lv_total) = REDUCE p( INIT sum = 0 FOR item IN mt_items
                                   NEXT sum = sum + ( item-quantity * item-price ) ).
        rv_ = |Cart total: { lv_total }|.
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
```

---

## What Base Class Handles

| Feature | How |
|---------|-----|
| JSON argument parsing | `invoke()` parses JSON → `ms_args` |
| Parameter definition | `define_params()` + `add_param()` helper |
| Argument access | `get_arg()`, `get_arg_int()`, `get_arg_bool()` |
| Error handling | `fail()` sets error, `execute()` catches |
| Result wrapping | `invoke()` wraps `execute()` result |
| Trace integration | Automatic `tool_call`/`tool_result` |
| Tool definition | Auto-generated from `get_name/description/params` |

---

## Key Principles

1. **State = Instance Variables** - No frameworks, no magic
2. **Register Instance, Not Class** - `register( NEW zcl_my_tool( ) )`
3. **Simple Abstract Methods** - Just 4 methods to implement
4. **Helpers, Not Frameworks** - `get_arg()`, `add_param()`, `fail()`
5. **ABAP Patterns** - Use inheritance, not configuration

---

## What We DON'T Need

- ❌ Session management (registry holds instance)
- ❌ State serialization (it's just instance vars)
- ❌ Lifecycle hooks (constructor/destructor exist)
- ❌ Context injection (pass in constructor if needed)
- ❌ Complex interfaces (one abstract class is enough)

---

## Implementation Plan

### Step 1: Create Abstract Base Class
```
ZCL_LLM_00_TOOL_CUSTOM
├── zif_llm_00_tool implementation (delegates to abstract methods)
├── Parameter definition helpers (add_param)
├── Argument access helpers (get_arg, get_arg_int, etc.)
├── Error handling (fail, ok)
└── Trace integration
```

### Step 2: Create Example Tools
```
ZCL_LLM_00_TOOL_COUNTER  - Simple counter (demo state)
ZCL_LLM_00_TOOL_NOTEPAD  - Store/retrieve notes (demo string state)
```

### Step 3: Update Demo Report
- Add custom tool examples to ZLLM_00_TOOL_DEMO

---

## Files to Create

| Object | Type | Description |
|--------|------|-------------|
| `ZCL_LLM_00_TOOL_CUSTOM` | CLAS | Abstract base class |
| `ZCL_LLM_00_TOOL_COUNTER` | CLAS | Example: stateful counter |
| `ZCL_LLM_00_TOOL_NOTEPAD` | CLAS | Example: store notes |

---

## Summary

> **Simple beats clever. ABAP beats frameworks.**

- 1 abstract class
- 4 methods to implement
- State = instance variables
- That's it.
