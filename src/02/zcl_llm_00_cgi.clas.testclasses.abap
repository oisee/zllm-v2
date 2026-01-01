*"* use this source file for your ABAP unit test classes
CLASS lcl_ DEFINITION DEFERRED.
CLASS zcl_llm_00_cgi DEFINITION LOCAL FRIENDS lcl_.

CLASS lcl_ DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS
.
  PRIVATE SECTION.
    TYPES: ttr_edge TYPE zcl_llm_00_cgi=>ttr_edge.
    DATA:
      mo_cut TYPE REF TO zcl_llm_00_cgi.  "class under test

    METHODS: setup.
    METHODS: teardown.
    METHODS: edge_to_range_edge FOR TESTING.
    METHODS: fm FOR TESTING.
    METHODS: fm_to_range_edge FOR TESTING.
    METHODS: get_graph_fm FOR TESTING.
    METHODS: new FOR TESTING.
    METHODS: process_fm FOR TESTING.
    METHODS: process_cl FOR TESTING.
    METHODS: to_range_incl FOR TESTING.
    METHODS: update_processed FOR TESTING.
    METHODS: _fm_to_include FOR TESTING.
    METHODS: get_graph_and_save    FOR TESTING.
    METHODS: get_graph_and_save_2  FOR TESTING.
    METHODS: get_graph_from_cache  FOR TESTING.
    METHODS: get_graph_recursive   FOR TESTING.
    METHODS: package_to_node_list  FOR TESTING.
    METHODS: package_graph         FOR TESTING.
    METHODS: get_graph_list        FOR TESTING.


ENDCLASS.       "lcl_


CLASS lcl_ IMPLEMENTATION.

  METHOD setup.
    mo_cut = zcl_llm_00_cgi=>new( iv_seed = 0 ).
  ENDMETHOD.

  METHOD teardown.

  ENDMETHOD.


  METHOD edge_to_range_edge.

    DATA it_  TYPE zcl_llm_00_cgi=>tt_edge.
    DATA rtr_ TYPE zcl_llm_00_cgi=>ttr_edge.

    rtr_ = mo_cut->edge_to_range_edge( it_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rtr_
      exp   = rtr_          "<--- please adapt expected value
    " msg   = 'Testing value rtr_'
*     level =
    ).
  ENDMETHOD.


  METHOD fm.

    DATA it_ TYPE zcl_llm_00_cgi=>tt_edge.
    DATA rt_ TYPE zcl_llm_00_cgi=>tt_fm.

    rt_ = mo_cut->fm( it_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rt_
      exp   = rt_          "<--- please adapt expected value
    " msg   = 'Testing value rt_'
*     level =
    ).
  ENDMETHOD.


  METHOD fm_to_range_edge.

    DATA it_ TYPE zcl_llm_00_cgi=>tt_fm.
    DATA rtr_ TYPE zcl_llm_00_cgi=>ttr_edge.

    rtr_ = mo_cut->fm_to_range_edge( it_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rtr_
      exp   = rtr_          "<--- please adapt expected value
    " msg   = 'Testing value rtr_'
*     level =
    ).
  ENDMETHOD.


  METHOD get_graph_fm.
    RETURN.
    DATA it_ TYPE zcl_llm_00_cgi=>tt_edge.
    DATA itr_processed TYPE zcl_llm_00_cgi=>ttr_edge.
    DATA rt_ TYPE zcl_llm_00_cgi=>tt_edge.

    rt_ = mo_cut->get_graph_list(
        it_ = VALUE #( ( from = 'F.ZCOL_130_FQE_1911'  ) )
        itr_processed = itr_processed
    ).

    cl_abap_unit_assert=>assert_equals(
      act   = itr_processed
      exp   = itr_processed          "<--- please adapt expected value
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

    DATA ro_ TYPE REF TO zcl_llm_00_cgi.

    ro_ = mo_cut->new(  ).

    cl_abap_unit_assert=>assert_equals(
      act   = ro_
      exp   = ro_          "<--- please adapt expected value
    " msg   = 'Testing value ro_'
*     level =
    ).
  ENDMETHOD.


  METHOD process_fm.
*
*    DATA it_ TYPE zcl_llm_00_cgi=>tt_edge.
*    DATA rt_ TYPE zcl_llm_00_cgi=>tt_edge.
*
*    rt_ = mo_cut->process_fm( VALUE #( ( from = 'ZCOL_130_FQE_1911'  ) ) ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act   = rt_
*      exp   = rt_          "<--- please adapt expected value
*    " msg   = 'Testing value rt_'
**     level =
*    ).
  ENDMETHOD.


  METHOD process_cl.
*
*    DATA it_ TYPE zcl_llm_00_cgi=>tt_edge.
*    DATA rt_ TYPE zcl_llm_00_cgi=>tt_edge.
*
*    rt_ = mo_cut->process_cl( it_ ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act   = rt_
*      exp   = rt_          "<--- please adapt expected value
*    " msg   = 'Testing value rt_'
**     level =
*    ).
  ENDMETHOD.


  METHOD to_range_incl.

    DATA it_ TYPE zcl_llm_00_cgi=>tt_fm.
    DATA rtr_ TYPE zcl_llm_00_cgi=>ttr_incl.

    rtr_ = mo_cut->to_range_incl( it_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rtr_
      exp   = rtr_          "<--- please adapt expected value
    " msg   = 'Testing value rtr_'
*     level =
    ).
  ENDMETHOD.


  METHOD update_processed.

    DATA it_  TYPE zcl_llm_00_cgi=>tt_edge.

    mo_cut->update_processed( it_ ).

*    cl_abap_unit_assert=>assert_equals(
*      act   = itr_
*      exp   = itr_          "<--- please adapt expected value
*    " msg   = 'Testing value ctr_'
**     level =
*    ).
  ENDMETHOD.

  METHOD _fm_to_include.

    DATA iv_ TYPE string.
    DATA rv_ TYPE progname.

    rv_ = mo_cut->_fm_to_include( iv_ ).

    cl_abap_unit_assert=>assert_equals(
      act   = rv_
      exp   = rv_          "<--- please adapt expected value
    " msg   = 'Testing value rv_'
*     level =
    ).
  ENDMETHOD.

  METHOD get_graph_and_save.
    RETURN.
    DATA: ltr_processed TYPE ttr_edge.
    DELETE FROM zllm_00_node WHERE seed = 0.
    DELETE FROM zllm_00_edge WHERE seed = 0.
    DATA(lt_) = mo_cut->get_graph_and_save(
      EXPORTING
        iv_           = 'F.ZCOL_130_FQE_1911'
      IMPORTING
        etr_processed = ltr_processed
    ).
  ENDMETHOD.

  METHOD get_graph_and_save_2.
    RETURN.
*    RETURN.
    DATA: ltr_processed TYPE ttr_edge.
    DATA(lt_) = mo_cut->get_graph_and_save(
      EXPORTING
        iv_           = 'F.FKK_SAMPLE_1911'
      IMPORTING
        etr_processed = ltr_processed
    ).
  ENDMETHOD.

  METHOD get_graph_recursive.
    RETURN.
    DATA: ltr_processed TYPE ttr_edge.
    DATA(lt_) = mo_cut->get_graph_and_save(
      EXPORTING
        iv_           = 'ME.ZCL_LLM_00_CGI\ME:GET_GRAPH_LIST'
      IMPORTING
        etr_processed = ltr_processed
    ).
  ENDMETHOD.

  METHOD get_graph_from_cache.
*    DATA(lo_cut) = zcl_llm_00_cgi=>new(
*      iv_seed = 0
*    ).
*    DATA(lt_) = lo_cut->process_from_cache(
*      VALUE #(
*       ( from = 'F.FKK_SAMPLE_1911' )
*    ) ).

    DATA(lo_cut) = zcl_llm_00_cgi=>new(
      itr_pa_filter = VALUE #( ( sign = 'I' option = 'CP' low = 'Z*' ) )
      iv_seed       = 0
    ).

    DATA(lt_) = lo_cut->get_graph_and_save( 'F.ZCOL_177_Z213' ).

    DATA(lo_cut_1) = zcl_llm_00_cgi=>new(
      itr_pa_filter = VALUE #( ( sign = 'I' option = 'CP' low = 'Z*' ) )
      iv_seed       = 0
    ).

    DATA(lt_1) = lo_cut_1->get_graph( 'F.ZCOL_177_Z213' ).

    DATA(lo_cut_2) = zcl_llm_00_cgi=>new(
      itr_pa_filter = VALUE #( ( sign = 'I' option = 'CP' low = 'Z*' ) )
      iv_seed       = 0
    ).

    DATA(lt_2) = lo_cut_2->process_from_cache(
      VALUE #(
      "( from = 'F.ZCOL_130_FQE_1911' )
       ( from = 'F.ZCOL_177_Z213' )
    ) ).

    SORT lt_1 BY from to.
    DELETE ADJACENT DUPLICATES FROM lt_1 COMPARING from to.
    SORT lt_2 BY from to.
    DELETE ADJACENT DUPLICATES FROM lt_2 COMPARING from to.

    cl_abap_unit_assert=>assert_equals(
      act   = lt_1
      exp   = lt_2
    ).

  ENDMETHOD.

  METHOD get_graph_list.
    DATA(lo_cut) = zcl_llm_00_cgi=>new(
        itr_pa_filter = VALUE #( ( sign = 'I' option = 'CP' low = 'Z*' ) )
        iv_seed       = 0
        iv_bypass_cache = abap_true
      ).

    DATA(lt_) = lo_cut->get_graph_and_save( 'R.ZGTS_R_ALT_BOM' ).

    DATA(lo_cut_1) = zcl_llm_00_cgi=>new(
      itr_pa_filter = VALUE #( ( sign = 'I' option = 'CP' low = 'Z*' ) )
      iv_seed       = 0
    ).

    DATA(lt_1) = lo_cut_1->get_graph( 'R.ZGTS_R_ALT_BOM' ).

    DATA(lo_cut_2) = zcl_llm_00_cgi=>new(
      itr_pa_filter = VALUE #( ( sign = 'I' option = 'CP' low = 'Z*' ) )
      iv_seed       = 0
    ).

    DATA(lt_2) = lo_cut_2->process_from_cache(
      VALUE #(
      "( from = 'F.ZCOL_130_FQE_1911' )
       ( from = 'R.ZGTS_R_ALT_BOM' )
    ) ).

    SORT lt_1 BY from to.
    DELETE ADJACENT DUPLICATES FROM lt_1 COMPARING from to.
    SORT lt_2 BY from to.
    DELETE ADJACENT DUPLICATES FROM lt_2 COMPARING from to.

    cl_abap_unit_assert=>assert_equals(
      act   = lt_1
      exp   = lt_2
    ).
  ENDMETHOD.

  METHOD package_to_node_list.
    DATA(lt_) = mo_cut->package_to_node_list( 'ZCOL_003' ).
*    DATA(lt_) = lo_cut->process( ).

  ENDMETHOD.

  METHOD package_graph.
    RETURN.
    DATA(lt_) = mo_cut->package_to_node_list( 'ZCOL_003' ).
*   lt_ = mo_cut->process_from( lt_ ).
    DATA(lt_res) = mo_cut->get_graph_list_and_save( lt_ ).

  ENDMETHOD.

ENDCLASS.
