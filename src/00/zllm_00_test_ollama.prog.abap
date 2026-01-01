*&---------------------------------------------------------------------*
*& Report ZLLM_00_TEST_OLLAMA
*&---------------------------------------------------------------------*
*& Test program for Ollama (OpenAI-compatible) integration
*&---------------------------------------------------------------------*
REPORT zllm_00_test_ollama.

PARAMETERS: p_env    TYPE string DEFAULT 'OLLAMA_GPT-OSS.ENV' LOWER CASE.
PARAMETERS: p_prompt TYPE string DEFAULT 'Say "Hello from Ollama!" and tell me your model name.' LOWER CASE.

START-OF-SELECTION.

  TRY.
      " Initialize LLM framework with Ollama config from bin
      DATA(lo_llm_fw) = zcl_ray_00_llm=>new( p_env ).
      DATA(lo_llm) = lo_llm_fw->get_llm( ).

      " Prepare output data
      DATA(ls_config) = lo_llm->get_config( ).

      DATA lt_config_output TYPE TABLE OF string.
      APPEND |Model Name: { ls_config-model_name }| TO lt_config_output.
      APPEND |Model Type: { ls_config-model_type }| TO lt_config_output.
      APPEND |Max Token:  { ls_config-max_token }| TO lt_config_output.

      " Create test messages using OpenAI format (Ollama compatible)
      DATA(lt_messages) = VALUE zif_llm_00_types=>tt_message_in(
        ( role = 'system' content = 'You are a helpful AI assistant.' )
        ( role = 'user'   content = p_prompt )
      ).

      " Get adapter and transform (will use GPT adapter for Ollama)
      DATA(lo_adapter) = lo_llm->get_payload_adapter( ).
      DATA(lo_request) = lo_adapter->input( lt_messages ).
      DATA(lv_request_json) = lo_request->to_json( ).

      " Execute query
      DATA(lo_response) = lo_llm->q( lo_request ).
      DATA(lv_answer) = lo_llm->a( lo_response ).

      " Prepare complete output
      DATA lt_output TYPE TABLE OF string.
      APPEND '═══════════════════════════════════════════════════════' TO lt_output.
      APPEND 'Ollama API Test Results' TO lt_output.
      APPEND '═══════════════════════════════════════════════════════' TO lt_output.
      APPEND '' TO lt_output.
      APPEND 'Configuration:' TO lt_output.
      APPEND LINES OF lt_config_output TO lt_output.
      APPEND '' TO lt_output.
      APPEND '───────────────────────────────────────────────────────' TO lt_output.
      APPEND 'Request JSON (OpenAI-compatible format):' TO lt_output.
      APPEND lv_request_json TO lt_output.
      APPEND '' TO lt_output.
      APPEND '───────────────────────────────────────────────────────' TO lt_output.
      APPEND 'Ollama Response:' TO lt_output.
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
