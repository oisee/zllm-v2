CLASS zcl_llm_00_claude_in DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    INTERFACES zif_llm_00_json .

    ALIASES get_json
      FOR zif_llm_00_json~to_json .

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
