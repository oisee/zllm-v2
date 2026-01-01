*"* use this source file for your ABAP unit test classes
CLASS lcl_ DEFINITION DEFERRED.

CLASS zcl_llm_00_yaac_ctx_fugr DEFINITION LOCAL FRIENDS lcl_.

CLASS lcl_ DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS .
  PRIVATE SECTION.
    DATA:
      mo_cut TYPE REF TO zcl_llm_00_yaac_ctx_fugr.  "class under test
    METHODS: setup.
    METHODS: get_context_type FOR TESTING.
    METHODS: get_dep      FOR TESTING.
    METHODS: get_src_deep FOR TESTING.
    METHODS: get_dep_deep_list FOR TESTING.
    DATA: ms_ TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type.
    DATA: mv_main TYPE syrepid.
    DATA: mv_incl TYPE syrepid.
ENDCLASS.       "lcl_


CLASS lcl_ IMPLEMENTATION.

  METHOD setup.
    mv_main = 'zcl_llm_00_yaac_ctx_fugr======CP'.
    mv_incl = 'zcl_llm_00_yaac_ctx_fugr======CM005'.
*    mv_incl = 'zcl_llm_00_yaac_ctx_fugr======CM00F'.
    " Incl Obj:     METH / GET_SRC
    " Incl Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Include:             zcl_llm_00_yaac_ctx_fugr======CM005
    " Main:                zcl_llm_00_yaac_ctx_fugr======CP

    ms_ = zcl_llm_00_yaac_ctx=>get_context_type(
      iv_main = mv_main
      iv_incl = mv_incl
    ).

    mo_cut = zcl_llm_00_yaac_ctx_fugr=>new(
      is_     = ms_
      iv_main = mv_main
      iv_incl = mv_incl
    ).
    " Incl Obj:     METH / SCAN_FOR_EXT_SRC_DEPS
    " Incl Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Include:             zcl_llm_00_yaac_ctx_fugr======CM00F
    " Main:                zcl_llm_00_yaac_ctx_fugr======CP
    " Inck Obj:     CINC / AU
    " Inck Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main:                zcl_llm_00_yaac_ctx_fugr======CP
    " Include:             zcl_llm_00_yaac_ctx_fugr======CCAU
    " Inck Obj:     CINC / AU
    " Inck Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Include:                        zcl_llm_00_yaac_ctx_fugr======CCAU
    " Main:                           zcl_llm_00_yaac_ctx_fugr======CP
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

  METHOD get_src_deep.
    DATA(lt_src) = mo_cut->get_src_deep(
        iv_     = 'ZCL_MARKDOWN==================CP\TY:LCL_STRING_ARRAY\IN:LIF_VALUE_TYPE\ME:COPY' " Object Type Name EU_LNAME
    ).

    lt_src = mo_cut->get_src_deep(
        iv_     = 'zcl_llm_00_yaac_ctx_fugr\ME:GET_DOC' " Object Type Name EU_LNAME
    ).

    lt_src = mo_cut->get_src_deep(
        iv_     = 'ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE' " Object Type Name EU_LNAME
    ).


  ENDMETHOD.

  METHOD get_dep_deep_list.
    DATA(lt_dep) = mo_cut->get_dep_deep_list(
        iv_     = 'ZCL_MARKDOWN==================CP\TY:LCL_STRING_ARRAY\IN:LIF_VALUE_TYPE\ME:COPY' " Object Type Name EU_LNAME
    ).

    lt_dep = mo_cut->get_dep_deep_list(
        iv_     = 'ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE' " Object Type Name EU_LNAME
    ).

    lt_dep = mo_cut->get_dep_deep_list(
        iv_     = 'zcl_llm_00_yaac_ctx_fugr\ME:GET_DOC' " Object Type Name EU_LNAME
    ).
  ENDMETHOD.

ENDCLASS.
