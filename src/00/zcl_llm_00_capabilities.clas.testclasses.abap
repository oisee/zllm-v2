*"* use this source file for your ABAP unit test classes
CLASS ltcl_capabilities DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS test_claude_model FOR TESTING.
    METHODS test_gpt_model FOR TESTING.
    METHODS test_o1_model FOR TESTING.
    METHODS test_gemini_model FOR TESTING.
    METHODS test_mistral_model FOR TESTING.
    METHODS test_ollama_model FOR TESTING.
    METHODS test_unknown_model FOR TESTING.
    METHODS test_supports_tools FOR TESTING.
    METHODS test_supports_json FOR TESTING.
ENDCLASS.

CLASS ltcl_capabilities IMPLEMENTATION.

  METHOD test_claude_model.
    " Test Claude model detection
    DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'claude-3-5-sonnet-20241022' ).
    DATA(ls_caps) = lo_caps->get_capabilities( ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_caps-model_family
      exp = 'claude'
      msg = 'Should detect claude family'
    ).
    cl_abap_unit_assert=>assert_true(
      act = ls_caps-supports_tools
      msg = 'Claude should support tools'
    ).
    cl_abap_unit_assert=>assert_true(
      act = ls_caps-supports_json_mode
      msg = 'Claude should support JSON mode'
    ).
    cl_abap_unit_assert=>assert_true(
      act = ls_caps-supports_vision
      msg = 'Claude should support vision'
    ).
  ENDMETHOD.

  METHOD test_gpt_model.
    " Test GPT model detection
    DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'gpt-4o' ).
    DATA(ls_caps) = lo_caps->get_capabilities( ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_caps-model_family
      exp = 'gpt'
      msg = 'Should detect gpt family'
    ).
    cl_abap_unit_assert=>assert_true(
      act = ls_caps-supports_tools
      msg = 'GPT should support tools'
    ).
  ENDMETHOD.

  METHOD test_o1_model.
    " Test O1 reasoning model detection
    DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'o1-preview' ).
    DATA(ls_caps) = lo_caps->get_capabilities( ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_caps-model_family
      exp = 'o1'
      msg = 'Should detect o1 family'
    ).
    cl_abap_unit_assert=>assert_false(
      act = ls_caps-supports_tools
      msg = 'O1 should NOT support tools'
    ).
    cl_abap_unit_assert=>assert_false(
      act = ls_caps-supports_json_mode
      msg = 'O1 should NOT support JSON mode'
    ).
  ENDMETHOD.

  METHOD test_gemini_model.
    " Test Gemini model detection
    DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'gemini-1.5-pro' ).
    DATA(ls_caps) = lo_caps->get_capabilities( ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_caps-model_family
      exp = 'gemini'
      msg = 'Should detect gemini family'
    ).
    cl_abap_unit_assert=>assert_true(
      act = ls_caps-supports_tools
      msg = 'Gemini should support tools'
    ).
  ENDMETHOD.

  METHOD test_mistral_model.
    " Test Mistral model detection
    DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'mistral-large' ).
    DATA(ls_caps) = lo_caps->get_capabilities( ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_caps-model_family
      exp = 'mistral'
      msg = 'Should detect mistral family'
    ).
    cl_abap_unit_assert=>assert_true(
      act = ls_caps-supports_tools
      msg = 'Mistral should support tools'
    ).
  ENDMETHOD.

  METHOD test_ollama_model.
    " Test Ollama local model detection (contains :)
    DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'llama3:latest' ).
    DATA(ls_caps) = lo_caps->get_capabilities( ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_caps-model_family
      exp = 'ollama'
      msg = 'Should detect ollama family'
    ).
    cl_abap_unit_assert=>assert_false(
      act = ls_caps-supports_tools
      msg = 'Ollama should NOT support tools by default'
    ).
  ENDMETHOD.

  METHOD test_unknown_model.
    " Test unknown model - fallback to minimal capabilities
    DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'some-unknown-model' ).
    DATA(ls_caps) = lo_caps->get_capabilities( ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_caps-model_family
      exp = 'unknown'
      msg = 'Should detect unknown family'
    ).
    cl_abap_unit_assert=>assert_false(
      act = ls_caps-supports_tools
      msg = 'Unknown model should NOT support tools'
    ).
  ENDMETHOD.

  METHOD test_supports_tools.
    " Test convenience method
    DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'claude-3-opus' ).

    cl_abap_unit_assert=>assert_true(
      act = lo_caps->supports_tools( )
      msg = 'supports_tools() should return true for Claude'
    ).
  ENDMETHOD.

  METHOD test_supports_json.
    " Test convenience method
    DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'gpt-4-turbo' ).

    cl_abap_unit_assert=>assert_true(
      act = lo_caps->supports_json( )
      msg = 'supports_json() should return true for GPT'
    ).
  ENDMETHOD.

ENDCLASS.
