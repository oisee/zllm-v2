class ZCL_LLM_00_TEST definition
  public
  final
  create public .

public section.

  class-methods NEW
    returning
      value(RO_) type ref to ZCL_LLM_00_TEST .
  methods ONE .
  methods TWO .
  methods THREE .
  methods CALL_BY_ALIAS .
  methods CALL_BY_INTERFACE .
  methods CALL_BY_INTERFACE_AS_INTERFACE .
protected section.
private section.

  data MV_LEVEL type I .
ENDCLASS.



CLASS ZCL_LLM_00_TEST IMPLEMENTATION.


  METHOD call_by_alias.

    DATA(lo_) = NEW zcl_llm_00_test_interface( ).
    lo_->c( ).

  ENDMETHOD.


  METHOD call_by_interface.

    DATA(lo_) = NEW zcl_llm_00_test_interface( ).
    lo_->zif_llm_00_test_interface~c( ).

  ENDMETHOD.


  METHOD call_by_interface_as_interface.

    DATA(lo_) = zcl_llm_00_test_interface=>new( ).
    lo_->c( ).

  ENDMETHOD.


  METHOD new.

    ro_ = NEW #( ).

  ENDMETHOD.


  METHOD one.

    me->two( ).

  ENDMETHOD.


  METHOD three.
    ADD 1 TO mv_level.
    IF mv_level > 10.
      CLEAR mv_level.
      RETURN.
    ENDIF.
    me->three( ).
    IF 1 = 2.
      zcx_s=>raise( ).
    ENDIF.
  ENDMETHOD.


  method TWO.

    me->three( ).

  endmethod.
ENDCLASS.
