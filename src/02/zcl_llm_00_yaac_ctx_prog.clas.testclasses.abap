*"* use this source file for your ABAP unit test classes
CLASS lcl_ DEFINITION DEFERRED.

CLASS zcl_llm_00_yaac_ctx_prog DEFINITION LOCAL FRIENDS lcl_.

CLASS lcl_ DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS .
  PRIVATE SECTION.
    DATA:
      mo_cut TYPE REF TO zcl_llm_00_yaac_ctx_prog.  "class under test
    METHODS: setup.
    METHODS: get_context_type FOR TESTING.
    METHODS: get_dep      FOR TESTING.
    DATA: ms_ TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type.
    DATA: mv_main TYPE syrepid.
    DATA: mv_incl TYPE syrepid.
ENDCLASS.       "lcl_


CLASS lcl_ IMPLEMENTATION.

  METHOD setup.
    mv_main = 'zcl_llm_00_yaac_ctx_prog======CP'.
    mv_incl = 'zcl_llm_00_yaac_ctx_prog======CM005'.
*    mv_incl = 'zcl_llm_00_yaac_ctx_prog======CM00F'.
    " Incl Obj:     METH / GET_SRC
    " Incl Enc Obj: CLAS / zcl_llm_00_yaac_ctx_prog
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_prog
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_prog
    " Include:             zcl_llm_00_yaac_ctx_prog======CM005
    " Main:                zcl_llm_00_yaac_ctx_prog======CP

    ms_ = zcl_llm_00_yaac_ctx=>get_context_type(
      iv_main = mv_main
      iv_incl = mv_incl
    ).

    mo_cut = zcl_llm_00_yaac_ctx_prog=>new(
      is_     = ms_
      iv_main = mv_main
      iv_incl = mv_incl
    ).
    " Incl Obj:     METH / SCAN_FOR_EXT_SRC_DEPS
    " Incl Enc Obj: CLAS / zcl_llm_00_yaac_ctx_prog
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_prog
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_prog
    " Include:             zcl_llm_00_yaac_ctx_prog======CM00F
    " Main:                zcl_llm_00_yaac_ctx_prog======CP
    " Inck Obj:     CINC / AU
    " Inck Enc Obj: CLAS / zcl_llm_00_yaac_ctx_prog
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_prog
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_prog
    " Main:                zcl_llm_00_yaac_ctx_prog======CP
    " Include:             zcl_llm_00_yaac_ctx_prog======CCAU
    " Inck Obj:     CINC / AU
    " Inck Enc Obj: CLAS / zcl_llm_00_yaac_ctx_prog
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_prog
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_prog
    " Include:                        zcl_llm_00_yaac_ctx_prog======CCAU
    " Main:                           zcl_llm_00_yaac_ctx_prog======CP
  ENDMETHOD.

  METHOD get_dep.
*    mo_cut->scan_for_ext_src_deps( ).

  ENDMETHOD.

  METHOD get_context_type.

*    DATA iv_main TYPE syrepid.
*    DATA iv_incl TYPE syrepid.
*    DATA rs_ TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type.
*
*    rs_ = mo_cut->get_context_type(
*        iv_main = iv_main
*        iv_incl = iv_incl ).
  ENDMETHOD.



ENDCLASS.
