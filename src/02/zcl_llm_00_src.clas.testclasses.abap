*"* use this source file for your ABAP unit test classes

"$. region    {
**ABAP Unit Test Code**
"This unit test class `lcl_` tests the methods of the class `zcl_llm_00_src`. The `setup` method is used to instantiate the class under test.
"Each of the other methods tests a specific method of the class under test. The `assert_equals` method of the
"`cl_abap_unit_assert` class is used to compare the actual result of the method under test with the expected result.
"If the actual result does not match the expected result, the test fails.
" $. endregion }

CLASS lcl_ DEFINITION FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    types: string_t type Zif_LLM_00_types=>string_t.
    DATA: mo_cut TYPE REF TO zcl_llm_00_src.
    METHODS test IMPORTING iv_        TYPE string
                 RETURNING VALUE(ro_) TYPE string.
    METHODS setup.
    METHODS: test_compress FOR TESTING,
      test_filter          FOR TESTING,
      test_annotate        FOR TESTING,
      test_res_to_src      FOR TESTING,
      test_src_to_str      FOR TESTING,
      test_cut_src         FOR TESTING,
      test_cut_src2        FOR TESTING,
      test_cut_src3        FOR TESTING,
      test_cut_pair        FOR TESTING,
      test_cut_same        FOR TESTING,
      test_cut_count       FOR TESTING.

ENDCLASS.

CLASS lcl_ IMPLEMENTATION.

  METHOD setup.
    mo_cut = zcl_llm_00_src=>new( ).
  ENDMETHOD.

  METHOD test_compress.
*    DATA: lt_input  TYPE string_t,
*          lt_result TYPE string_t.
*
*    APPEND 'This is a test string' TO lt_input.
*    lt_result = mo_cut->compress( lt_input ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act = lt_result[ 1 ]
*      exp = 'This is a test string'
*    ).
  ENDMETHOD.

  METHOD test_filter.
    DATA: lt_input  TYPE string_t,
          lt_result TYPE string_t.

*    APPEND 'This is a test string' TO lt_input.
*    lt_result = mo_cut->filter( lt_input ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act = lt_result[ 1 ]
*      exp = 'This is a test string'
*    ).
  ENDMETHOD.

  METHOD test_annotate.
    DATA: lt_input  TYPE string_t,
          lt_result TYPE string_t.

*    APPEND 'This is a test string' TO lt_input.
*    lt_result = mo_cut->annotate( lt_input ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act = lt_result[ 1 ]
*      exp = 'This is a test string'
*    ).
  ENDMETHOD.

  METHOD test_res_to_src.
    DATA: lv_input  TYPE string,
          lt_result TYPE string_t.

*    lv_input = 'This is a test string'.
*    lt_result = mo_cut->res_to_src( lv_input ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act = lt_result[ 1 ]
*      exp = 'This is a test string'
*    ).
  ENDMETHOD.

  METHOD test_src_to_str.
*    DATA: lt_input  TYPE string_t,
*          lv_result TYPE string.
*
*    APPEND 'This is a test string' TO lt_input.
*    lv_result = mo_cut->src_to_str( lt_input ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act = lv_result
*      exp = 'This is a test string'
*    ).
  ENDMETHOD.

  METHOD test_cut_src.
*    DATA: lt_       TYPE string_t,
*          ls_coord  TYPE zcl_llm_00_src=>ts_coord,
*          ls_result TYPE zcl_llm_00_src=>ts_cut.
*
*    lt_ = VALUE #(
*      ( `123456789A12-4567891` )
*      ( `123456789B12=4567892` )
*      ( `123456789C12№4567893` )
*      ( `123456789D12#4567894` )
*      ( `123456789E12%4567895` )
*      ( `123456789F12^4567896` )
*      ( `123456789G12&4567897` )
*    ).
*    ls_coord-s_row = 2.  "should become 3
*    ls_coord-s_col = 50. "should become 0
*    ls_coord-e_row = 3.
*    ls_coord-e_col = 10.
*    ls_result = mo_cut->cut_src(
*      it_      = lt_
*      is_coord = ls_coord
*    ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act = ls_result-cut[ 1 ]
*      exp = `123456789C`
*    ).

  ENDMETHOD.

  METHOD test_cut_src2.
*    DATA: lt_       TYPE string_t,
*          ls_coord  TYPE zcl_llm_00_src=>ts_coord,
*          ls_result TYPE zcl_llm_00_src=>ts_cut.
*
*    lt_ = VALUE #(
*      ( `123456789A1234567890` )
*      ( `123456789B1234567890` )
*      ( `123456789C1234567890` )
*      ( `123456789D1234567890` )
*      ( `123456789E1234567890` )
*      ( `123456789F1234567890` )
*      ( `123456789G1234567890` )
*    ).
*    ls_coord-s_row = 4.
*    ls_coord-s_col = 10.
*    ls_coord-e_row = 5.
*    ls_coord-e_col = 4.
*    ls_result = mo_cut->cut_src(
*      it_      = lt_
*      is_coord = ls_coord
*    ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act = ls_result-cut
*      exp = VALUE string_t(
*      ( `1234567890` )
*      ( `1234` )
*      )
*    ).
  ENDMETHOD.

  METHOD test_cut_src3.
*    DATA: lt_       TYPE string_t,
*          ls_coord  TYPE zcl_llm_00_src=>ts_coord,
*          ls_result TYPE zcl_llm_00_src=>ts_cut.
*
*    lt_ = VALUE #(
*      ( `123456789A1234567890` )
*      ( `123456789B1234567890` )
*      ( `123456789C1234567890` )
*      ( `123456789D1234567890` )
*      ( `123456789E1234567890` )
*      ( `123456789F1234567890` )
*      ( `123456789G1234567890` )
*    ).
*    ls_coord-s_row = 1.
*    ls_coord-s_col = 10.
*    ls_coord-e_row = 1.
*    ls_coord-e_col = 11.
*    ls_result = mo_cut->cut_src(
*      it_      = lt_
*      is_coord = ls_coord
*    ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act = ls_result-cut[ 1 ]
*      exp = '1'
*    ).
  ENDMETHOD.

  METHOD test_cut_pair.
    " Incl Obj:     CINC / AU
    " Incl Enc Obj: CLAS / ZCL_LLM_00_SRC
    " Main Obj:     CLAS / ZCL_LLM_00_SRC
    " Main Enc Obj: CLAS / ZCL_LLM_00_SRC
    " Include:             ZCL_LLM_00_SRC================CCAU
    " Main:                ZCL_LLM_00_SRC================CP
    DATA:lt_in TYPE string_t.
    READ REPORT 'ZCL_LLM_00_SRC================CCAU' INTO lt_in.
    DATA(ls_res) = mo_cut->cut(
*       itr_token_text = itr_token_text " token <text> (ie: method <name> )
        it_            = lt_in            " Source Code
        iv_token_start = 'METHOD'   " What token are we filtering
        iv_token_end   = 'ENDMETHOD'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = condense( ls_res-cut[ 1 ] )
      exp = 'mo_cut = zcl_llm_00_src=>new( ).'
    ).

  ENDMETHOD.

  METHOD test_cut_same.
    " Incl Obj:     CINC / AU
    " Incl Enc Obj: CLAS / ZCL_LLM_00_SRC
    " Main Obj:     CLAS / ZCL_LLM_00_SRC
    " Main Enc Obj: CLAS / ZCL_LLM_00_SRC
    " Include:             ZCL_LLM_00_SRC================CCAU
    " Main:                ZCL_LLM_00_SRC================CP
    DATA:lt_in TYPE string_t.
    READ REPORT 'ZCL_LLM_00_SRC================CCAU' INTO lt_in.
    DATA(ls_res) = mo_cut->cut(
*       itr_token_text = itr_token_text " token <text> (ie: method <name> )
        it_            = lt_in            " Source Code
        iv_token_start = 'METHODS'   " What token are we filtering
        iv_token_end   = 'METHODS'
    ).

    cl_abap_unit_assert=>assert_equals(
      act = condense( ls_res-cut[ 1 ] )
      exp = 'METHODS test IMPORTING iv_        TYPE string.'
    ).

  ENDMETHOD.

  METHOD test_cut_count.
*    " Incl Obj:     CINC / AU
*    " Incl Enc Obj: CLAS / ZCL_LLM_00_SRC
*    " Main Obj:     CLAS / ZCL_LLM_00_SRC
*    " Main Enc Obj: CLAS / ZCL_LLM_00_SRC
*    " Include:             ZCL_LLM_00_SRC================CCAU
*    " Main:                ZCL_LLM_00_SRC================CP
*    DATA:lt_in TYPE string_t.
*    READ REPORT 'ZCL_LLM_00_SRC================CCAU' INTO lt_in.
*    DATA(lv_) = mo_cut->cut_count(
**       itr_token_text = itr_token_text " token <text> (ie: method <name> )
*        it_            = lt_in            " Source Code
*        iv_token_start = 'METHOD'   " What token are we filtering
*        iv_token_end   = 'ENDMETHOD'
*    ).
*
  ENDMETHOD.

  METHOD test.

  ENDMETHOD.
ENDCLASS.
