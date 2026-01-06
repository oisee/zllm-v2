*"* use this source file for your ABAP unit test classes
CLASS ltcl_game_tool DEFINITION FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_cut TYPE REF TO zcl_llm_00_agent_t_game.

    METHODS setup.
    METHODS test_get_name FOR TESTING.
    METHODS test_get_description FOR TESTING.
    METHODS test_is_running_no_zmachine FOR TESTING.
    METHODS test_get_move_count_initial FOR TESTING.
    METHODS test_get_output_clears FOR TESTING.
    METHODS test_get_transcript_empty FOR TESTING.

ENDCLASS.

CLASS ltcl_game_tool IMPLEMENTATION.

  METHOD setup.
    mo_cut = NEW #( ).
  ENDMETHOD.

  METHOD test_get_name.
    cl_abap_unit_assert=>assert_equals(
      exp = 'game'
      act = mo_cut->zif_llm_00_tool~get_name( )
    ).
  ENDMETHOD.

  METHOD test_get_description.
    DATA(lv_desc) = mo_cut->zif_llm_00_tool~get_description( ).
    cl_abap_unit_assert=>assert_not_initial( lv_desc ).
    cl_abap_unit_assert=>assert_true( xsdbool( lv_desc CS 'text adventure' ) ).
  ENDMETHOD.

  METHOD test_is_running_no_zmachine.
    " Without Z-Machine attached, should return false
    cl_abap_unit_assert=>assert_false( mo_cut->is_running( ) ).
  ENDMETHOD.

  METHOD test_get_move_count_initial.
    cl_abap_unit_assert=>assert_equals(
      exp = 0
      act = mo_cut->get_move_count( )
    ).
  ENDMETHOD.

  METHOD test_get_output_clears.
    " get_output should clear the buffer after returning
    DATA(lv_out1) = mo_cut->get_output( ).
    DATA(lv_out2) = mo_cut->get_output( ).
    cl_abap_unit_assert=>assert_initial( lv_out1 ).
    cl_abap_unit_assert=>assert_initial( lv_out2 ).
  ENDMETHOD.

  METHOD test_get_transcript_empty.
    DATA(lt_transcript) = mo_cut->get_transcript( ).
    cl_abap_unit_assert=>assert_initial( lt_transcript ).
  ENDMETHOD.

ENDCLASS.
