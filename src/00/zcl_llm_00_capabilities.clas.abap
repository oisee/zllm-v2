CLASS zcl_llm_00_capabilities DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_capabilities.

    ALIASES ts_capabilities  FOR zif_llm_00_capabilities~ts_capabilities.
    ALIASES get_capabilities FOR zif_llm_00_capabilities~get_capabilities.
    ALIASES supports_tools   FOR zif_llm_00_capabilities~supports_tools.
    ALIASES supports_json    FOR zif_llm_00_capabilities~supports_json.
    ALIASES supports_vision  FOR zif_llm_00_capabilities~supports_vision.
    ALIASES get_model_family FOR zif_llm_00_capabilities~get_model_family.

    CLASS-METHODS new
      IMPORTING iv_model_name TYPE string
      RETURNING VALUE(ro_)    TYPE REF TO zcl_llm_00_capabilities.

    METHODS constructor
      IMPORTING iv_model_name TYPE string.

  PRIVATE SECTION.
    DATA ms_capabilities TYPE ts_capabilities.
    DATA mv_detected     TYPE abap_bool.

    METHODS detect_capabilities.
    METHODS detect_model_family
      RETURNING VALUE(rv_) TYPE string.

    METHODS set_claude_capabilities.
    METHODS set_gpt_capabilities.
    METHODS set_o1_capabilities.
    METHODS set_gemini_capabilities.
    METHODS set_mistral_capabilities.
    METHODS set_ollama_capabilities.
    METHODS set_unknown_capabilities.

ENDCLASS.


CLASS zcl_llm_00_capabilities IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #( iv_model_name ).
  ENDMETHOD.

  METHOD constructor.
    ms_capabilities-model_name = iv_model_name.
    detect_capabilities( ).
  ENDMETHOD.

  METHOD zif_llm_00_capabilities~get_capabilities.
    rs_ = ms_capabilities.
  ENDMETHOD.

  METHOD zif_llm_00_capabilities~supports_tools.
    rv_ = ms_capabilities-supports_tools.
  ENDMETHOD.

  METHOD zif_llm_00_capabilities~supports_json.
    rv_ = ms_capabilities-supports_json_mode.
  ENDMETHOD.

  METHOD zif_llm_00_capabilities~supports_vision.
    rv_ = ms_capabilities-supports_vision.
  ENDMETHOD.

  METHOD zif_llm_00_capabilities~get_model_family.
    rv_ = ms_capabilities-model_family.
  ENDMETHOD.

  METHOD detect_capabilities.
    CHECK mv_detected = abap_false.

    ms_capabilities-model_family = detect_model_family( ).

    CASE ms_capabilities-model_family.
      WHEN 'claude'.
        set_claude_capabilities( ).
      WHEN 'gpt'.
        set_gpt_capabilities( ).
      WHEN 'o1'.
        set_o1_capabilities( ).
      WHEN 'gemini'.
        set_gemini_capabilities( ).
      WHEN 'mistral'.
        set_mistral_capabilities( ).
      WHEN 'ollama'.
        set_ollama_capabilities( ).
      WHEN OTHERS.
        set_unknown_capabilities( ).
    ENDCASE.

    mv_detected = abap_true.
  ENDMETHOD.

  METHOD detect_model_family.
    DATA(lv_model) = to_lower( ms_capabilities-model_name ).

    " Claude models: claude-3-opus, claude-3-sonnet, claude-3-haiku, claude-3-5-*
    IF lv_model CP '*claude*'.
      rv_ = 'claude'.
      RETURN.
    ENDIF.

    " OpenAI o1 models (special - no streaming, no tools currently)
    IF lv_model CP 'o1*' OR lv_model CP '*o1-*'.
      rv_ = 'o1'.
      RETURN.
    ENDIF.

    " OpenAI GPT models: gpt-4*, gpt-3.5*
    IF lv_model CP 'gpt-*' OR lv_model CP '*gpt4*'.
      rv_ = 'gpt'.
      RETURN.
    ENDIF.

    " Google Gemini
    IF lv_model CP '*gemini*'.
      rv_ = 'gemini'.
      RETURN.
    ENDIF.

    " Mistral models
    IF lv_model CP '*mistral*' OR lv_model CP '*mixtral*'.
      rv_ = 'mistral'.
      RETURN.
    ENDIF.

    " Known Ollama models (with or without :tag suffix)
    IF lv_model CS ':'
    OR lv_model CP '*llama*'
    OR lv_model CP '*devstral*'
    OR lv_model CP '*mistral*'
    OR lv_model CP '*qwen*'
    OR lv_model CP '*nemotron*'
    OR lv_model CP '*ministral*'
    OR lv_model CP '*phi*'
    OR lv_model CP '*deepseek*'
    OR lv_model CP '*codellama*'.
      rv_ = 'ollama'.
      RETURN.
    ENDIF.

    rv_ = 'unknown'.
  ENDMETHOD.

  METHOD set_claude_capabilities.
    ms_capabilities-supports_json_mode = abap_true.
    ms_capabilities-supports_tools     = abap_true.
    ms_capabilities-supports_vision    = abap_true.
    ms_capabilities-supports_streaming = abap_true.

    DATA(lv_model) = to_lower( ms_capabilities-model_name ).

    " Claude 3.5 Sonnet - largest context
    IF lv_model CP '*claude-3-5*' OR lv_model CP '*claude-3.5*'.
      ms_capabilities-max_context_tokens = 200000.
      ms_capabilities-max_output_tokens  = 8192.
    " Claude 3 Opus
    ELSEIF lv_model CP '*opus*'.
      ms_capabilities-max_context_tokens = 200000.
      ms_capabilities-max_output_tokens  = 4096.
    " Claude 3 Sonnet/Haiku
    ELSE.
      ms_capabilities-max_context_tokens = 200000.
      ms_capabilities-max_output_tokens  = 4096.
    ENDIF.
  ENDMETHOD.

  METHOD set_gpt_capabilities.
    ms_capabilities-supports_json_mode = abap_true.
    ms_capabilities-supports_tools     = abap_true.
    ms_capabilities-supports_streaming = abap_true.

    DATA(lv_model) = to_lower( ms_capabilities-model_name ).

    " GPT-4 Vision models
    IF lv_model CP '*vision*' OR lv_model CP '*gpt-4o*'.
      ms_capabilities-supports_vision = abap_true.
    ELSE.
      ms_capabilities-supports_vision = abap_false.
    ENDIF.

    " GPT-4 Turbo / GPT-4o
    IF lv_model CP '*turbo*' OR lv_model CP '*gpt-4o*'.
      ms_capabilities-max_context_tokens = 128000.
      ms_capabilities-max_output_tokens  = 4096.
    " GPT-4 32k
    ELSEIF lv_model CP '*32k*'.
      ms_capabilities-max_context_tokens = 32768.
      ms_capabilities-max_output_tokens  = 4096.
    " GPT-4 standard
    ELSEIF lv_model CP '*gpt-4*'.
      ms_capabilities-max_context_tokens = 8192.
      ms_capabilities-max_output_tokens  = 4096.
    " GPT-3.5
    ELSE.
      ms_capabilities-max_context_tokens = 16385.
      ms_capabilities-max_output_tokens  = 4096.
    ENDIF.
  ENDMETHOD.

  METHOD set_o1_capabilities.
    " o1 models have limited capabilities currently
    ms_capabilities-supports_json_mode = abap_false.
    ms_capabilities-supports_tools     = abap_false.
    ms_capabilities-supports_vision    = abap_false.
    ms_capabilities-supports_streaming = abap_false.
    ms_capabilities-max_context_tokens = 128000.
    ms_capabilities-max_output_tokens  = 65536.
  ENDMETHOD.

  METHOD set_gemini_capabilities.
    ms_capabilities-supports_json_mode = abap_true.
    ms_capabilities-supports_tools     = abap_true.
    ms_capabilities-supports_vision    = abap_true.
    ms_capabilities-supports_streaming = abap_true.
    ms_capabilities-max_context_tokens = 1000000.
    ms_capabilities-max_output_tokens  = 8192.
  ENDMETHOD.

  METHOD set_mistral_capabilities.
    ms_capabilities-supports_json_mode = abap_true.
    ms_capabilities-supports_tools     = abap_true.
    ms_capabilities-supports_vision    = abap_false.
    ms_capabilities-supports_streaming = abap_true.
    ms_capabilities-max_context_tokens = 32000.
    ms_capabilities-max_output_tokens  = 4096.
  ENDMETHOD.

  METHOD set_ollama_capabilities.
    " Ollama - check if model supports tools
    DATA(lv_model) = to_lower( ms_capabilities-model_name ).

    " Models with good tool calling support
    IF lv_model CP '*llama3*' OR lv_model CP '*llama-3*'
    OR lv_model CP '*mistral*' OR lv_model CP '*mixtral*'
    OR lv_model CP '*qwen*'
    OR lv_model CP '*devstral*'
    OR lv_model CP '*gpt-oss*'
    OR lv_model CP '*ministral*'
    OR lv_model CP '*nemotron*'.
      ms_capabilities-supports_tools = abap_true.
    ELSE.
      ms_capabilities-supports_tools = abap_false.
    ENDIF.

    ms_capabilities-supports_json_mode = abap_true.
    ms_capabilities-supports_vision    = abap_false.
    ms_capabilities-supports_streaming = abap_true.
    ms_capabilities-max_context_tokens = 8192.
    ms_capabilities-max_output_tokens  = 4096.
  ENDMETHOD.

  METHOD set_unknown_capabilities.
    " Conservative fallback for unknown models
    ms_capabilities-supports_json_mode = abap_false.
    ms_capabilities-supports_tools     = abap_false.
    ms_capabilities-supports_vision    = abap_false.
    ms_capabilities-supports_streaming = abap_true.
    ms_capabilities-max_context_tokens = 4096.
    ms_capabilities-max_output_tokens  = 2048.
  ENDMETHOD.

ENDCLASS.
