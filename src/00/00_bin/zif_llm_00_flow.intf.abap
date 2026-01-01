INTERFACE zif_llm_00_flow
  PUBLIC .


  TYPES tt_pat TYPE zif_llm_00_pat_list=>tt_pat .
  TYPES:
    tt_step TYPE STANDARD TABLE OF REF TO zif_llm_00_step .

  METHODS next
    IMPORTING
              !ir_       TYPE REF TO data OPTIONAL
    EXPORTING
              !ev_       TYPE string
    RETURNING
              VALUE(rv_) TYPE sap_bool
    RAISING   zcx_s.
  METHODS exec
    IMPORTING
              !ir_       TYPE REF TO data
    RETURNING
              VALUE(rv_) TYPE string
    RAISING   zcx_s.
ENDINTERFACE.
