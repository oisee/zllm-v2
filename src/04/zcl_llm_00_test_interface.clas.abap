class ZCL_LLM_00_TEST_INTERFACE definition
  public
  final
  create public .

public section.

  interfaces ZIF_LLM_00_TEST_INTERFACE .

  aliases C
    for ZIF_LLM_00_TEST_INTERFACE~C .

  class-methods NEW
    returning
      value(RO_) type ref to ZIF_LLM_00_TEST_INTERFACE .
protected section.
private section.

  data MV_LEVEL type I .
ENDCLASS.



CLASS ZCL_LLM_00_TEST_INTERFACE IMPLEMENTATION.


  METHOD new.

*    DATA: lr_ TYPE REF TO zif_llm_00_test_interface.
    ro_ ?= NEW zcl_llm_00_test_interface( ).

  ENDMETHOD.


  METHOD zif_llm_00_test_interface~a.

    me->zif_llm_00_test_interface~b( ).

  ENDMETHOD.


  METHOD zif_llm_00_test_interface~b.
    me->zif_llm_00_test_interface~c( ).
  ENDMETHOD.


  METHOD zif_llm_00_test_interface~c.
    ADD 1 TO mv_level.
    IF mv_level > 10.
      CLEAR mv_level.
      RETURN.
    ENDIF.

    DATA:lo_ TYPE REF TO zif_llm_00_test_interface.
    lo_ ?= me.
    lo_->c( ).

    IF 1 = 2.
      zcx_s=>raise( ).
    ENDIF.

  ENDMETHOD.
ENDCLASS.
