CLASS zcl_llm_00_step DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    INTERFACES zif_llm_00_step .

    ALIASES exec
      FOR zif_llm_00_step~exec .

    CLASS-METHODS new_from_pat
      IMPORTING
        !io_pat_sys TYPE REF TO zif_llm_00_pat OPTIONAL
        !io_pat_usr TYPE REF TO zif_llm_00_pat
        !io_llm     TYPE REF TO zif_llm_00_llm
        !iv_model   TYPE string OPTIONAL
        !iv_system  TYPE string OPTIONAL
      RETURNING
        VALUE(ro_)  TYPE REF TO zif_llm_00_step .

    CLASS-METHODS new_from_formula
      IMPORTING
        !io_       TYPE REF TO zif_llm_00_formula
        !io_llm    TYPE REF TO zif_llm_00_llm
        !iv_model  TYPE string OPTIONAL
      RETURNING
        VALUE(ro_) TYPE REF TO zif_llm_00_step .
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS constructor
      IMPORTING
        !io_pat_sys TYPE REF TO zif_llm_00_pat
        !io_pat_usr TYPE REF TO zif_llm_00_pat
        !io_llm     TYPE REF TO zif_llm_00_llm
        !iv_model   TYPE string OPTIONAL
        !iv_system  TYPE string OPTIONAL.

    DATA: mo_pat_sys TYPE REF TO zif_llm_00_pat,
          mo_pat_usr TYPE REF TO zif_llm_00_pat,
          mo_llm     TYPE REF TO zif_llm_00_llm.

*   DATA: mv_json   TYPE string.
    DATA: mv_model  TYPE string.
    DATA: mv_system TYPE string.
ENDCLASS.



CLASS ZCL_LLM_00_STEP IMPLEMENTATION.


  METHOD constructor.
    mo_pat_sys = io_pat_sys.
    mo_pat_usr = io_pat_usr.
    mo_llm     = io_llm.
    mv_model   = iv_model.
    mv_system  = iv_system.
  ENDMETHOD.


  METHOD new_from_formula.
    ro_ = NEW zcl_llm_00_step(
      io_pat_sys = io_->get_sys( )
      io_pat_usr = io_->get_usr( )
      io_llm     = io_llm
      iv_model   = iv_model
    ).
  ENDMETHOD.


  METHOD new_from_pat.
    ro_ = NEW zcl_llm_00_step(
      io_pat_sys = io_pat_sys
      io_pat_usr = io_pat_usr
      io_llm     = io_llm
      iv_model   = iv_model
      iv_system  = iv_system
    ).
  ENDMETHOD.


  METHOD zif_llm_00_step~exec.
    IF mo_pat_sys IS BOUND.
      DATA(lv_sys) = mo_pat_sys->apply( ir_ ).
    ELSE.
      lv_sys = mv_system.
    ENDIF.
    DATA(lv_usr) = mo_pat_usr->apply( ir_ ).
    DATA lt_msg TYPE zcl_llm_00_chat_in=>zif_llm_00_types~tt_message_in.
    IF lv_sys IS NOT INITIAL.
      APPEND VALUE #( role = 'system' content = lv_sys ) TO lt_msg.
    ENDIF.
    APPEND VALUE #( role = 'user'   content = lv_usr ) TO lt_msg.
    DATA(lo_in) = zcl_llm_00_chat_in=>new( VALUE #(
      model    = COND #( WHEN mv_model IS INITIAL THEN mo_llm->get_model( )
                         ELSE mv_model )
      messages = lt_msg
      "functions = zcl_llm_00_array=>new( VALUE #( ( zcl_llm_00_function=>new( 'ZOAI_01_TEST_01_PARAMETER' ) ) ) )
    ) ).
    DATA(lo_cc) = mo_llm->chat_completions( lo_in ).
    rv_ = lo_cc->get_reply( ).
  ENDMETHOD.
ENDCLASS.
