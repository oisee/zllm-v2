*"* use this source file for your ABAP unit test classes
CLASS lcl_ DEFINITION DEFERRED.

CLASS zcl_llm_00_yaac_ctx_clas DEFINITION LOCAL FRIENDS lcl_.

CLASS lcl_ DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS .
  PRIVATE SECTION.
    types: string_t type Zif_LLM_00_types=>string_t.
    DATA:
      mo_cut TYPE REF TO zcl_llm_00_yaac_ctx_clas.  "class under test
    METHODS: setup.
    METHODS: get_context_type FOR TESTING.
    METHODS: get_dep      FOR TESTING.
    METHODS: get_src_deep FOR TESTING.
    METHODS: get_dep_deep_list FOR TESTING.

    METHODS: get_incl_deep FOR TESTING.

    DATA: ms_ TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type.
    DATA: mv_main TYPE syrepid.
    DATA: mv_incl TYPE syrepid.
ENDCLASS.       "lcl_


CLASS lcl_ IMPLEMENTATION.

  METHOD setup.
    mv_main = 'ZCL_LLM_00_YAAC_CTX_CLAS======CP'.
    mv_incl = 'ZCL_LLM_00_YAAC_CTX_CLAS======CM005'.
*    mv_incl = 'ZCL_LLM_00_YAAC_CTX_CLAS======CM00F'.
    " Incl Obj:     METH / GET_SRC
    " Incl Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Include:             ZCL_LLM_00_YAAC_CTX_CLAS======CM005
    " Main:                ZCL_LLM_00_YAAC_CTX_CLAS======CP

    ms_ = zcl_llm_00_yaac_ctx=>get_context_type(
      iv_main = mv_main
      iv_incl = mv_incl
    ).

    mo_cut = zcl_llm_00_yaac_ctx_clas=>new(
      is_     = ms_
      iv_main = mv_main
      iv_incl = mv_incl
    ).
    " Incl Obj:     METH / SCAN_FOR_EXT_SRC_DEPS
    " Incl Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Include:             ZCL_LLM_00_YAAC_CTX_CLAS======CM00F
    " Main:                ZCL_LLM_00_YAAC_CTX_CLAS======CP
    " Inck Obj:     CINC / AU
    " Inck Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main:                ZCL_LLM_00_YAAC_CTX_CLAS======CP
    " Include:             ZCL_LLM_00_YAAC_CTX_CLAS======CCAU
    " Inck Obj:     CINC / AU
    " Inck Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Include:                        ZCL_LLM_00_YAAC_CTX_CLAS======CCAU
    " Main:                           ZCL_LLM_00_YAAC_CTX_CLAS======CP
  ENDMETHOD.

  METHOD get_dep.
    mo_cut->scan_for_ext_src_deps( ).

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
        iv_     = 'ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC' " Object Type Name EU_LNAME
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
        iv_     = 'ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC' " Object Type Name EU_LNAME
    ).
  ENDMETHOD.

  METHOD get_incl_deep.
    DATA(lt_dep) = mo_cut->get_incl_deep(
      iv_     = 'ZCL_LLM_00_LLM\IN:ZIF_LLM_00_LLM\ME:CHAT_COMPLETIONS' "
    ).
    DATA(lt_dep_2) = mo_cut->get_incl_deep(
      iv_     = 'ZCL_LLM_00_LLM\ME:ZIF_LLM_00_LLM~CHAT_COMPLETIONS' "
    ).
    DATA(lt_dep_3) = mo_cut->get_incl_deep(
      iv_     = 'ZCL_LLM_00_LLM\ME:CHAT_COMPLETIONS' "
    ).

    DATA(lt_exp) = VALUE string_t(
      ( `ZCL_LLM_00_LLM================CM009` )
    ).
    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_dep
        exp                  = lt_exp
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_dep_2
        exp                  = lt_exp
    ).
    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_dep_3
        exp                  = lt_exp
    ).

  ENDMETHOD.

ENDCLASS.
