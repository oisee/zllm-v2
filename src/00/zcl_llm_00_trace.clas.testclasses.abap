*"* use this source file for your ABAP unit test classes
CLASS ltcl_trace DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_trace TYPE REF TO zcl_llm_00_trace.

    METHODS setup.
    METHODS test_in_out FOR TESTING.
    METHODS test_tool_call FOR TESTING.
    METHODS test_tool_result FOR TESTING.
    METHODS test_error FOR TESTING.
    METHODS test_level_filtering FOR TESTING.
    METHODS test_clear FOR TESTING.
    METHODS test_set_get_level FOR TESTING.
    METHODS test_auto_generate_id FOR TESTING.
ENDCLASS.

CLASS ltcl_trace IMPLEMENTATION.

  METHOD setup.
    mo_trace = zcl_llm_00_trace=>new( iv_level = 3 ).  " All levels
  ENDMETHOD.

  METHOD test_in_out.
    " Test basic in/out tracing
    mo_trace->in( iv_ = 'Hello' iv_id = 'user' ).
    mo_trace->out( iv_ = 'World' iv_id = 'assistant' ).

    DATA(lt_entries) = mo_trace->get_entries( ).

    cl_abap_unit_assert=>assert_equals(
      act = lines( lt_entries )
      exp = 2
      msg = 'Should have 2 entries'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-direction
      exp = zif_llm_00_trace=>c_direction-in
      msg = 'First entry should be IN'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 2 ]-direction
      exp = zif_llm_00_trace=>c_direction-out
      msg = 'Second entry should be OUT'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-content
      exp = 'Hello'
      msg = 'Content should match'
    ).
  ENDMETHOD.

  METHOD test_tool_call.
    " Test tool call tracing
    mo_trace->tool_call(
      iv_tool_name = 'RFC_SYSTEM_INFO'
      iv_arguments = '{"param":"value"}'
      iv_call_id   = 'call_001'
    ).

    DATA(lt_entries) = mo_trace->get_entries( ).

    cl_abap_unit_assert=>assert_equals(
      act = lines( lt_entries )
      exp = 1
      msg = 'Should have 1 entry'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-direction
      exp = zif_llm_00_trace=>c_direction-tool_call
      msg = 'Should be TOOL_CALL'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-id
      exp = 'call_001'
      msg = 'Call ID should match'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-content
      exp = 'RFC_SYSTEM_INFO'
      msg = 'Tool name should be in content'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-metadata
      exp = '{"param":"value"}'
      msg = 'Arguments should be in metadata'
    ).
  ENDMETHOD.

  METHOD test_tool_result.
    " Test tool result tracing
    mo_trace->tool_result(
      iv_call_id  = 'call_001'
      iv_success  = abap_true
      iv_result   = '{"data":"result"}'
      iv_duration = 150
    ).

    DATA(lt_entries) = mo_trace->get_entries( ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-direction
      exp = zif_llm_00_trace=>c_direction-tool_result
      msg = 'Should be TOOL_RESULT'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-duration
      exp = 150
      msg = 'Duration should be 150'
    ).

    cl_abap_unit_assert=>assert_true(
      act = boolc( lt_entries[ 1 ]-metadata CS 'true' )
      msg = 'Metadata should contain success:true'
    ).
  ENDMETHOD.

  METHOD test_error.
    " Test error tracing
    mo_trace->error(
      iv_context = 'LLM call'
      iv_error   = 'Connection failed'
    ).

    DATA(lt_entries) = mo_trace->get_entries( ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-direction
      exp = zif_llm_00_trace=>c_direction-error
      msg = 'Should be ERROR'
    ).

    cl_abap_unit_assert=>assert_true(
      act = boolc( lt_entries[ 1 ]-content CS 'Connection failed' )
      msg = 'Content should contain error message'
    ).
  ENDMETHOD.

  METHOD test_level_filtering.
    " Test that higher level entries are filtered out
    DATA(lo_trace_basic) = zcl_llm_00_trace=>new( iv_level = 1 ).

    " Level 1 (basic) should be recorded
    lo_trace_basic->in( 'Test' ).

    " Level 2 (tools) should be filtered
    lo_trace_basic->tool_call( iv_tool_name = 'TEST' iv_arguments = '{}' ).

    DATA(lt_entries) = lo_trace_basic->get_entries( ).

    cl_abap_unit_assert=>assert_equals(
      act = lines( lt_entries )
      exp = 1
      msg = 'Only level 1 entry should be recorded'
    ).
  ENDMETHOD.

  METHOD test_clear.
    " Test clear functionality
    mo_trace->in( 'Test1' ).
    mo_trace->out( 'Test2' ).

    cl_abap_unit_assert=>assert_equals(
      act = lines( mo_trace->get_entries( ) )
      exp = 2
      msg = 'Should have 2 entries before clear'
    ).

    mo_trace->clear( ).

    cl_abap_unit_assert=>assert_equals(
      act = lines( mo_trace->get_entries( ) )
      exp = 0
      msg = 'Should have 0 entries after clear'
    ).
  ENDMETHOD.

  METHOD test_set_get_level.
    " Test level setter and getter
    DATA(lo_trace) = zcl_llm_00_trace=>new( iv_level = 1 ).

    cl_abap_unit_assert=>assert_equals(
      act = lo_trace->get_level( )
      exp = 1
      msg = 'Initial level should be 1'
    ).

    lo_trace->set_level( 3 ).

    cl_abap_unit_assert=>assert_equals(
      act = lo_trace->get_level( )
      exp = 3
      msg = 'Level should be 3 after set'
    ).
  ENDMETHOD.

  METHOD test_auto_generate_id.
    " Test auto-generation of call IDs
    mo_trace->tool_call( iv_tool_name = 'TEST1' iv_arguments = '{}' ).
    mo_trace->tool_call( iv_tool_name = 'TEST2' iv_arguments = '{}' ).

    DATA(lt_entries) = mo_trace->get_entries( ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 1 ]-id
      exp = 'call_1'
      msg = 'First auto-ID should be call_1'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = lt_entries[ 2 ]-id
      exp = 'call_2'
      msg = 'Second auto-ID should be call_2'
    ).
  ENDMETHOD.

ENDCLASS.
