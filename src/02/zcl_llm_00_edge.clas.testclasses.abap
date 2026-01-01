CLASS lcl_ DEFINITION DEFERRED.
CLASS zcl_llm_00_edge DEFINITION LOCAL FRIENDS lcl_.
CLASS lcl_ DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS .
  PRIVATE SECTION.
    TYPES: tt_edge TYPE zcl_llm_00_edge=>tt_edge.
    TYPES: ttr_edge TYPE zcl_llm_00_edge=>ttr_edge.
    DATA: mo_cut TYPE REF TO zcl_llm_00_edge.
    METHODS setup.
    METHODS trim       FOR TESTING.
    METHODS trim_2     FOR TESTING.
    METHODS trim_pro   FOR TESTING.
    METHODS trim_pro_2 FOR TESTING.

    METHODS leaf        FOR TESTING.
    METHODS node        FOR TESTING.
    METHODS root        FOR TESTING.
    METHODS lonely_root FOR TESTING.

    METHODS supertrim_pro   FOR TESTING.
    METHODS supertrim_pro_2 FOR TESTING.

    METHODS fold_pro        FOR TESTING.
    METHODS fold_pro_alt    FOR TESTING.
    METHODS fold_pro_2      FOR TESTING.
    METHODS fold_pro_3      FOR TESTING.

ENDCLASS.

CLASS lcl_ IMPLEMENTATION.
  "nice test case to inject FUGR (!)
  METHOD setup.
    mo_cut = zcl_llm_00_edge=>new( ).
  ENDMETHOD.
  METHOD leaf.
    DATA(it_) = VALUE lcl_=>tt_edge(
       ( from = '1000' to = '' )
       ( from = '1000' to = '1100' )
       ( from = '1000' to = '1110' )
       ( from = '1000' to = '2000' )
       ( from = '1000' to = '9999' )
       ( from = '1100' to = '' )
       ( from = '1110' to = '' )
       ( from = '2000' to = '1100' )
     ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_exp) = VALUE lcl_=>ttr_edge(
      ( sign = 'I' option = 'EQ' low = '1100' )
      ( sign = 'I' option = 'EQ' low = '1110' )
      ( sign = 'I' option = 'EQ' low = '9999' )
    ).
    DATA(ltr_) = mo_cut->leaf( it_ ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = ltr_
        exp                  = ltr_exp
    ).
  ENDMETHOD.

  METHOD node.

    DATA(it_) = VALUE lcl_=>tt_edge(
       ( from = '1000' to = '' )
       ( from = '1000' to = '1100' )
       ( from = '1000' to = '1110' )
       ( from = '1000' to = '2000' )
       ( from = '1000' to = '9999' )
       ( from = '1100' to = '' )
       ( from = '1110' to = '' )
       ( from = '2000' to = '1100' )
       ( from = '8888' to = '8888' )
     ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_exp) = VALUE lcl_=>ttr_edge(
      ( sign = 'I' option = 'EQ' low = '1000' )
      ( sign = 'I' option = 'EQ' low = '2000' )
      ( sign = 'I' option = 'EQ' low = '8888' )
    ).
    DATA(ltr_) = mo_cut->node( it_ ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = ltr_
        exp                  = ltr_exp
    ).
  ENDMETHOD.

  METHOD root.

    DATA(it_) = VALUE lcl_=>tt_edge(
       ( from = '1000' to = '' )
       ( from = '1000' to = '1100' )
       ( from = '1000' to = '1110' )
       ( from = '1000' to = '2000' )
       ( from = '1000' to = '9999' )
       ( from = '1100' to = '' )
       ( from = '1110' to = '' )
       ( from = '2000' to = '1100' )
       ( from = '8888' to = '8888' )
       ( from = '3000' to = '1100' )
     ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_exp) = VALUE lcl_=>ttr_edge(
      ( sign = 'I' option = 'EQ' low = '1000' )
      ( sign = 'I' option = 'EQ' low = '3000' )
    ).
    DATA(ltr_) = mo_cut->root( it_ ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = ltr_
        exp                  = ltr_exp
    ).
  ENDMETHOD.

  METHOD lonely_root.

    DATA(it_) = VALUE lcl_=>tt_edge(
       ( from = '1000' to = '' )
       ( from = '1100' to = '' )
       ( from = '1110' to = '' )
       ( from = '8888' to = '8888' )
     ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

*    DATA(ltr_exp) = VALUE lcl_=>ttr_edge(
*      ( sign = 'I' option = 'EQ' low = '1000' )
*      ( sign = 'I' option = 'EQ' low = '1100' )
*      ( sign = 'I' option = 'EQ' low = '1110' )
*    ).

    DATA(ltr_exp) = VALUE lcl_=>ttr_edge(
      ( sign = 'E' option = 'CP' low = '*' )
    ).

    DATA(ltr_) = mo_cut->root( it_ ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = ltr_
        exp                  = ltr_exp
    ).
  ENDMETHOD.

  METHOD trim.
    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '' )
      ( from = '1000' to = '1100' )
      ( from = '1000' to = '1110' )
      ( from = '1000' to = '2000' )
      ( from = '1100' to = '' )
      ( from = '1110' to = '' )
      ( from = '2000' to = '1100' )
    ).

    DATA(lt_exp_1) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '2000' )
          ( from = '2000' to = '' )
    ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

*    mo_cut->set_event_range(
*      VALUE #(
*        ( sign = 'I' option = 'EQ' low = '1000' )
**       ( sign = 'I' option = 'EQ' low = '1100' )
**       ( sign = 'I' option = 'EQ' low = '1110' )
*      )
*    ).
    DATA(lt_) = mo_cut->trim( it_ ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_1
    ).

    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
  ENDMETHOD.
  METHOD trim_2.
    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '9999' )
      ( from = '1000' to = '1100' )
      ( from = '1000' to = '1110' )
      ( from = '1000' to = '2000' )
      ( from = '1100' to = '' )
      ( from = '1110' to = '' )
      ( from = '2000' to = '1100' )
      ( from = '8888' to = '8888' )
    ).

    DATA(lt_exp_1) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '2000' )
          ( from = '2000' to = '' )
          ( from = '8888' to = '8888' )
    ).

    DATA(lt_exp_2) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '' )
    ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(lt_) = mo_cut->trim(
      it_       = it_
      iv_no_rec = abap_false
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act = lt_
        exp = lt_exp_1
    ).

    lt_ = mo_cut->trim( lt_ ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_2
    ).

  ENDMETHOD.

  METHOD trim_pro.
    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '' )
      ( from = '1000' to = '1100' )
      ( from = '1000' to = '1110' )
      ( from = '1000' to = '2000' )
      ( from = '1100' to = '' )
      ( from = '1110' to = '' )
      ( from = '2000' to = '1100' )
*     ( from = '8888' to = '8888' )
    ).

    DATA(lt_exp_1) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '1110' )
          ( from = '1000' to = '2000' )
          ( from = '1110' to = '' )
          ( from = '2000' to = '' )
    ).

    DATA(lt_exp_2) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '1110' )
          ( from = '1110' to = '' )
    ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_ex) = VALUE lcl_=>ttr_edge(
      ( sign = 'I' option = 'EQ' low = '1110' )
*     ( sign = 'I' option = 'EQ' low = '1100' )
*     ( sign = 'I' option = 'EQ' low = '1110' )
    ).
    DATA(lt_) = mo_cut->trim_protecting(
      it_  = it_
      itr_ = ltr_ex
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_1
    ).

    lt_ = mo_cut->trim_protecting(
      it_  = lt_
      itr_ = ltr_ex
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_2
    ).

  ENDMETHOD.

  METHOD trim_pro_2.
    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '9999' )
      ( from = '1000' to = '1100' )
      ( from = '1000' to = '1110' )
      ( from = '1000' to = '2000' )
      ( from = '1100' to = '' )
      ( from = '1110' to = '' )
      ( from = '2000' to = '1100' )
      ( from = '8888' to = '8888' )
    ).

    DATA(lt_exp_1) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '1110' )
          ( from = '1000' to = '2000' )
          ( from = '1110' to = '' )
          ( from = '2000' to = '' )
    ).

    DATA(lt_exp_2) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '1110' )
          ( from = '1110' to = '' )
    ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_ex) = VALUE lcl_=>ttr_edge(
      ( sign = 'I' option = 'EQ' low = '1110' )
*     ( sign = 'I' option = 'EQ' low = '1100' )
*     ( sign = 'I' option = 'EQ' low = '1110' )
    ).
    DATA(lt_) = mo_cut->trim_protecting(
      it_  = it_
      itr_ = ltr_ex
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_1
    ).

    lt_ = mo_cut->trim_protecting(
      it_  = lt_
      itr_ = ltr_ex
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_2
    ).

    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
    lt_ = mo_cut->trim( lt_ ).
  ENDMETHOD.

  METHOD supertrim_pro.
    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '9999' )
      ( from = '1000' to = '1100' )
      ( from = '1000' to = '1110' )
      ( from = '1000' to = '2000' )
      ( from = '1100' to = '' )
      ( from = '1110' to = '' )
      ( from = '2000' to = '1100' )
      ( from = '8888' to = '8888' )
    ).

    DATA(lt_exp) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '1110' )
          ( from = '1110' to = '' )
    ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_pro) = VALUE lcl_=>ttr_edge(
      ( sign = 'I' option = 'EQ' low = '1110' )
    ).
    DATA(lt_) = mo_cut->supertrim_protecting(
                  it_       = it_
                  itr_      = ltr_pro
                  iv_no_rec = 'X'
                ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp
    ).

  ENDMETHOD.

  METHOD supertrim_pro_2.
    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '1100' )
      ( from = '1000' to = '1110' )
      ( from = '1000' to = '2000' )
      ( from = '1100' to = '' )
      ( from = '1110' to = '' )
      ( from = '2000' to = '3000' )
      ( from = '3000' to = '4000' )
      ( from = '4000' to = '5000' )
      ( from = '5000' to = '' )
    ).

    DATA(lt_exp) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '1110' )
      ( from = '1000' to = '2000' )
      ( from = '1110' to = '' )
      ( from = '2000' to = '3000' )
      ( from = '3000' to = '4000' )
      ( from = '4000' to = '5000' )
      ( from = '5000' to = '' )
    ).

    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_pro) = VALUE lcl_=>ttr_edge(
      ( sign = 'I' option = 'EQ' low = '1110' )
      ( sign = 'I' option = 'EQ' low = '5000' )
    ).
    DATA(lt_) = mo_cut->supertrim_protecting(
                  it_       = it_
                  itr_      = ltr_pro
                  iv_no_rec = 'X'
                ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp
    ).

  ENDMETHOD.

  METHOD fold_pro.
    "   1000= -> 2000 -> 3000= -> 8888
    "   where 1000=
    "         3000= are protected
    "   fold protecting:
    "  1000= -> 3000= -> 8888

    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '' )
      ( from = '1000' to = '2000' )
      ( from = '2000' to = '3000' )
      ( from = '3000' to = '8888' )
    ).

    DATA(lt_exp_1) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '' )
          ( from = '1000' to = '2000' )
          ( from = '2000' to = '    ' )
          ( from = '3000' to = '8888' )
          ( from = '1000' to = '3000' )
    ).


    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_) = VALUE lcl_=>ttr_edge(
        ( sign = 'I' option = 'EQ' low = '1000' )
        ( sign = 'I' option = 'EQ' low = '3000' )
    ).

    DATA(lt_) = mo_cut->fold_protecting(
      itr_   = ltr_
      iv_    = '1000'
      it_    = it_
      it_all = it_
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_1
    ).

  ENDMETHOD.

  METHOD fold_pro_alt.
    "   1000= -> 2000 -> 3000= -> 8888
    "   where 1000=
    "         3000= are protected
    "   fold protecting:
    "  1000= -> 3000= -> 8888

    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '' )
      ( from = '1000' to = '2000' )
      ( from = '2000' to = '3000' )
      ( from = '3000' to = '8888' )
    ).

    DATA(lt_exp_1) = VALUE lcl_=>tt_edge(
          ( from = '1000' to = '' )
          ( from = '1000' to = '2000' )
          ( from = '2000' to = '    ' )
          ( from = '3000' to = '8888' )
          ( from = '1000' to = '3000' )
    ).


    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_) = VALUE lcl_=>ttr_edge(
        ( sign = 'I' option = 'EQ' low = '1000' )
        ( sign = 'I' option = 'EQ' low = '3000' )
    ).

    DATA(lt_) = mo_cut->fold_protecting(
      itr_   = ltr_
      iv_    = '1000'
      it_    = it_
      it_all = it_
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_1
    ).

  ENDMETHOD.

  METHOD fold_pro_2.
    "   1000= -> 2000 -> 3000= -> 8888 -> 9999=
    "   where 1000=
    "         3000=
    "         9999= are protected
    "   fold protecting:
    "  1000= -> 3000= -> 9999=
    "           3000= -> 8888

    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '' )
      ( from = '1000' to = '2000' )
      ( from = '2000' to = '3000' )
      ( from = '3000' to = '8888' )
      ( from = '8888' to = '9999' )
      ( from = '9999' to = '    ' )
    ).

    DATA(lt_exp_1) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '' )
      ( from = '1000' to = '2000' )
      ( from = '2000' to = '    ' )
      ( from = '3000' to = '8888' )
      ( from = '8888' to = '    ' )
      ( from = '9999' to = '    ' )
      ( from = '1000' to = '3000' )
      ( from = '3000' to = '9999' )
    ).


    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_) = VALUE lcl_=>ttr_edge(
        ( sign = 'I' option = 'EQ' low = '1000' )
        ( sign = 'I' option = 'EQ' low = '3000' )
        ( sign = 'I' option = 'EQ' low = '9999' )
    ).

*    DATA(lt_in) = it_.
*    DATA(ltr_root) = mo_cut->root( lt_in ).
*    delete lt_in WHERE from not in ltr_root.

    DATA(lt_) = mo_cut->fold_protecting(
      itr_   = ltr_
      iv_    = '1000'
      it_    = it_
      it_all = it_
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_1
    ).

  ENDMETHOD.

  METHOD fold_pro_3.
    "   1000= -> 2000 -> 3000= -> 7777 -> 8888 -> 9999=
    "   where 1000=
    "         3000=
    "         9999= are protected
    "   fold protecting:
    "  1000= -> 3000= -> 9999=
    "           3000= -> 8888

    DATA(it_) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '' )
      ( from = '1000' to = '2000' )
      ( from = '2000' to = '3000' )
      ( from = '3000' to = '8888' )
      ( from = '8888' to = '7777' )
      ( from = '8888' to = '9999' )
      ( from = '9999' to = '    ' )
    ).

    DATA(lt_exp_1) = VALUE lcl_=>tt_edge(
      ( from = '1000' to = '' )
      ( from = '1000' to = '2000' )
      ( from = '2000' to = '    ' )
      ( from = '3000' to = '8888' )
      ( from = '8888' to = '7777' )
      ( from = '8888' to = '    ' )
      ( from = '9999' to = '    ' )
      ( from = '1000' to = '3000' )
      ( from = '3000' to = '9999' )
    ).


    SORT it_ BY from to.
    DELETE ADJACENT DUPLICATES FROM it_ COMPARING from to.

    DATA(ltr_) = VALUE lcl_=>ttr_edge(
        ( sign = 'I' option = 'EQ' low = '1000' )
        ( sign = 'I' option = 'EQ' low = '3000' )
        ( sign = 'I' option = 'EQ' low = '9999' )
    ).

*    DATA(lt_in) = it_.
*    DATA(ltr_root) = mo_cut->root( lt_in ).
*    delete lt_in WHERE from not in ltr_root.

    DATA(lt_) = mo_cut->fold_protecting(
      itr_   = ltr_
      iv_    = '1000'
      it_    = it_
      it_all = it_
    ).

    cl_abap_unit_assert=>assert_equals(
      EXPORTING
        act                  = lt_
        exp                  = lt_exp_1
    ).

  ENDMETHOD.


ENDCLASS.
