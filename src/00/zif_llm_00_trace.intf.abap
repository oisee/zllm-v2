INTERFACE zif_llm_00_trace
  PUBLIC .

  CONSTANTS:
    BEGIN OF c_direction,
      in          TYPE string VALUE 'IN',
      out         TYPE string VALUE 'OUT',
      tool_call   TYPE string VALUE 'TOOL_CALL',
      tool_result TYPE string VALUE 'TOOL_RESULT',
      error       TYPE string VALUE 'ERROR',
      timing      TYPE string VALUE 'TIMING',
    END OF c_direction.

  CONSTANTS:
    BEGIN OF c_level,
      basic  TYPE i VALUE 1,  " in/out only
      tools  TYPE i VALUE 2,  " + tool calls
      detail TYPE i VALUE 3,  " + internal details
    END OF c_level.

  TYPES:
    BEGIN OF ts_trace_entry,
      timestamp TYPE timestampl,
      level     TYPE i,
      direction TYPE string,
      id        TYPE string,
      content   TYPE string,
      duration  TYPE i,
      metadata  TYPE string,  " JSON for extra data
    END OF ts_trace_entry,
    tt_trace_entries TYPE STANDARD TABLE OF ts_trace_entry WITH EMPTY KEY.

  " Level 1: Basic input/output tracing
  METHODS in IMPORTING iv_   TYPE string
                       iv_id TYPE string OPTIONAL.

  METHODS out IMPORTING iv_   TYPE string
                        iv_id TYPE string OPTIONAL.

  " Level 2: Tool call tracing
  METHODS tool_call
    IMPORTING iv_tool_name TYPE string
              iv_arguments TYPE string
              iv_call_id   TYPE string OPTIONAL.

  METHODS tool_result
    IMPORTING iv_call_id  TYPE string
              iv_success  TYPE abap_bool
              iv_result   TYPE string
              iv_duration TYPE i OPTIONAL.

  METHODS error
    IMPORTING iv_context TYPE string
              iv_error   TYPE string
              ix_        TYPE REF TO cx_root OPTIONAL.

  METHODS timing
    IMPORTING iv_operation TYPE string
              iv_duration  TYPE i.

  " Management methods
  METHODS get_entries
    RETURNING VALUE(rt_) TYPE tt_trace_entries.

  METHODS clear.

  METHODS set_level
    IMPORTING iv_ TYPE i.

  METHODS get_level
    RETURNING VALUE(rv_) TYPE i.

  " Persistence methods
  METHODS persist_to_bin
    IMPORTING iv_bin  TYPE string DEFAULT 'ZLLM'
              iv_name TYPE string
    RETURNING VALUE(rv_success) TYPE abap_bool.

  METHODS persist_to_file
    IMPORTING iv_path TYPE string    " Server filesystem path
    RETURNING VALUE(rv_success) TYPE abap_bool.

  METHODS get_as_json
    RETURNING VALUE(rv_) TYPE string.

  METHODS get_as_markdown
    RETURNING VALUE(rv_) TYPE string.

  " Load from persistence
  METHODS load_from_bin
    IMPORTING iv_bin  TYPE string DEFAULT 'ZLLM'
              iv_name TYPE string
    RETURNING VALUE(rv_success) TYPE abap_bool.

  METHODS load_from_file
    IMPORTING iv_path TYPE string
    RETURNING VALUE(rv_success) TYPE abap_bool.

  " Session management
  METHODS set_session_id
    IMPORTING iv_ TYPE string.

  METHODS get_session_id
    RETURNING VALUE(rv_) TYPE string.

ENDINTERFACE.
