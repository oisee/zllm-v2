CLASS zcl_llm_00_flow DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    INTERFACES zif_llm_00_flow .
    INTERFACES zif_llm_00_step .

    ALIASES exec
      FOR zif_llm_00_flow~exec .
    ALIASES next
      FOR zif_llm_00_flow~next .

    ALIASES tt_pat
      FOR zif_llm_00_flow~tt_pat .
    ALIASES tt_step
      FOR zif_llm_00_flow~tt_step .

    CLASS-METHODS new_from_pat_list
      IMPORTING
        !io_pat_list TYPE REF TO zif_llm_00_pat_list
        !io_llm      TYPE REF TO zif_llm_00_llm
        !iv_model    TYPE string OPTIONAL
        !iv_system   TYPE string
      RETURNING
        VALUE(ro_)   TYPE REF TO zcl_llm_00_flow .
  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mo_pat_list    TYPE REF TO zif_llm_00_pat_list .
    DATA mo_llm    TYPE REF TO zif_llm_00_llm .
    DATA mt_pat    TYPE tt_pat .
    DATA mt_step   TYPE tt_step.
    DATA mv_index  TYPE i.
    DATA mv_len    TYPE i.
    DATA mr_in     TYPE REF TO data.
    DATA mr_       TYPE REF TO data.
    DATA mv_       TYPE string.
    DATA mr_out    TYPE REF TO data.
    DATA mo_step   TYPE REF TO zif_llm_00_step.
    DATA mv_system TYPE string.

    DATA mv_model  TYPE string.

    METHODS constructor
      IMPORTING
        !io_pat_list TYPE REF TO zif_llm_00_pat_list
        !io_llm      TYPE REF TO zif_llm_00_llm
        !iv_model    TYPE string
        !iv_system   TYPE string.
ENDCLASS.



CLASS ZCL_LLM_00_FLOW IMPLEMENTATION.


  METHOD constructor.
    mo_pat_list = io_pat_list.
    mo_llm      = io_llm.
    mv_model    = iv_model.
    mv_system   = iv_system.
    mt_pat      = mo_pat_list->get( ).
    IF mt_pat IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT mt_pat REFERENCE INTO DATA(lr_pat).
      DATA(lo_step) = zcl_llm_00_step=>new_from_pat(
*                       io_pat_sys = lr_pat->pat
                        io_pat_usr = lr_pat->pat
                        io_llm     = mo_llm
                        iv_model   = mv_model
                        iv_system  = iv_system
      ).
      APPEND lo_step TO mt_step.
    ENDLOOP.
    mv_len   = lines( mt_step ).
    mv_index = 1.
    mo_step = VALUE #( mt_step[ mv_index ] ).
  ENDMETHOD.


  METHOD new_from_pat_list.
    ro_ = NEW zcl_llm_00_flow(
      io_pat_list = io_pat_list
      io_llm      = io_llm
      iv_model    = iv_model
      iv_system   = iv_system
    ).
  ENDMETHOD.


  METHOD zif_llm_00_flow~exec.
    mr_in = ir_.
    mr_   = ir_.
    LOOP AT mt_step INTO DATA(lo_step).
      mv_ = lo_step->exec( mr_ ).
      mr_ = REF #( mv_ ).
    ENDLOOP.
    mr_out = mr_.
    rv_ = mv_.
  ENDMETHOD.


  METHOD zif_llm_00_flow~next.
    IF ir_ IS SUPPLIED AND ir_ IS BOUND.
      mr_in = ir_.
      mr_   = ir_.
    ENDIF.

    mv_ = mo_step->exec( ir_ = mr_ ).
    IF ev_ IS REQUESTED.
      ev_ = mv_.
    ENDIF.
    mr_ = REF #( mv_ ).
    IF mv_index >= mv_len.
      mr_out = mr_.
      RETURN.
    ENDIF.
    ADD 1 TO mv_index.
    rv_ = abap_true.
    mo_step = mt_step[ mv_index ].
  ENDMETHOD.


  METHOD zif_llm_00_step~exec.
    rv_ = me->zif_llm_00_flow~exec( ir_ ).
  ENDMETHOD.
ENDCLASS.
