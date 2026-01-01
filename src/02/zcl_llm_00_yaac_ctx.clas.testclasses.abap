*"* use this source file for your ABAP unit test classes
CLASS lcl_ DEFINITION DEFERRED.

CLASS zcl_llm_00_yaac_ctx DEFINITION LOCAL FRIENDS lcl_.

CLASS lcl_ DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS .
  PRIVATE SECTION.
    DATA:
      mo_cut TYPE REF TO zcl_llm_00_yaac_ctx.  "class under test
    METHODS: setup.
    METHODS: get_context_type FOR TESTING.
ENDCLASS.       "lcl_


CLASS lcl_ IMPLEMENTATION.

  METHOD setup.
    mo_cut = zcl_llm_00_yaac_ctx=>new( ).
  ENDMETHOD.

  METHOD get_context_type.

    DATA iv_main TYPE syrepid.
    DATA iv_incl TYPE syrepid.
    DATA rs_ TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type.

    rs_ = mo_cut->get_context_type(
        iv_main = iv_main
        iv_incl = iv_incl ).
  ENDMETHOD.


ENDCLASS.


CLASS lcl_2 DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA: mo_cut TYPE REF TO zcl_llm_00_yaac_ctx.

    METHODS: setup,
      test_get_context_type_posit FOR TESTING.

ENDCLASS.


CLASS lcl_2 IMPLEMENTATION.

  METHOD setup.
    mo_cut = zcl_llm_00_yaac_ctx=>new( ).
  ENDMETHOD.

  METHOD test_get_context_type_posit.
    DATA: lv_main   TYPE zif_llm_00_yaac_ae=>ts_ctx-mainprogname VALUE 'ZCOL_003_TEST',
          lv_incl   TYPE zif_llm_00_yaac_ae=>ts_ctx-includename VALUE 'ZCOL_003_TEST',
          ls_result TYPE zif_llm_00_yaac_ae=>ts_ctx_type.

    ls_result = mo_cut->get_context_type( iv_main = lv_main iv_incl = lv_incl ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_result ).
    cl_abap_unit_assert=>assert_not_initial( act = ls_result-m-object ).
    cl_abap_unit_assert=>assert_not_initial( act = ls_result-i-object ).
  ENDMETHOD.

ENDCLASS.
