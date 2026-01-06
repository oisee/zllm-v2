CLASS ltcl_counter DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_cut TYPE REF TO zcl_llm_00_tool_counter.

    METHODS setup.
    METHODS test_get_name          FOR TESTING.
    METHODS test_get_description   FOR TESTING.
    METHODS test_increment         FOR TESTING.
    METHODS test_decrement         FOR TESTING.
    METHODS test_add               FOR TESTING.
    METHODS test_reset             FOR TESTING.
    METHODS test_state_persistence FOR TESTING.
    METHODS test_unknown_action    FOR TESTING.

ENDCLASS.


CLASS ltcl_counter IMPLEMENTATION.

  METHOD setup.
    mo_cut = NEW #( ).
  ENDMETHOD.

  METHOD test_get_name.
    cl_abap_unit_assert=>assert_equals(
      exp = 'counter'
      act = mo_cut->zif_llm_00_tool~get_name( )
    ).
  ENDMETHOD.

  METHOD test_get_description.
    cl_abap_unit_assert=>assert_not_initial(
      mo_cut->zif_llm_00_tool~get_description( )
    ).
  ENDMETHOD.

  METHOD test_increment.
    DATA(ls_result) = mo_cut->zif_llm_00_tool~invoke( '{"action":"increment"}' ).
    cl_abap_unit_assert=>assert_true( ls_result-success ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-output exp = '*1*' ).
  ENDMETHOD.

  METHOD test_decrement.
    DATA(ls_result) = mo_cut->zif_llm_00_tool~invoke( '{"action":"decrement"}' ).
    cl_abap_unit_assert=>assert_true( ls_result-success ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-output exp = '*-1*' ).
  ENDMETHOD.

  METHOD test_add.
    DATA(ls_result) = mo_cut->zif_llm_00_tool~invoke( '{"action":"add","value":5}' ).
    cl_abap_unit_assert=>assert_true( ls_result-success ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-output exp = '*5*' ).
  ENDMETHOD.

  METHOD test_reset.
    " First increment
    mo_cut->zif_llm_00_tool~invoke( '{"action":"increment"}' ).
    mo_cut->zif_llm_00_tool~invoke( '{"action":"increment"}' ).
    " Then reset
    DATA(ls_result) = mo_cut->zif_llm_00_tool~invoke( '{"action":"reset"}' ).
    cl_abap_unit_assert=>assert_true( ls_result-success ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-output exp = '*0*' ).
  ENDMETHOD.

  METHOD test_state_persistence.
    " Test that state persists across calls
    mo_cut->zif_llm_00_tool~invoke( '{"action":"increment"}' ).
    mo_cut->zif_llm_00_tool~invoke( '{"action":"increment"}' ).
    mo_cut->zif_llm_00_tool~invoke( '{"action":"increment"}' ).
    DATA(ls_result) = mo_cut->zif_llm_00_tool~invoke( '{"action":"get"}' ).
    cl_abap_unit_assert=>assert_true( ls_result-success ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_result-output exp = '*3*' ).
  ENDMETHOD.

  METHOD test_unknown_action.
    DATA(ls_result) = mo_cut->zif_llm_00_tool~invoke( '{"action":"unknown"}' ).
    cl_abap_unit_assert=>assert_false( ls_result-success ).
    cl_abap_unit_assert=>assert_not_initial( ls_result-error ).
  ENDMETHOD.

ENDCLASS.
