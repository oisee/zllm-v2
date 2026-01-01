*"* use this source file for your ABAP unit test classes
CLASS lcl_ DEFINITION DEFERRED.
CLASS zcl_llm_00_graph DEFINITION LOCAL FRIENDS lcl_.

CLASS lcl_ DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS
.
  PRIVATE SECTION.
    DATA:
      mo_cut TYPE REF TO zcl_llm_00_graph.  "class under test

    METHODS: setup.
    METHODS: teardown.
    METHODS: edge_to_range_edge FOR TESTING.
    METHODS: fm FOR TESTING.
    METHODS: fm_to_range_edge FOR TESTING.
    METHODS: get_graph_fm FOR TESTING.
    METHODS: new FOR TESTING.
    METHODS: process_fm FOR TESTING.
    METHODS: process_incl FOR TESTING.
    METHODS: to_range_incl FOR TESTING.
    METHODS: update_processed FOR TESTING.
    METHODS: _fm_to_include FOR TESTING.
ENDCLASS.       "lcl_


CLASS lcl_ IMPLEMENTATION.

  METHOD setup.
    mo_cut = zcl_llm_00_graph=>new( ).
  ENDMETHOD.

  METHOD teardown.

  ENDMETHOD.


  METHOD edge_to_range_edge.

    DATA it_ TYPE zcl_llm_00_graph=>tt_edge.
    DATA rtr_ TYPE zcl_llm_00_graph=>ttr_edge.

    rtr_ = zcl_llm_00_graph=>edge_to_range_edge( it_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rtr_
      exp   = rtr_          "<--- please adapt expected value
    " msg   = 'Testing value rtr_'
*     level =
    ).
  ENDMETHOD.


  METHOD fm.

    DATA it_ TYPE zcl_llm_00_graph=>tt_edge.
    DATA rt_ TYPE zcl_llm_00_graph=>tt_fm.

    rt_ = zcl_llm_00_graph=>fm( it_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rt_
      exp   = rt_          "<--- please adapt expected value
    " msg   = 'Testing value rt_'
*     level =
    ).
  ENDMETHOD.


  METHOD fm_to_range_edge.

    DATA it_ TYPE zcl_llm_00_graph=>tt_fm.
    DATA rtr_ TYPE zcl_llm_00_graph=>ttr_edge.

    rtr_ = zcl_llm_00_graph=>fm_to_range_edge( it_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rtr_
      exp   = rtr_          "<--- please adapt expected value
    " msg   = 'Testing value rtr_'
*     level =
    ).
  ENDMETHOD.


  METHOD get_graph_fm.

    DATA it_ TYPE zcl_llm_00_graph=>tt_edge.
    DATA ctr_processed TYPE zcl_llm_00_graph=>ttr_edge.
    DATA rt_ TYPE zcl_llm_00_graph=>tt_edge.

    rt_ = mo_cut->get_graph_fm_list(
      EXPORTING
        it_ = VALUE #( ( from = 'ZCOL_130_FQE_1911'  ) )
     CHANGING
       ctr_processed = ctr_processed
    ).

    cl_abap_unit_assert=>assert_equals(
      act   = ctr_processed
      exp   = ctr_processed          "<--- please adapt expected value
    " msg   = 'Testing value ctr_Processed'
*     level =
    ).
    cl_abap_unit_assert=>assert_equals(
      act   = rt_
      exp   = rt_          "<--- please adapt expected value
    " msg   = 'Testing value rt_'
*     level =
    ).
  ENDMETHOD.


  METHOD new.

    DATA ro_ TYPE REF TO zcl_llm_00_graph.

    ro_ = zcl_llm_00_graph=>new(  ).

    cl_abap_unit_assert=>assert_equals(
      act   = ro_
      exp   = ro_          "<--- please adapt expected value
    " msg   = 'Testing value ro_'
*     level =
    ).
  ENDMETHOD.


  METHOD process_fm.

    DATA it_ TYPE zcl_llm_00_graph=>tt_edge.
    DATA rt_ TYPE zcl_llm_00_graph=>tt_edge.

    rt_ = mo_cut->process_fm( VALUE #( ( from = 'ZCOL_130_FQE_1911'  ) ) ).

    cl_abap_unit_assert=>assert_equals(
      act   = rt_
      exp   = rt_          "<--- please adapt expected value
    " msg   = 'Testing value rt_'
*     level =
    ).
  ENDMETHOD.


  METHOD process_incl.

    DATA itr_ TYPE zcl_llm_00_graph=>tt_edge.
    DATA rt_ TYPE zcl_llm_00_graph=>tt_edge.

    rt_ = zcl_llm_00_graph=>process_incl( itr_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rt_
      exp   = rt_          "<--- please adapt expected value
    " msg   = 'Testing value rt_'
*     level =
    ).
  ENDMETHOD.


  METHOD to_range_incl.

    DATA it_ TYPE zcl_llm_00_graph=>tt_fm.
    DATA rtr_ TYPE zcl_llm_00_graph=>ttr_incl.

    rtr_ = zcl_llm_00_graph=>to_range_incl( it_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rtr_
      exp   = rtr_          "<--- please adapt expected value
    " msg   = 'Testing value rtr_'
*     level =
    ).
  ENDMETHOD.


  METHOD update_processed.

    DATA it_ TYPE zcl_llm_00_graph=>tt_edge.
    DATA ctr_ TYPE zcl_llm_00_graph=>ttr_edge.

    zcl_llm_00_graph=>update_processed(
      EXPORTING
        it_ = it_
      CHANGING
        ctr_ = ctr_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = ctr_
      exp   = ctr_          "<--- please adapt expected value
    " msg   = 'Testing value ctr_'
*     level =
    ).
  ENDMETHOD.


  METHOD _fm_to_include.

    DATA iv_ TYPE string.
    DATA rv_ TYPE progname.

    rv_ = zcl_llm_00_graph=>_fm_to_include( iv_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rv_
      exp   = rv_          "<--- please adapt expected value
    " msg   = 'Testing value rv_'
*     level =
    ).
  ENDMETHOD.




ENDCLASS.
