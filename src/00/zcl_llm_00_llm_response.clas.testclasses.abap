*"* use this source file for your ABAP unit test classes
CLASS ltcl_apc_context_detection DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS test_not_in_apc_context FOR TESTING.
    METHODS test_detection_logic FOR TESTING.
ENDCLASS.

CLASS ltcl_apc_context_detection IMPLEMENTATION.

  METHOD test_not_in_apc_context.
    " When called from unit test, should NOT detect APC context
    DATA(lv_result) = zcl_llm_00_llm_response=>is_apc_context( ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_result
      exp = abap_false
      msg = 'Should return false when not in APC context'
    ).
  ENDMETHOD.

  METHOD test_detection_logic.
    " Test that the detection checks for expected patterns
    " This test verifies the method exists and can be called
    " The actual APC detection happens at runtime in WebSocket context

    " Call multiple times to ensure stability
    DO 3 TIMES.
      DATA(lv_result) = zcl_llm_00_llm_response=>is_apc_context( ).
      cl_abap_unit_assert=>assert_equals(
        act = lv_result
        exp = abap_false
        msg = |Iteration { sy-index }: Should be consistent|
      ).
    ENDDO.
  ENDMETHOD.

ENDCLASS.

CLASS ltcl_cached_response DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS test_cached_value_returned FOR TESTING.
    METHODS test_key_returned FOR TESTING.
ENDCLASS.

CLASS ltcl_cached_response IMPLEMENTATION.

  METHOD test_cached_value_returned.
    " Test that when a value is provided, it's returned without HTTP call
    DATA(lo_response) = zcl_llm_00_llm_response=>new(
      iv_k = 'test-key'
      iv_v = 'cached-response-value'
    ).

    " Should return the cached value
    DATA(lv_value) = lo_response->v( ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_value
      exp = 'cached-response-value'
      msg = 'Should return the pre-set value'
    ).
  ENDMETHOD.

  METHOD test_key_returned.
    " Test that key is returned correctly
    DATA(lo_response) = zcl_llm_00_llm_response=>new(
      iv_k = 'my-cache-key'
      iv_v = 'some-value'
    ).

    DATA(lv_key) = lo_response->k( ).

    cl_abap_unit_assert=>assert_equals(
      act = lv_key
      exp = 'my-cache-key'
      msg = 'Should return the cache key'
    ).
  ENDMETHOD.

ENDCLASS.
