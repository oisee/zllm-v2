CLASS zcl_llm_00_claude_out DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    INTERFACES zif_llm_00_json .

    ALIASES to_json
      FOR zif_llm_00_json~to_json .

    " Tool use content block (when Claude calls a tool)
    TYPES:
      BEGIN OF ts_tool_use_block,
        type  TYPE string,  " 'tool_use'
        id    TYPE string,  " tool call ID
        name  TYPE string,  " tool name
        input TYPE string,  " JSON arguments (serialized)
      END OF ts_tool_use_block .
    TYPES:
      tt_tool_use TYPE STANDARD TABLE OF ts_tool_use_block WITH DEFAULT KEY .

    TYPES:
      BEGIN OF ts_claude_content_block,
        type  TYPE string,
        text  TYPE string,
        " Tool use fields (populated when type = 'tool_use')
        id    TYPE string,
        name  TYPE string,
        input TYPE string,
      END OF ts_claude_content_block .
    TYPES:
      tt_claude_content TYPE STANDARD TABLE OF ts_claude_content_block WITH DEFAULT KEY .

    TYPES:
      BEGIN OF ts_claude_usage,
        input_tokens  TYPE i,
        output_tokens TYPE i,
      END OF ts_claude_usage .

    TYPES:
      BEGIN OF ts_claude_response,
        id            TYPE string,
        type          TYPE string,
        role          TYPE string,
        content       TYPE tt_claude_content,
        model         TYPE string,
        stop_reason   TYPE string,
        stop_sequence TYPE string,
        usage         TYPE ts_claude_usage,
      END OF ts_claude_response .

    TYPES ts_ TYPE ts_claude_response.

    CLASS-METHODS new
      IMPORTING
        !is_       TYPE ts_
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_claude_out
      RAISING
        zcx_s .
    CLASS-METHODS new_from_json
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_claude_out
      RAISING
        zcx_s .
    METHODS get_
      RETURNING
        VALUE(rs_) TYPE ts_ .
    METHODS get_reply
      RETURNING
        VALUE(rv_) TYPE string .
    METHODS has_tool_calls
      RETURNING
        VALUE(rv_) TYPE abap_bool .
    METHODS get_tool_calls
      RETURNING
        VALUE(rt_) TYPE zif_llm_00_tool=>tt_tool_calls .
    METHODS get_stop_reason
      RETURNING
        VALUE(rv_) TYPE string .
  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA: ms_ TYPE ts_.

    METHODS constructor
      IMPORTING
        !is_ TYPE ts_
      RAISING
        zcx_s .
ENDCLASS.



CLASS ZCL_LLM_00_CLAUDE_OUT IMPLEMENTATION.


  METHOD constructor.
    ms_ = is_.
  ENDMETHOD.


  METHOD get_.
    rs_ = ms_.
  ENDMETHOD.


  METHOD get_reply.
    " Extract text from content array
    " Claude returns: { content: [ { type: 'text', text: '...' } ] }
    DATA(lv_result) = VALUE string( ).

    LOOP AT ms_-content INTO DATA(ls_content).
      IF ls_content-type = 'text'.
        IF lv_result IS INITIAL.
          lv_result = ls_content-text.
        ELSE.
          " Multiple content blocks - concatenate
          lv_result = |{ lv_result }\n{ ls_content-text }|.
        ENDIF.
      ENDIF.
    ENDLOOP.

    rv_ = lv_result.
  ENDMETHOD.


  METHOD new.
    ro_ = NEW #( is_ ).
  ENDMETHOD.


  METHOD new_from_json.
    DATA: ls_ TYPE ts_.
    zcl_llm_00_json=>from_json(
      EXPORTING json = iv_
      CHANGING  data = ls_
    ).
    ro_ = NEW #( ls_ ).
  ENDMETHOD.


  METHOD zif_llm_00_json~to_json.
    rv_ = zcl_llm_00_json=>to_json( ms_ ).
  ENDMETHOD.


  METHOD has_tool_calls.
    " Check if any content block is a tool_use
    LOOP AT ms_-content INTO DATA(ls_content).
      IF ls_content-type = 'tool_use'.
        rv_ = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.
    rv_ = abap_false.
  ENDMETHOD.


  METHOD get_tool_calls.
    " Extract tool calls from content blocks
    LOOP AT ms_-content INTO DATA(ls_content).
      IF ls_content-type = 'tool_use'.
        APPEND VALUE #(
          id        = ls_content-id
          name      = ls_content-name
          arguments = ls_content-input
        ) TO rt_.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_stop_reason.
    rv_ = ms_-stop_reason.
  ENDMETHOD.
ENDCLASS.
