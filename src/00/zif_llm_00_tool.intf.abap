INTERFACE zif_llm_00_tool PUBLIC.

  TYPES:
    BEGIN OF ts_tool_param,
      name        TYPE string,
      type        TYPE string,   " 'string'|'integer'|'number'|'boolean'|'object'|'array'
      description TYPE string,
      required    TYPE abap_bool,
      enum        TYPE string,   " JSON array for enum values
    END OF ts_tool_param,
    tt_tool_params TYPE STANDARD TABLE OF ts_tool_param WITH EMPTY KEY.

  TYPES:
    BEGIN OF ts_tool_def,
      name        TYPE string,
      description TYPE string,
      parameters  TYPE tt_tool_params,
    END OF ts_tool_def.

  TYPES:
    BEGIN OF ts_tool_call,
      id        TYPE string,
      name      TYPE string,
      arguments TYPE string,   " JSON object with arguments
    END OF ts_tool_call,
    tt_tool_calls TYPE STANDARD TABLE OF ts_tool_call WITH EMPTY KEY.

  TYPES:
    BEGIN OF ts_tool_result,
      call_id  TYPE string,
      success  TYPE abap_bool,
      output   TYPE string,
      error    TYPE string,
      duration TYPE i,
    END OF ts_tool_result,
    tt_tool_results TYPE STANDARD TABLE OF ts_tool_result WITH EMPTY KEY.

  " Tool identification
  METHODS get_name
    RETURNING VALUE(rv_) TYPE string.

  METHODS get_description
    RETURNING VALUE(rv_) TYPE string.

  " Tool definition for LLM
  METHODS get_definition
    RETURNING VALUE(rs_) TYPE ts_tool_def.

  METHODS get_json_schema
    RETURNING VALUE(rv_) TYPE string.

  " Execution
  METHODS invoke
    IMPORTING iv_arguments TYPE string
              iv_call_id   TYPE string OPTIONAL
    RETURNING VALUE(rs_)   TYPE ts_tool_result.

  " Tracing support
  METHODS set_trace
    IMPORTING io_ TYPE REF TO zif_llm_00_trace.

ENDINTERFACE.
