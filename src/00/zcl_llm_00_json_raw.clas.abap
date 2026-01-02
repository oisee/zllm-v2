CLASS zcl_llm_00_json_raw DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_json.

    " Factory method
    CLASS-METHODS new
      IMPORTING iv_json    TYPE string
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_json.

  PRIVATE SECTION.
    DATA mv_json TYPE string.

    METHODS constructor
      IMPORTING iv_json TYPE string.
ENDCLASS.

CLASS zcl_llm_00_json_raw IMPLEMENTATION.

  METHOD constructor.
    mv_json = iv_json.
  ENDMETHOD.

  METHOD new.
    ro_ = NEW zcl_llm_00_json_raw( iv_json ).
  ENDMETHOD.

  METHOD zif_llm_00_json~to_json.
    rv_ = mv_json.
  ENDMETHOD.

ENDCLASS.
