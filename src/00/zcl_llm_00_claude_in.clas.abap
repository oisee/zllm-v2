CLASS zcl_llm_00_claude_in DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    INTERFACES zif_llm_00_json .

    ALIASES get_json
      FOR zif_llm_00_json~to_json .

    " Tool definition for Claude API
    TYPES:
      BEGIN OF ts_tool_property,
        name        TYPE string,
        type        TYPE string,
        description TYPE string,
      END OF ts_tool_property .
    TYPES:
      tt_tool_property TYPE STANDARD TABLE OF ts_tool_property WITH DEFAULT KEY .
    TYPES:
      BEGIN OF ts_input_schema,
        type       TYPE string,  " 'object'
        properties TYPE string,  " JSON object (serialized)
        required   TYPE string,  " JSON array (serialized)
      END OF ts_input_schema .
    TYPES:
      BEGIN OF ts_claude_tool,
        name         TYPE string,
        description  TYPE string,
        input_schema TYPE ts_input_schema,
      END OF ts_claude_tool .
    TYPES:
      tt_claude_tool TYPE STANDARD TABLE OF ts_claude_tool WITH DEFAULT KEY .

    " Message content block (for multi-part messages)
    TYPES:
      BEGIN OF ts_content_block,
        type         TYPE string,  " 'text', 'tool_use', 'tool_result'
        text         TYPE string,  " for type='text'
        tool_use_id  TYPE string,  " for type='tool_result'
        content      TYPE string,  " for type='tool_result'
      END OF ts_content_block .
    TYPES:
      tt_content_block TYPE STANDARD TABLE OF ts_content_block WITH DEFAULT KEY .

    TYPES:
      BEGIN OF ts_claude_message,
        role    TYPE string,
        content TYPE string,
      END OF ts_claude_message .
    TYPES:
      tt_claude_message TYPE STANDARD TABLE OF ts_claude_message WITH DEFAULT KEY .

    TYPES:
      BEGIN OF ts_claude_request,
        model       TYPE string,
        max_tokens  TYPE i,
        system      TYPE string,
        messages    TYPE tt_claude_message,
        tools       TYPE tt_claude_tool,
        temperature TYPE p LENGTH 3 DECIMALS 2,
        stream      TYPE abap_bool,
      END OF ts_claude_request .

    TYPES ts_ TYPE ts_claude_request .

    CLASS-METHODS new
      IMPORTING
        !is_       TYPE ts_
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_claude_in
      RAISING
        zcx_s .
    CLASS-METHODS new_from_json
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_claude_in .
    METHODS get_
      RETURNING
        VALUE(rs_) TYPE ts_ .
  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA: ms_ TYPE ts_.

    METHODS constructor
      IMPORTING
        !is_ TYPE ts_
      RAISING
        zcx_s .
ENDCLASS.



CLASS ZCL_LLM_00_CLAUDE_IN IMPLEMENTATION.


  METHOD constructor.
    ms_ = is_.
    " Set defaults if not provided
    " Claude doesn't allow both temperature AND top_p
    " We'll use temperature only (more commonly used)
    IF ms_-temperature IS INITIAL.
      ms_-temperature = '1.0'.  " Claude default
    ENDIF.
    IF ms_-stream IS INITIAL.
      ms_-stream = abap_false.
    ENDIF.
  ENDMETHOD.


  METHOD get_.
    rs_ = ms_.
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
ENDCLASS.
