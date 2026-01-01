class ZCL_LLM_00_CG definition
  public
  final
  create public .

public section.

  types:
    BEGIN OF ts_fm,
        fm   TYPE string,
        incl TYPE progname,
      END OF ts_fm .
  types:
    BEGIN OF ts_from_incl,
        from TYPE string,
        incl TYPE progname,
      END OF ts_from_incl .
  types:
    tt_fm TYPE STANDARD TABLE OF ts_fm WITH KEY fm .
  types:
    tt_from_incl TYPE STANDARD TABLE OF ts_from_incl WITH KEY from .
  types TY_EDGE type STRING .
  types:
    ttr_edge TYPE RANGE OF ty_edge .
  types:
    ttr_incl TYPE RANGE OF progname .
  types:
    BEGIN OF ts_edge,
        from TYPE ty_edge,
        to   TYPE ty_edge,
*       level TYPE i,
      END OF ts_edge .
  types:
    tt_edge TYPE STANDARD TABLE OF ts_edge WITH KEY from .

  methods CONSTRUCTOR
    importing
      !ITR_FM_FILTER type TTR_EDGE
      !ITR_CL_FILTER type TTR_EDGE
      !IT_ALIAS type TT_EDGE .
  class-methods NEW
    importing
      !ITR_FM_FILTER type TTR_EDGE optional
      !ITR_CL_FILTER type TTR_EDGE optional
      !IT_ALIAS type TT_EDGE optional
    returning
      value(RO_) type ref to ZCL_LLM_00_CG .
  methods GET_GRAPH_FM_LIST
    importing
      !IT_ type TT_EDGE
      !IV_NO_CYCLES type SAP_BOOL default ABAP_FALSE
      !IV_SHORTEST_PATH type SAP_BOOL default ABAP_FALSE
    changing
      !CTR_PROCESSED type TTR_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods FM_TO_RANGE_EDGE
    importing
      !IT_ type TT_FM
    returning
      value(RTR_) type TTR_EDGE .
  methods TO_RANGE_INCL
    importing
      !IT_ type TT_FM
    returning
      value(RTR_) type TTR_INCL .
  methods FM
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_FROM_INCL .
  methods PROCESS_FROM
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods PROCESS_FM
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods EDGE_TO_RANGE_EDGE
    importing
      !IT_ type TT_EDGE
    returning
      value(RTR_) type TTR_EDGE .
  methods UPDATE_PROCESSED
    importing
      !IT_ type TT_EDGE
    changing
      !CTR_ type TTR_EDGE .
  methods GET_GRAPH_FM_RANGE
    importing
      !ITR_ type TTR_EDGE
    exporting
      !ETR_PROCESSED type TTR_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods GET_GRAPH_FM
    importing
      !IV_ type STRING
    exporting
      !ETR_PROCESSED type TTR_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods PROCESS_CL
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods CL
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_FROM_INCL .
  methods PROG
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_FROM_INCL .
  PROTECTED SECTION.
private section.

*  data:
*    mtr_processed TYPE RANGE OF string .
    "DATA mt_fm TYPE tt_fm .
  data MT_FROM_INCL type TT_FROM_INCL .
  data MTR_FM_FILTER type TTR_EDGE .
  data MTR_CL_FILTER type TTR_EDGE .
  data MT_ALIAS type TT_EDGE .
  data MTR_ALIAS type TTR_EDGE .

  methods _FM_TO_INCLUDE
    importing
      !IV_ type STRING
    returning
      value(RV_) type PROGNAME .
  methods _CL_TO_INCLUDE
    importing
      !IV_ type STRING
    returning
      value(RV_) type PROGNAME .
  methods _APPLY_ALIAS
    importing
      !IV_ type STRING
    returning
      value(RV_) type STRING .
ENDCLASS.



CLASS ZCL_LLM_00_CG IMPLEMENTATION.


  METHOD cl.

    LOOP AT it_ REFERENCE INTO DATA(lr_) WHERE from CS '\ME:'.
      APPEND VALUE #(
        from = lr_->from
        incl =  _cl_to_include( lr_->from )
      ) TO rt_.
    ENDLOOP.

    DELETE rt_ WHERE incl IS INITIAL.

  ENDMETHOD.


  METHOD constructor.

    mtr_fm_filter = itr_fm_filter.
    mtr_cl_filter = itr_cl_filter.
    mt_alias = it_alias.
    LOOP AT mt_alias REFERENCE INTO DATA(lr_alias).
      APPEND VALUE #(
        sign = 'I' option = 'CP' low = lr_alias->from && `\*`
      ) TO mtr_alias.
    ENDLOOP.


  ENDMETHOD.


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

    LOOP AT it_ REFERENCE INTO DATA(lr_) WHERE from CN '\ME:'.
      APPEND VALUE #(
        from = lr_->from
        incl =  _fm_to_include( lr_->from )
      ) TO rt_.
    ENDLOOP.

    DELETE rt_ WHERE incl IS INITIAL.

  ENDMETHOD.


  METHOD fm_to_range_edge.
    rtr_ = VALUE ttr_edge( FOR ls_ IN it_
      ( sign   = 'I'
        option = 'EQ'
        low = ls_-fm )
    ).
  ENDMETHOD.


  METHOD get_graph_fm.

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


  METHOD get_graph_fm_list.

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
    DATA(lt_res) = process_from( lt_ ).
    IF lt_res IS INITIAL.
      RETURN.
    ENDIF.
    IF iv_no_cycles = abap_true.
      IF iv_shortest_path = abap_true.
        update_processed(
          EXPORTING it_  = lt_
          CHANGING  ctr_ = ctr_processed
        ).
      ENDIF.
      IF ctr_processed IS NOT INITIAL.
        DELETE lt_res WHERE to IN ctr_processed.
      ENDIF.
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
          iv_no_cycles  = iv_no_cycles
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
    " Instantiate the class and assign it to the returning object reference
    ro_ = NEW zcl_llm_00_cg(
      itr_fm_filter = itr_fm_filter
      itr_cl_filter = itr_cl_filter
      it_alias      = it_alias
    ).

  ENDMETHOD.


  METHOD process_cl.
    DATA(lt_cl) = cl( it_ ).
*    DATA(lt_cl) = fm( it_ ).
    LOOP AT lt_cl REFERENCE INTO DATA(lr_fm).
      SELECT *
        FROM cross
        WHERE include = @lr_fm->incl
         "AND type    = 'F'
        INTO TABLE @DATA(lt_cross).

      LOOP AT lt_cross REFERENCE INTO DATA(lr_cross) WHERE type = 'F'.
        APPEND VALUE #(
          from = lr_fm->from
          to   = lr_cross->name
        ) TO rt_.
      ENDLOOP.

      SELECT *
        FROM wbcrossgt
        WHERE include = @lr_fm->incl AND
              name    LIKE 'ZCL%'
         AND otype    = 'ME'
       INTO TABLE @DATA(lt_cross_t).

      LOOP AT lt_cross_t REFERENCE INTO DATA(lr_cross_t) WHERE otype = 'ME'.
        APPEND VALUE #(
          from = lr_fm->from
          to   = lr_cross_t->name
        ) TO rt_.
      ENDLOOP.

      IF lt_cross IS INITIAL AND
         lt_cross_t IS INITIAL.
        APPEND VALUE #(
          from = lr_fm->from
        ) TO rt_.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD process_fm.
    DATA(lt_fm) = fm( it_ ).
    APPEND LINES OF lt_fm TO mt_from_incl. "fm -> incl dictionary
*--------------------------------------------------------------------*
    LOOP AT lt_fm REFERENCE INTO DATA(lr_fm).
      SELECT *
        FROM cross
        WHERE include = @lr_fm->incl AND
              name    IN @mtr_fm_filter
         "AND type    = 'F'
        INTO TABLE @DATA(lt_cross).

      LOOP AT lt_cross REFERENCE INTO DATA(lr_cross) WHERE type = 'F'.
        APPEND VALUE #(
          from = lr_fm->from
          to   = lr_cross->name
        ) TO rt_.
      ENDLOOP.

      SELECT *
        FROM wbcrossgt
        WHERE include = @lr_fm->incl AND
              name    IN @mtr_cl_filter
*             name    LIKE 'ZCL%'
         AND otype    = 'ME'
       INTO TABLE @DATA(lt_cross_t).

      LOOP AT lt_cross_t REFERENCE INTO DATA(lr_cross_t) WHERE otype = 'ME'.
        APPEND VALUE #(
          from = lr_fm->from
          to   = lr_cross_t->name
        ) TO rt_.
      ENDLOOP.

      IF lt_cross IS INITIAL AND
         lt_cross_t IS INITIAL.
        APPEND VALUE #(
          from = lr_fm->from
        ) TO rt_.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD process_from.
    DATA(lt_from) = fm( it_ ).
    APPEND LINES OF cl( it_ ) TO lt_from.
    APPEND LINES OF prog( it_ ) TO lt_from.
    APPEND LINES OF lt_from TO mt_from_incl. "from -> incl dictionary
*--------------------------------------------------------------------*
    LOOP AT lt_from REFERENCE INTO DATA(lr_from).
      SELECT *
        FROM cross
        WHERE include = @lr_from->incl AND
              name    IN @mtr_fm_filter
         "AND type    = 'F'
        INTO TABLE @DATA(lt_cross).

      LOOP AT lt_cross REFERENCE INTO DATA(lr_cross) WHERE type = 'F'.
        APPEND VALUE #(
          from = lr_from->from
          to   = lr_cross->name
        ) TO rt_.
      ENDLOOP.

      LOOP AT lt_cross REFERENCE INTO lr_cross WHERE type = 'U'.
        APPEND VALUE #(
          from = lr_from->from
          to   = lr_cross->prog && `\U:` && lr_cross->name
        ) TO rt_.
        APPEND VALUE #(
          from = lr_cross->prog && `\U:` && lr_cross->name
        ) TO rt_. "entry to make it protected
      ENDLOOP.

      SELECT *
        FROM wbcrossgt
        WHERE include = @lr_from->incl AND
              name    IN @mtr_cl_filter
*             name    LIKE 'ZCL%'
         AND otype    = 'ME'
       INTO TABLE @DATA(lt_cross_t).

      LOOP AT lt_cross_t REFERENCE INTO DATA(lr_cross_t) WHERE otype = 'ME'.
        APPEND VALUE #(
          from = lr_from->from
          to   = lr_cross_t->name
        ) TO rt_.
      ENDLOOP.

      IF lt_cross IS INITIAL AND
         lt_cross_t IS INITIAL.
        APPEND VALUE #(
          from = lr_from->from
        ) TO rt_.
      ENDIF.
    ENDLOOP.

    LOOP AT rt_ REFERENCE INTO DATA(lr_) WHERE to IN mtr_alias.
      SPLIT lr_->to AT '\' INTO DATA(lv_head) DATA(lv_tail).
      lv_head = _apply_alias( lv_head ).
      lr_->to = lv_head && `\` && lv_tail.
    ENDLOOP.

  ENDMETHOD.


  METHOD prog.

    DATA: ltr_prog TYPE RANGE OF tadir-obj_name.
    LOOP AT it_ REFERENCE INTO DATA(lr_) WHERE from CS '\P:'.
      SPLIT lr_->from AT '\P:' INTO DATA(lv_head) DATA(lv_tail).
      APPEND VALUE #(
        sign = 'I' option = 'EQ' low = lv_head
      ) TO ltr_prog.
    ENDLOOP.

    IF ltr_prog IS INITIAL.
      RETURN.
    ENDIF.

    SELECT *
      FROM tadir
      WHERE obj_name IN @ltr_prog
        AND object = 'PROG'
      INTO TABLE @DATA(lt_tadir).

    IF lt_tadir IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    LOOP AT lt_tadir REFERENCE INTO DATA(lr_tadir).
      APPEND VALUE #(
        from = lr_tadir->obj_name
        incl = lr_tadir->obj_name
      ) TO rt_.
    ENDLOOP.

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


  METHOD _apply_alias.
    DATA(lr_) = REF #( mt_alias[ from = iv_ ] OPTIONAL ).
    IF lr_ IS BOUND.
      rv_ = lr_->to.
    ENDIF.
  ENDMETHOD.


  METHOD _cl_to_include.

    IF iv_ NS '\ME:'.
      RETURN.
    ENDIF.

    DATA(lt_) = zcl_llm_00_yaac_ctx_clas=>get_incl_deep( CONV #( iv_ ) ).

    IF lt_ IS INITIAL.
      RETURN.
    ENDIF.
    rv_ = lt_[ 1 ].

  ENDMETHOD.


  METHOD _fm_to_include.

    IF iv_ CS '\ME:'.
      RETURN.
    ENDIF.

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
