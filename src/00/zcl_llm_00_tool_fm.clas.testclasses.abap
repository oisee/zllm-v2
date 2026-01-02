*"* use this source file for your ABAP unit test classes
CLASS ltcl_tool_fm DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS test_create_valid_fm FOR TESTING.
    METHODS test_create_invalid_fm FOR TESTING.
    METHODS test_get_name FOR TESTING.
    METHODS test_get_description_auto FOR TESTING.
    METHODS test_get_description_custom FOR TESTING.
    METHODS test_get_definition FOR TESTING.
    METHODS test_get_json_schema FOR TESTING.
    METHODS test_invoke_rfc_ping FOR TESTING.
    METHODS test_invoke_system_info FOR TESTING.
    METHODS test_trace_integration FOR TESTING.
ENDCLASS.

CLASS ltcl_tool_fm IMPLEMENTATION.

  METHOD test_create_valid_fm.
    " Test creating wrapper for existing FM
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( 'RFC_PING' ).
        cl_abap_unit_assert=>assert_bound( lo_tool ).
      CATCH zcx_s INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_create_invalid_fm.
    " Test creating wrapper for non-existing FM
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( 'NONEXISTENT_FM_ZZZZZ' ).
        cl_abap_unit_assert=>fail( 'Should have raised exception' ).
      CATCH zcx_s.
        " Expected
    ENDTRY.
  ENDMETHOD.

  METHOD test_get_name.
    " Test get_name returns FM name
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( 'RFC_PING' ).
        cl_abap_unit_assert=>assert_equals(
          act = lo_tool->get_name( )
          exp = 'RFC_PING'
          msg = 'Name should match FM name'
        ).
      CATCH zcx_s INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_get_description_auto.
    " Test auto-loading description from FM short text
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( 'RFC_SYSTEM_INFO' ).
        DATA(lv_desc) = lo_tool->get_description( ).
        cl_abap_unit_assert=>assert_not_initial( lv_desc ).
      CATCH zcx_s INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_get_description_custom.
    " Test custom description override
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new(
          iv_fm   = 'RFC_PING'
          iv_desc = 'Custom ping description'
        ).
        cl_abap_unit_assert=>assert_equals(
          act = lo_tool->get_description( )
          exp = 'Custom ping description'
          msg = 'Custom description should override'
        ).
      CATCH zcx_s INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_get_definition.
    " Test get_definition returns valid structure
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( 'RFC_SYSTEM_INFO' ).
        DATA(ls_def) = lo_tool->get_definition( ).

        cl_abap_unit_assert=>assert_equals(
          act = ls_def-name
          exp = 'RFC_SYSTEM_INFO'
          msg = 'Definition name should match'
        ).
        cl_abap_unit_assert=>assert_not_initial(
          act = ls_def-description
          msg = 'Definition should have description'
        ).
      CATCH zcx_s INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_get_json_schema.
    " Test JSON schema generation
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( 'RFC_PING' ).
        DATA(lv_json) = lo_tool->get_json_schema( ).

        cl_abap_unit_assert=>assert_not_initial( lv_json ).
        cl_abap_unit_assert=>assert_true(
          act = boolc( lv_json CS 'RFC_PING' )
          msg = 'JSON should contain FM name'
        ).
      CATCH zcx_s INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_invoke_rfc_ping.
    " Test invoking RFC_PING (no parameters needed)
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( 'RFC_PING' ).
        DATA(ls_result) = lo_tool->invoke( iv_arguments = '{}' iv_call_id = 'test_001' ).

        cl_abap_unit_assert=>assert_true(
          act = ls_result-success
          msg = 'RFC_PING should succeed'
        ).
        cl_abap_unit_assert=>assert_equals(
          act = ls_result-call_id
          exp = 'test_001'
          msg = 'Call ID should match'
        ).
        cl_abap_unit_assert=>assert_true(
          act = boolc( ls_result-duration >= 0 )
          msg = 'Duration should be non-negative'
        ).
      CATCH zcx_s INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_invoke_system_info.
    " Test invoking RFC_SYSTEM_INFO
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( 'RFC_SYSTEM_INFO' ).
        DATA(ls_result) = lo_tool->invoke( iv_arguments = '{}' ).

        cl_abap_unit_assert=>assert_true(
          act = ls_result-success
          msg = 'RFC_SYSTEM_INFO should succeed'
        ).
        cl_abap_unit_assert=>assert_not_initial(
          act = ls_result-output
          msg = 'Should have output'
        ).
        " Output should contain RFCSI_EXPORT with system info
        cl_abap_unit_assert=>assert_true(
          act = boolc( ls_result-output CS 'RFCSI_EXPORT' )
          msg = 'Output should contain RFCSI_EXPORT'
        ).
      CATCH zcx_s INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_trace_integration.
    " Test trace handler integration
    TRY.
        DATA(lo_trace) = zcl_llm_00_trace=>new( iv_level = 3 ).
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( 'RFC_PING' ).
        lo_tool->set_trace( lo_trace ).

        lo_tool->invoke( iv_arguments = '{}' iv_call_id = 'trace_test' ).

        DATA(lt_entries) = lo_trace->get_entries( ).

        cl_abap_unit_assert=>assert_equals(
          act = lines( lt_entries )
          exp = 2
          msg = 'Should have tool_call and tool_result entries'
        ).
        cl_abap_unit_assert=>assert_equals(
          act = lt_entries[ 1 ]-direction
          exp = zif_llm_00_trace=>c_direction-tool_call
          msg = 'First entry should be tool_call'
        ).
        cl_abap_unit_assert=>assert_equals(
          act = lt_entries[ 2 ]-direction
          exp = zif_llm_00_trace=>c_direction-tool_result
          msg = 'Second entry should be tool_result'
        ).
      CATCH zcx_s INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
