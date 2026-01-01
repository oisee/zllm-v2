*&---------------------------------------------------------------------*
*& Report ZLLM_00_TEST_CLAUDE
*&---------------------------------------------------------------------*
*& Test program for Claude API integration via $ZLLM framework
*&---------------------------------------------------------------------*
REPORT zllm_00_test_claude.

PARAMETERS: p_env TYPE string DEFAULT 'DEFAULT_CLAUDE.ENV' LOWER CASE.
PARAMETERS: p_mode TYPE char1 DEFAULT '1'.
PARAMETERS: p_prompt TYPE string DEFAULT 'Say "Hello from Claude API" and tell me your model name.' LOWER CASE.
" 1 = Direct adapter test
" 2 = Full framework test (with adapter)

CLASS lcl_test DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA: mo_llm TYPE REF TO zif_llm_00_llm_lazy.
    DATA: mo_adapter TYPE REF TO zif_llm_00_payload_adapter.

    METHODS: setup RAISING zcx_s.
    METHODS: test_config FOR TESTING RAISING zcx_s.
    METHODS: test_adapter_creation FOR TESTING RAISING zcx_s.
    METHODS: test_input_transformation FOR TESTING RAISING zcx_s.
    METHODS: test_output_transformation FOR TESTING RAISING zcx_s.
    METHODS: test_system_message_handling FOR TESTING RAISING zcx_s.
ENDCLASS.

CLASS lcl_test IMPLEMENTATION.

  METHOD setup.
    " Initialize with Claude config
    TRY.
        DATA(lo_llm_fw) = zcl_ray_00_llm=>new( 'DEFAULT_CLAUDE.ENV' ).
        mo_llm = lo_llm_fw->get_llm( ).
        mo_adapter = mo_llm->get_payload_adapter( ).
      CATCH zcx_s INTO DATA(lx_error).
        " If config not available, create mock
        DATA(ls_env) = VALUE zif_llm_00_types=>ts_env(
          api_url       = 'https://api.anthropic.com/v1/messages'
          api_key       = 'test-key'
          api_model     = 'claude-3-5-sonnet-20241022'
          api_max_token = '8192'
        ).
        mo_llm = zcl_llm_00_llm_lazy=>new( ls_env ).
        mo_adapter = mo_llm->get_payload_adapter( ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_config.
    " Test that config is properly loaded
    DATA(ls_config) = mo_llm->get_config( ).

    cl_abap_unit_assert=>assert_not_initial(
      act = ls_config-model_name
      msg = 'Model name should be set'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_config-model_type
      exp = zcl_llm_00_predictoken=>gc_llm_type-claude
      msg = 'Model type should be CLAUDE'
    ).

    cl_abap_unit_assert=>assert_not_initial(
      act = ls_config-max_token
      msg = 'Max token should be set'
    ).
  ENDMETHOD.

  METHOD test_adapter_creation.
    " Test that correct adapter is created
    cl_abap_unit_assert=>assert_bound(
      act = mo_adapter
      msg = 'Adapter should be created'
    ).

    " Check adapter type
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
      ( role = 'system' content = 'You are helpful assistant.' )
      ( role = 'user'   content = p_prompt )
    ).

    DATA(lo_request) = mo_adapter->input( lt_messages ).

    cl_abap_unit_assert=>assert_bound(
      act = lo_request
      msg = 'Request JSON should be created'
    ).

    DATA(lv_json) = lo_request->to_json( ).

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
      msg = 'Should concatenate system messages'
    ).

    " Messages array should not contain system role
    cl_abap_unit_assert=>assert_char_np(
      act = lv_json
      exp = '*"role":"system"*'
      msg = 'Messages array should not contain system role'
    ).
  ENDMETHOD.

ENDCLASS.

START-OF-SELECTION.

  TRY.
      " Initialize LLM framework with Claude config from bin
      DATA(lo_llm_fw) = zcl_ray_00_llm=>new( p_env ).
      DATA(lo_llm) = lo_llm_fw->get_llm( ).

      " Prepare output data
      DATA(ls_config) = lo_llm->get_config( ).

      DATA lt_config_output TYPE TABLE OF string.
      APPEND |Test Mode: { COND #( WHEN p_mode = '1' THEN 'Direct Claude Adapter'
                                     WHEN p_mode = '2' THEN 'Full Framework (with Adapter)'
                                     ELSE 'Unknown' ) }| TO lt_config_output.
      APPEND |Model Name: { ls_config-model_name }| TO lt_config_output.
      APPEND |Model Type: { ls_config-model_type }| TO lt_config_output.
      APPEND |Max Token:  { ls_config-max_token }| TO lt_config_output.

      DATA lv_request_json TYPE string.
      DATA lo_response TYPE REF TO zif_llm_00_llm_response.
      DATA lv_answer TYPE string.

      CASE p_mode.
        WHEN '1'.
          " ═══════════════════════════════════════════════════════
          " Mode 1: Direct test with Claude adapter
          " ═══════════════════════════════════════════════════════

          " Create messages
          DATA(lt_messages) = VALUE zif_llm_00_types=>tt_message_in(
            ( role = 'system' content = 'You are a helpful AI assistant.' )
            ( role = 'user'   content = 'Say "Hello from Claude!" and then tell me your model name in one sentence.' )
          ).

          " Get adapter and transform
          DATA(lo_adapter) = lo_llm->get_payload_adapter( ).
          DATA(lo_claude_request) = lo_adapter->input( lt_messages ).
          lv_request_json = lo_claude_request->to_json( ).

          " Execute query using the transformed Claude request
          lo_response = lo_llm->q( lo_claude_request ).
          lv_answer = lo_llm->a( lo_response ).

        WHEN '2'.
          " ═══════════════════════════════════════════════════════
          " Mode 2: Full framework test (messages → adapter → API)
          " ═══════════════════════════════════════════════════════

          " Create generic messages (framework will use adapter)
          lt_messages = VALUE #(
            ( role = 'system' content = 'You are a helpful AI assistant.' )
            ( role = 'user'   content = 'Say "Hello from Claude!" and then tell me your model name in one sentence.' )
          ).

          " Transform via adapter
          lo_adapter = lo_llm->get_payload_adapter( ).
          lo_claude_request = lo_adapter->input( lt_messages ).
          lv_request_json = lo_claude_request->to_json( ).

          " Execute via framework
          lo_response = lo_llm->q( lo_claude_request ).
          lv_answer = lo_llm->a( lo_response ).

      ENDCASE.

      " Prepare complete output
      DATA lt_output TYPE TABLE OF string.
      APPEND '═══════════════════════════════════════════════════════' TO lt_output.
      APPEND 'Claude API Test Results' TO lt_output.
      APPEND '═══════════════════════════════════════════════════════' TO lt_output.
      APPEND '' TO lt_output.
      APPEND 'Configuration:' TO lt_output.
      APPEND LINES OF lt_config_output TO lt_output.
      APPEND '' TO lt_output.
      APPEND '───────────────────────────────────────────────────────' TO lt_output.
      APPEND 'Request JSON (after adapter transformation):' TO lt_output.
      APPEND lv_request_json TO lt_output.
      APPEND '' TO lt_output.
      APPEND '───────────────────────────────────────────────────────' TO lt_output.
      APPEND 'Claude Response:' TO lt_output.
      APPEND lv_answer TO lt_output.
      APPEND '───────────────────────────────────────────────────────' TO lt_output.
      APPEND '' TO lt_output.
      APPEND '✓ Test completed successfully!' TO lt_output.

      " Display using cl_demo_output
      cl_demo_output=>display( lt_output ).

    CATCH zcx_s INTO DATA(lx_error).
      DATA lt_error TYPE TABLE OF string.
      APPEND '✗ Error occurred:' TO lt_error.
      APPEND lx_error->get_text( ) TO lt_error.
      cl_demo_output=>display( lt_error ).

  ENDTRY.
