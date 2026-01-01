*"* use this source file for your ABAP unit test classes
CLASS ltcl_claude_adapter DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA: mo_llm TYPE REF TO zif_llm_00_llm_lazy.
    DATA: mo_adapter TYPE REF TO zif_llm_00_payload_adapter.

    METHODS: setup RAISING zcx_s.
    METHODS: test_adapter_creation FOR TESTING RAISING zcx_s.
    METHODS: test_input_transformation FOR TESTING RAISING zcx_s.
    METHODS: test_output_transformation FOR TESTING RAISING zcx_s.
    METHODS: test_system_message_handling FOR TESTING RAISING zcx_s.
    METHODS: test_json_mode FOR TESTING RAISING zcx_s.
    METHODS: test_multiple_content_blocks FOR TESTING RAISING zcx_s.
ENDCLASS.


CLASS ltcl_claude_adapter IMPLEMENTATION.

  METHOD setup.
    " Create mock LLM with Claude configuration
    DATA(ls_env) = VALUE zif_llm_00_types=>ts_env(
      api_url       = 'https://api.anthropic.com/v1/messages'
      api_key       = 'test-key'
      api_model     = 'claude-3-5-sonnet-20241022'
      api_max_token = '8192'
    ).
    mo_llm = zcl_llm_00_llm_lazy=>new( ls_env ).
    mo_adapter = zcl_llm_00_payload_adapter_cl=>new( mo_llm ).
  ENDMETHOD.

  METHOD test_adapter_creation.
    " Test that adapter is created correctly
    cl_abap_unit_assert=>assert_bound(
      act = mo_adapter
      msg = 'Adapter should be created'
    ).

    " Check it's the right type
    DATA lo_claude_adapter TYPE REF TO zcl_llm_00_payload_adapter_cl.
    TRY.
        lo_claude_adapter ?= mo_adapter.
        cl_abap_unit_assert=>assert_bound(
          act = lo_claude_adapter
          msg = 'Should be Claude adapter instance'
        ).
      CATCH cx_sy_move_cast_error.
        cl_abap_unit_assert=>fail( 'Wrong adapter type created' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_input_transformation.
    " Test input message transformation
    DATA(lt_messages) = VALUE zif_llm_00_types=>tt_message_in(
      ( role = 'system' content = 'You are helpful.' )
      ( role = 'user'   content = 'Hello!' )
    ).

    DATA(lo_request) = mo_adapter->input( lt_messages ).

    cl_abap_unit_assert=>assert_bound(
      act = lo_request
      msg = 'Request JSON should be created'
    ).

    DATA(lv_json) = lo_request->to_json( ).

    " Verify Claude-specific structure
    cl_abap_unit_assert=>assert_char_cp(
      act = lv_json
      exp = '*"system"*'
      msg = 'Should contain system field'
    ).

    cl_abap_unit_assert=>assert_char_cp(
      act = lv_json
      exp = '*"messages"*'
      msg = 'Should contain messages array'
    ).

    cl_abap_unit_assert=>assert_char_cp(
      act = lv_json
      exp = '*"max_tokens"*'
      msg = 'Should contain max_tokens (required for Claude)'
    ).

    cl_abap_unit_assert=>assert_char_cp(
      act = lv_json
      exp = '*claude-3-5-sonnet-20241022*'
      msg = 'Should contain model name'
    ).
  ENDMETHOD.

  METHOD test_output_transformation.
    " Test output transformation
    DATA(lv_response_json) =
      '{"id":"msg_01","type":"message","role":"assistant",' &&
      '"content":[{"type":"text","text":"Hello from Claude!"}],' &&
      '"model":"claude-3-5-sonnet-20241022","stop_reason":"end_turn",' &&
      '"usage":{"input_tokens":10,"output_tokens":5}}'.

    DATA(lv_result) = mo_adapter->output( lv_response_json ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = 'Hello from Claude!'
      msg = 'Should extract text from content array'
    ).
  ENDMETHOD.

  METHOD test_system_message_handling.
    " Test that system message is separated from messages array
    DATA(lt_messages) = VALUE zif_llm_00_types=>tt_message_in(
      ( role = 'system' content = 'System instruction 1.' )
      ( role = 'system' content = 'System instruction 2.' )
      ( role = 'user'   content = 'User message.' )
    ).

    DATA(lo_request) = mo_adapter->input( lt_messages ).
    DATA(lv_json) = lo_request->to_json( ).

    " Should concatenate multiple system messages
    cl_abap_unit_assert=>assert_char_cp(
      act = lv_json
      exp = '*System instruction 1*System instruction 2*'
      msg = 'Should concatenate system messages with newlines'
    ).
  ENDMETHOD.

  METHOD test_json_mode.
    " Test JSON mode flag adds instruction to system message
    DATA(lt_messages) = VALUE zif_llm_00_types=>tt_message_in(
      ( role = 'user' content = 'Give me JSON' )
    ).

    DATA(lo_request) = mo_adapter->input(
      it_msg  = lt_messages
      iv_json = abap_true
    ).

    DATA(lv_json) = lo_request->to_json( ).

    " Should add JSON instruction to system message
    cl_abap_unit_assert=>assert_char_cp(
      act = lv_json
      exp = '*JSON*'
      msg = 'Should add JSON instruction when iv_json=true'
    ).
  ENDMETHOD.

  METHOD test_multiple_content_blocks.
    " Test handling multiple content blocks in response
    DATA(lv_response_json) =
      '{"id":"msg_01","type":"message","role":"assistant",' &&
      '"content":[' &&
      '{"type":"text","text":"First block."},' &&
      '{"type":"text","text":"Second block."}' &&
      '],' &&
      '"model":"claude-3-5-sonnet-20241022","stop_reason":"end_turn",' &&
      '"usage":{"input_tokens":10,"output_tokens":10}}'.

    DATA(lv_result) = mo_adapter->output( lv_response_json ).

    " Should concatenate multiple text blocks
    cl_abap_unit_assert=>assert_char_cp(
      act = lv_result
      exp = '*First block*Second block*'
      msg = 'Should concatenate multiple content blocks'
    ).
  ENDMETHOD.

ENDCLASS.
