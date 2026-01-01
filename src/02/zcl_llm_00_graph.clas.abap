CLASS zcl_llm_00_graph DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ts_fm,
        fm   TYPE string,
        incl TYPE progname,
      END OF ts_fm .
    TYPES:
      tt_fm TYPE STANDARD TABLE OF ts_fm WITH KEY fm .
    TYPES ty_edge TYPE string .
    TYPES:
      ttr_edge TYPE RANGE OF ty_edge .
    TYPES:
      ttr_incl TYPE RANGE OF progname .
    TYPES:
      BEGIN OF ts_edge,
        from  TYPE ty_edge,
        to    TYPE ty_edge,
*       level TYPE i,
      END OF ts_edge .
    TYPES:
      tt_edge TYPE STANDARD TABLE OF ts_edge WITH KEY from .

    CLASS-METHODS new
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_graph .
    CLASS-METHODS get_graph_fm_list
      IMPORTING
        !it_           TYPE tt_edge
      CHANGING
        !ctr_processed TYPE ttr_edge
      RETURNING
        VALUE(rt_)     TYPE tt_edge .
    CLASS-METHODS fm_to_range_edge
      IMPORTING
        !it_        TYPE tt_fm
      RETURNING
        VALUE(rtr_) TYPE ttr_edge .
    CLASS-METHODS process_incl
      IMPORTING
        !itr_      TYPE tt_edge
      RETURNING
        VALUE(rt_) TYPE tt_edge .
    CLASS-METHODS to_range_incl
      IMPORTING
        !it_        TYPE tt_fm
      RETURNING
        VALUE(rtr_) TYPE ttr_incl .
    CLASS-METHODS fm
      IMPORTING
        !it_       TYPE tt_edge
      RETURNING
        VALUE(rt_) TYPE tt_fm .
    CLASS-METHODS process_fm
      IMPORTING
        !it_       TYPE tt_edge
      RETURNING
        VALUE(rt_) TYPE tt_edge .
    CLASS-METHODS edge_to_range_edge
      IMPORTING
        !it_        TYPE tt_edge
      RETURNING
        VALUE(rtr_) TYPE ttr_edge .
    CLASS-METHODS update_processed
      IMPORTING
        !it_  TYPE tt_edge
      CHANGING
        !ctr_ TYPE ttr_edge .
    CLASS-METHODS get_graph_fm_range
      IMPORTING
        !itr_          TYPE ttr_edge
      EXPORTING
        !etr_processed TYPE ttr_edge
      RETURNING
        VALUE(rt_)     TYPE tt_edge .
    CLASS-METHODS get_graph_fm
      IMPORTING
        !iv_           TYPE string
      EXPORTING
        !etr_processed TYPE ttr_edge
      RETURNING
        VALUE(rt_)     TYPE tt_edge .
  PROTECTED SECTION.
private section.

*  data:
*    mtr_processed TYPE RANGE OF string .
  data MT_FM type TT_FM .

  class-methods _FM_TO_INCLUDE
    importing
      !IV_ type STRING
    returning
      value(RV_) type PROGNAME .
ENDCLASS.



CLASS ZCL_LLM_00_GRAPH IMPLEMENTATION.


  METHOD edge_to_range_edge.
    rtr_ = VALUE ttr_edge( FOR ls_ IN it_
      ( sign   = 'I'
        option = 'EQ'
        low = ls_-from )
    ).
    SORT rtr_ BY low.
    DELETE ADJACENT DUPLICATES FROM rtr_.
  ENDMETHOD.


  METHOD fm.

    LOOP AT it_ REFERENCE INTO DATA(lr_).
      APPEND VALUE #(
        fm = lr_->from
        incl =  _fm_to_include( lr_->from )
      ) TO rt_.
    ENDLOOP.

    DELETE rt_ WHERE incl IS INITIAL.

  ENDMETHOD.


  METHOD FM_TO_RANGE_EDGE.
    rtr_ = VALUE ttr_edge( FOR ls_ IN it_
      ( sign   = 'I'
        option = 'EQ'
        low = ls_-fm )
    ).
  ENDMETHOD.


  METHOD GET_GRAPH_FM.

    DATA: ltr_ LIKE etr_processed.

    APPEND LINES OF get_graph_fm_list(
      EXPORTING
        it_           = VALUE #( ( from = iv_ ) )
      CHANGING
        ctr_processed = ltr_
    ) TO rt_.

    IF etr_processed IS REQUESTED.
      etr_processed = ltr_.
    ENDIF.

  ENDMETHOD.


  METHOD GET_GRAPH_FM_LIST.

    IF it_ IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    DATA(lt_) = it_.
    DELETE lt_ WHERE from IS INITIAL.
    IF ctr_processed IS NOT INITIAL.
      DELETE lt_ WHERE from IN ctr_processed.
    ENDIF.
    IF lt_ IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    DATA(lt_res) = process_fm( lt_ ).
    IF lt_res IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    APPEND LINES OF lt_res TO rt_.
    update_processed(
      EXPORTING it_  = lt_res
      CHANGING  ctr_ = ctr_processed
    ).
*--------------------------------------------------------------------*
    DATA:lt_to LIKE it_.
    LOOP AT lt_res REFERENCE INTO DATA(lr_res) WHERE to NOT IN ctr_processed AND to IS NOT INITIAL.
      APPEND VALUE #(
        from = lr_res->to
      ) TO lt_to.
    ENDLOOP.

    IF lt_to IS NOT INITIAL.
      APPEND LINES OF get_graph_fm_list(
        EXPORTING
          it_           = lt_to
        CHANGING
          ctr_processed = ctr_processed
      ) TO rt_.
    ENDIF.

  ENDMETHOD.


  METHOD get_graph_fm_range.

    DATA: lt_ TYPE tt_edge.
    LOOP AT itr_ REFERENCE INTO DATA(lr_).
      APPEND VALUE #(
        from = lr_->low
      ) TO lt_.
    ENDLOOP.

    DATA: ltr_ LIKE etr_processed.

    APPEND LINES OF get_graph_fm_list(
      EXPORTING
        it_           = lt_
      CHANGING
        ctr_processed = ltr_
    ) TO rt_.

    IF etr_processed IS REQUESTED.
      etr_processed = ltr_.
    ENDIF.

  ENDMETHOD.


  METHOD new.
    " Create a new instance of the class and return it
    ro_ = NEW zcl_llm_00_graph( ).
  ENDMETHOD.


  METHOD process_fm.
    DATA(lt_fm) = fm( it_ ).
*    APPEND LINES OF lt_fm to mt_fm. "fm -> incl dictionary
*--------------------------------------------------------------------*
    LOOP AT lt_fm REFERENCE INTO DATA(lr_fm).
      SELECT *
        FROM cross
        WHERE include = @lr_fm->incl
         "AND type    = 'F'
        INTO TABLE @DATA(lt_cross).

*      SELECT *
*        FROM wbcrossgt
*        WHERE include = @lr_fm->incl
*         "AND type    = 'F'
*        INTO TABLE @DATA(lt_cross_d).

      IF lt_cross IS INITIAL.
        APPEND VALUE #(
          from = lr_fm->fm
        ) TO rt_.
        CONTINUE.
      ENDIF.
      LOOP AT lt_cross REFERENCE INTO DATA(lr_cross) WHERE type = 'F'.
        APPEND VALUE #(
          from = lr_fm->fm
          to   = lr_cross->name
        ) to rt_.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD PROCESS_INCL.



  ENDMETHOD.


  METHOD to_range_incl.

    rtr_ = VALUE ttr_incl( FOR ls_ IN it_
      ( sign   = 'I'
        option = 'EQ'
        low = ls_-incl )
    ).

  ENDMETHOD.


  METHOD update_processed.

    APPEND LINES OF edge_to_range_edge( it_ ) TO ctr_.
    SORT ctr_ BY low.
    DELETE ADJACENT DUPLICATES FROM ctr_.

  ENDMETHOD.


  METHOD _FM_TO_INCLUDE.

    DATA lv_functab   TYPE suni_functab.
    DATA lv_namespace TYPE rs38l-namespace.
    DATA lv_pname     TYPE tfdir-pname.
    DATA lv_funcname  TYPE rs38l-name.
    DATA lv_group     TYPE rs38l-area.
    DATA lv_include   TYPE rs38l-include.

    lv_funcname = iv_.

    CALL FUNCTION 'FUNCTION_INCLUDE_INFO'
      IMPORTING
        functab             = lv_functab
        namespace           = lv_namespace
        pname               = lv_pname
      CHANGING
        funcname            = lv_funcname
        group               = lv_group
        include             = lv_include
      EXCEPTIONS
        function_not_exists = 1
        include_not_exists  = 2
        group_not_exists    = 3
        no_selections       = 4
        no_function_include = 5.

    rv_ = lv_include.

  ENDMETHOD.
ENDCLASS.
