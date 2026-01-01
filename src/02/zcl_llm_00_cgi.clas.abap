class ZCL_LLM_00_CGI definition
  public
  final
  create public .

public section.

  types:
    BEGIN OF ts_incl,
        name LIKE sy-repid,
      END OF ts_incl .
  types:
    tt_incl TYPE TABLE OF ts_incl .
  types STRING_T type ZIF_LLM_00_TYPES=>STRING_T .
  types:
    ttr_obj_type TYPE RANGE OF tadir-object .
  types:
    ttr_obj_name TYPE RANGE OF tadir-obj_name .
  types:
    ttr_fm_name  TYPE RANGE OF tfdir-funcname .
  types:
    BEGIN OF ts_e,
        from TYPE zllm_00_edge-f,
        to   TYPE zllm_00_edge-t,
      END OF ts_e .
  types:
    tt_e TYPE STANDARD TABLE OF ts_e WITH KEY from to .
  types:
    BEGIN OF ts_n,
        id       TYPE zllm_00_node-id,
        node     TYPE zllm_00_node-node,
        devclass TYPE zllm_00_node-devclass,
      END OF ts_n .
  types:
    tt_n TYPE STANDARD TABLE OF ts_n WITH KEY id .
  types:
    ttr_n TYPE RANGE OF zllm_00_node-id .
  types:
    ttr_e TYPE RANGE OF zllm_00_node-id .
  types:
* types TT_EDGE_DB type ZLLM_00_EDGE_T .
    ttr_node_id TYPE RANGE OF zllm_00_node-id .
  types TT_NODE_DB type ZLLM_00_NODE_T .
  types TS_NODE_DB type ZLLM_00_NODE .
  types TT_EDGE_DB type ZLLM_00_EDGE_T .
  types TS_EDGE_DB type ZLLM_00_EDGE .
  types:
    ttr_pack TYPE RANGE OF devclass .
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

  class-methods NEW
    importing
      !ITR_FM_FILTER type TTR_EDGE optional
      !ITR_ME_FILTER type TTR_EDGE optional
      !ITR_PR_FILTER type TTR_EDGE optional
      !ITR_TY_FILTER type TTR_EDGE optional
      !ITR_DA_FILTER type TTR_EDGE optional
      !ITR_EV_FILTER type TTR_EDGE optional
      !ITR_TK_FILTER type TTR_EDGE optional
      !ITR_PA_FILTER type TTR_PACK optional
      !IT_ALIAS type TT_EDGE optional
      !IV_SEED type I default 42
      !IV_BYPASS_CACHE type SAP_BOOL optional
    returning
      value(RO_) type ref to ZCL_LLM_00_CGI .
  class-methods PACKAGE_TO_NODE_LIST
    importing
      !IV_ type DEVCLASS
      !ITR_OBJ_TYPE type TTR_OBJ_TYPE optional
      !ITR_PROG_NAME type TTR_OBJ_NAME optional
      !ITR_CLAS_NAME type TTR_OBJ_NAME optional
      !ITR_FUGR_NAME type TTR_OBJ_NAME optional
      !ITR_FM_NAME type TTR_FM_NAME optional
    returning
      value(RT_) type TT_EDGE .
  methods CONSTRUCTOR
    importing
      !ITR_FM_FILTER type TTR_EDGE
      !ITR_ME_FILTER type TTR_EDGE
      !ITR_PR_FILTER type TTR_EDGE
      !ITR_TY_FILTER type TTR_EDGE
      !ITR_DA_FILTER type TTR_EDGE
      !ITR_EV_FILTER type TTR_EDGE
      !ITR_TK_FILTER type TTR_EDGE
      !ITR_PA_FILTER type TTR_PACK
      !IT_ALIAS type TT_EDGE
      !IV_SEED type I
      !IV_BYPASS_CACHE type SAP_BOOL .
  methods CONVERT_EDGE_TO_EDGE_GUID
    importing
      !IT_ type TT_EDGE
    exporting
      !ET_NODE type TT_NODE_DB
    returning
      value(RT_) type TT_E .
  methods EDGE_TO_RANGE_EDGE
    importing
      !IT_ type TT_EDGE
    returning
      value(RTR_) type TTR_EDGE .
  methods FM_TO_RANGE_EDGE
    importing
      !IT_ type TT_FM
    returning
      value(RTR_) type TTR_EDGE .
  methods GET_GRAPH
    importing
      !IV_ type STRING default 'F.ZCOL_130_FQE_1911'
    exporting
      !ETR_PROCESSED type TTR_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods GET_GRAPH_AND_SAVE
    importing
      !IV_ type STRING default 'F.ZCOL_130_FQE_1911'
    exporting
      !ETR_PROCESSED type TTR_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods GET_GRAPH_LIST
    importing
      !IT_ type TT_EDGE
      !ITR_PROCESSED type TTR_EDGE optional
    returning
      value(RT_) type TT_EDGE .
  methods GET_GRAPH_LIST_AND_SAVE
    importing
      !IT_ type TT_EDGE
      !ITR_PROCESSED type TTR_EDGE optional
    returning
      value(RT_) type TT_EDGE .
  methods PROCESS_FROM
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods TO_RANGE_INCL
    importing
      !IT_ type TT_FM
    returning
      value(RTR_) type TTR_INCL .
  methods _TRANSACTION_TO_NODE
    importing
      !IV_ type STRING
    returning
      value(RS_) type ZLLM_00_NODE .
  PROTECTED SECTION.
private section.

  data MV_BYPASS_CACHE type SAP_BOOL .
*  data:
*    mtr_processed TYPE RANGE OF string .
    "DATA mt_fm TYPE tt_fm .
    "DATA mt_from_incl  TYPE tt_from_incl .
  data MT_NODE_DB type ZLLM_00_NODE_T .
  data MTR_FM_FILTER type TTR_EDGE .
  data MTR_ME_FILTER type TTR_EDGE .
  data MTR_PR_FILTER type TTR_EDGE .
  data MTR_TY_FILTER type TTR_EDGE .
  data MTR_DA_FILTER type TTR_EDGE .
  data MTR_EV_FILTER type TTR_EDGE .
  data MTR_TK_FILTER type TTR_EDGE .
  data MTR_PA_FILTER type TTR_PACK .
  data MT_ALIAS type TT_EDGE .
  data MTR_ALIAS type TTR_EDGE .
  data MTR_PROCESSED type TTR_EDGE .
  data MTR_PROCESSED_ID type TTR_NODE_ID .
  data MV_TS type TIMESTAMP .
  data MV_CDATE type SY-DATUM .
  data MV_SEED type I .

  class-methods _GET_CTX_NODE
    importing
      !IV_ type ZCL_LLM_00_YAAC_CTX=>TS_CTX_NODE-INCLUDE
    returning
      value(RS_) type ZCL_LLM_00_YAAC_CTX=>TS_CTX_NODE .
  methods CL
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_FROM_INCL .
  methods DELETE_WHERE_FROM_IS_PROCESSED
    changing
      !CT_ type TT_EDGE .
  methods DELETE_WHERE_TO_IS_PROCESSED
    changing
      !CT_ type TT_EDGE .
  methods DETECT
    importing
      !IT_ type TT_EDGE
    exporting
      !ET_EDGE type TT_EDGE
    returning
      value(RT_) type TT_NODE_DB .
  methods FM
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_FROM_INCL .
  methods ID_TO_RANGE_ID
    importing
      !IT_ type TT_EDGE_DB
    returning
      value(RTR_) type TTR_NODE_ID .
  methods PROCESS_FROM_CACHE
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods PROG
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_FROM_INCL .
  methods SAVE_EDGE
    importing
      !IT_ type TT_EDGE .
  methods SAVE_NODE .
  methods UPDATE_PROCESSED
    importing
      !IT_ type TT_EDGE .
  methods UPDATE_PROCESSED_FROM_RANGE
    importing
      !ITR_ type TTR_EDGE .
  methods UPDATE_PROCESSED_ID
    importing
      !IT_ type TT_EDGE_DB .
  methods _APPLY_ALIAS
    importing
      !IV_ type STRING
    returning
      value(RV_) type STRING .
  methods _CL_TO_INCLUDE
    importing
      !IV_ type STRING
    returning
      value(RV_) type PROGNAME .
  methods _FM_TO_INCLUDE
    importing
      !IV_ type STRING
    returning
      value(RV_) type PROGNAME .
  methods _GET_INCLUDES_FOR
    importing
      !IV_ type STRING
    returning
      value(RT_) type TT_EDGE .
ENDCLASS.



CLASS ZCL_LLM_00_CGI IMPLEMENTATION.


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

    GET TIME STAMP FIELD mv_ts.
    mv_cdate = sy-datum.

    mtr_fm_filter = itr_fm_filter.
    mtr_me_filter = itr_me_filter.
    mtr_pr_filter = itr_pr_filter.
    mtr_ty_filter = itr_ty_filter.
    mtr_da_filter = itr_da_filter.
    mtr_ev_filter = itr_ev_filter.
    mtr_tk_filter = itr_tk_filter.
    mtr_pa_filter = itr_pa_filter.

    mv_bypass_cache = iv_bypass_cache.

    mt_alias = it_alias.
    LOOP AT mt_alias REFERENCE INTO DATA(lr_alias).
      APPEND VALUE #(
        sign = 'I' option = 'CP' low = lr_alias->from && `\*`
      ) TO mtr_alias.
    ENDLOOP.


  ENDMETHOD.


  METHOD convert_edge_to_edge_guid.
    DATA: lt_node LIKE et_node.

    LOOP AT it_ REFERENCE INTO DATA(lr_).
      DATA(lr_from) = REF #( mt_node_db[ node = lr_->from ] OPTIONAL ) .
      IF lr_from IS NOT BOUND.
        CONTINUE.
      ENDIF.
      DATA(lr_to) = REF #( mt_node_db[ node = lr_->to ] OPTIONAL ) .
      IF lr_to   IS NOT BOUND.
        CONTINUE.
      ENDIF.
      APPEND VALUE #(
        from = lr_from->id
        to   = lr_to->id
      ) TO rt_.
*      APPEND VALUE #(
*        id       = lr_from->id
*        node     = lr_from->node
*        devclass = lr_from->devclass
*      ) TO lt_node.
      APPEND lr_from->* TO lt_node.
      APPEND lr_to->*   TO lt_node.
    ENDLOOP.

    IF et_node IS REQUESTED.
      SORT lt_node BY id.
      SORT mt_node_db BY node id DESCENDING devclass DESCENDING.
*     DELETE ADJACENT DUPLICATES FROM mt_node_db COMPARING node.
      DELETE ADJACENT DUPLICATES FROM lt_node COMPARING id.
      et_node = lt_node.
    ENDIF.

  ENDMETHOD.


  METHOD delete_where_from_is_processed.
    DELETE ct_ WHERE from IS INITIAL.
    IF mtr_processed IS NOT INITIAL.
      DELETE ct_ WHERE from IN mtr_processed.
    ENDIF.
  ENDMETHOD.


  METHOD delete_where_to_is_processed.
*    DELETE ct_ WHERE to IS INITIAL.
    IF mtr_processed IS NOT INITIAL.
      DELETE ct_ WHERE to IN mtr_processed.
    ENDIF.
  ENDMETHOD.


  METHOD detect.
    DATA: ls_ LIKE LINE OF rt_.
    DATA(lt_) = it_.
*    IF mtr_processed IS NOT INITIAL.
*      DELETE lt_ WHERE from IN mtr_processed.
*    ENDIF.
    IF lt_ IS INITIAL.
      RETURN.
    ENDIF.
    LOOP AT lt_ REFERENCE INTO DATA(lr_).
      CLEAR ls_.
      SPLIT lr_->from AT '.' INTO DATA(lv_type) DATA(lv_from).

      CASE lv_type.
        WHEN 'ME'. "method -> class/interace
          ls_ = zcl_llm_00_yaac_ctx_clas=>get_node_deep( lv_from ).
        WHEN 'TY'. "dict type (structure/table/interface/class/local type (class/interface/table/structure)..
*         ls_ = zcl_llm_00_yaac_ctx_clas=>get_node_deep( lv_from ).
        WHEN 'F'.  "function
          ls_ = zcl_llm_00_yaac_ctx_fugr=>get_node_deep( lv_from ).
*          SELECT SINGLE *
*            FROM tfdir
*            WHERE funcname = @lv_from
*            INTO @DATA(ls_tfdir).
*          IF ( ls_-devclass(1) CO 'ZY' ) AND
*             ls_tfdir-pname IS NOT INITIAL.
*            DATA: lt_include TYPE tt_incl.
*            CALL FUNCTION 'GET_INCLUDETAB'
*              EXPORTING
*                progname = ls_tfdir-pname
*              TABLES
*                incltab  = lt_include.
*            DELETE lt_include WHERE name = ls_-include.
*            IF lt_include IS NOT INITIAL.
*              LOOP AT lt_include REFERENCE INTO DATA(lr_include).
*                DATA(ls_i)    = ls_.
*                ls_i-node     = |R.{ lr_include->name }|.
*                ls_i-include  = lr_include->name.
*                ls_i-ts    = mv_ts.
*                ls_i-cdate = mv_cdate.
*                APPEND ls_i TO rt_.
*
*                IF et_edge IS REQUESTED.
*                  APPEND VALUE #(
*                    from = lr_->from
*                    to   = ls_i-node
*                  ) TO et_edge.
*                ENDIF.
*              ENDLOOP.
*            ENDIF.
*          ENDIF.
*        WHEN 'I'.  "submit report (program/include)
*          ls_ = CORRESPONDING #( _get_ctx_node( CONV #( lv_from ) ) ).
        WHEN 'T'.  "call transaction -> program -> include
          ls_ = _transaction_to_node( lv_from ).
*         ls_-include = `R.` && ls_-include.
        WHEN 'R'.  "submit report (program/include)
          ls_ = CORRESPONDING #( _get_ctx_node( CONV #( lv_from ) ) ).
*          APPEND LINES OF _get_includes_for( ls_-obj_name ) TO et_edge.
*          IF ls_-obj_type = 'REPS'.
          DATA: lt_include TYPE tt_incl.
          CALL FUNCTION 'GET_INCLUDETAB'
            EXPORTING
              progname = ls_-obj_name
            TABLES
              incltab  = lt_include.
          IF lt_include IS NOT INITIAL.
            LOOP AT lt_include REFERENCE INTO DATA(lr_include).
              DATA(ls_i)    = ls_.
              ls_i-node     = |R.{ lr_include->name }|.
              ls_i-include  = lr_include->name.
              ls_i-obj_name = lr_include->name.
              ls_i-obj_type = 'PROG'.
              ls_i-ts    = mv_ts.
              ls_i-cdate = mv_cdate.
*              APPEND ls_i TO rt_.

              IF et_edge IS REQUESTED.
                APPEND VALUE #(
                  from = lr_->from
                  to   = ls_i-node
                ) TO et_edge.
              ENDIF.
            ENDLOOP.
          ENDIF.
*          ENDIF.
          "ls_-include = '.'.
        WHEN 'U'.  "perform <form>(report) -> (program/include)
        WHEN 'G'.  "type pool
        WHEN 'EV'. "Event
        WHEN 'DA'. "Direct access to data (SY, or data/class data of other classes/instances)
        WHEN OTHERS.
          "lr_->from = '.'. "delete undetected
      ENDCASE.
      "ls_-id    = zcl_col_007_datetime=>guid( ).
      ls_-node  = lr_->from.
      ls_-ts    = mv_ts.
      ls_-cdate = mv_cdate.
      APPEND ls_ TO rt_.
    ENDLOOP.

    DELETE rt_ WHERE include IS INITIAL.

    IF mtr_pa_filter IS NOT INITIAL.
      DELETE rt_ WHERE devclass NOT IN mtr_pa_filter.
    ENDIF.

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


  METHOD get_graph.

    APPEND LINES OF get_graph_list( VALUE #( ( from = iv_ ) )
    ) TO rt_.

    IF etr_processed IS REQUESTED.
      etr_processed = mtr_processed.
    ENDIF.

  ENDMETHOD.


  METHOD get_graph_and_save.
    APPEND LINES OF get_graph_list_and_save( VALUE #( ( from = iv_ ) )
    ) TO rt_.

    IF etr_processed IS REQUESTED.
      etr_processed = mtr_processed.
    ENDIF.

  ENDMETHOD.


  METHOD get_graph_list.

    IF it_ IS INITIAL.
      RETURN.
    ENDIF.
    IF itr_processed IS NOT INITIAL.
      update_processed_from_range( itr_processed ).
    ENDIF.
*--------------------------------------------------------------------*
    DATA(lt_) = it_.
    delete_where_from_is_processed( CHANGING ct_ = lt_ ).
    IF lt_ IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    DATA(lt_res) = process_from( lt_ ).
    IF lt_res IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    APPEND LINES OF lt_res TO rt_.
    update_processed( lt_res ).
*--------------------------------------------------------------------*
    DATA:lt_to LIKE it_.
    LOOP AT lt_res REFERENCE INTO DATA(lr_res) WHERE to NOT IN mtr_processed AND to IS NOT INITIAL.
      APPEND VALUE #(
        from = lr_res->to
        to   = ','        "not yet processed.
      ) TO lt_to.
    ENDLOOP.

    IF lt_to IS NOT INITIAL.
      APPEND LINES OF get_graph_list( lt_to ) TO rt_.
    ENDIF.

  ENDMETHOD.


  METHOD get_graph_list_and_save.
    "data(lt_) = get_graph_list(
    rt_ = get_graph_list(
      it_           = it_
      itr_processed = itr_processed
    ).

*--------------------------------------------------------------------*
    save_node( ).
    save_edge( rt_ ).

    COMMIT WORK AND WAIT.
*--------------------------------------------------------------------*
*   repack via id
*    LOOP AT lt_ REFERENCE INTO DATA(lr_).
*      DATA(lr_from) = REF #( mt_node_db[ node = lr_->from ] OPTIONAL ) .
*      IF lr_from IS NOT BOUND.
*        CONTINUE.
*      ENDIF.
*      DATA(lr_to) = REF #( mt_node_db[ node = lr_->to ] OPTIONAL ) .
*      IF lr_to   IS NOT BOUND.
*        CONTINUE.
*      ENDIF.
*      IF lr_from->devclass NOT IN mtr_pa_filter.
*        CONTINUE.
*      ENDIF.
*      APPEND lr_->* TO rt_.
*    ENDLOOP.
**--------------------------------------------------------------------*
*    SORT rt_ BY from to.
*    DELETE ADJACENT DUPLICATES FROM rt_ COMPARING from to.

  ENDMETHOD.


  METHOD id_to_range_id.
    rtr_ = VALUE ttr_node_id( FOR ls_ IN it_
      ( sign   = 'I'
        option = 'EQ'
        low = ls_-f )
    ).
    SORT rtr_ BY low.
    DELETE ADJACENT DUPLICATES FROM rtr_.
  ENDMETHOD.


  METHOD new.
    " Instantiate the class and assign it to the returning object reference
    ro_ = NEW zcl_llm_00_cgi(
      itr_fm_filter   = itr_fm_filter
      itr_me_filter   = itr_me_filter
      itr_pr_filter   = itr_pr_filter
      itr_ty_filter   = itr_ty_filter
      itr_da_filter   = itr_da_filter
      itr_ev_filter   = itr_ev_filter
      itr_tk_filter   = itr_tk_filter
      itr_pa_filter   = itr_pa_filter
      it_alias        = it_alias
      iv_seed         = iv_seed
      iv_bypass_cache = iv_bypass_cache
    ).

  ENDMETHOD.


  METHOD package_to_node_list.

    SELECT *
      FROM tadir
      WHERE devclass =  @iv_ AND
            object   IN @itr_obj_type
      INTO TABLE @DATA(lt_tadir).

    IF itr_clas_name IS NOT INITIAL.
      DELETE lt_tadir WHERE object = 'CLAS' AND obj_name NOT IN itr_clas_name.
    ENDIF.
    IF itr_prog_name IS NOT INITIAL.
      DELETE lt_tadir WHERE object = 'PROG' AND obj_name NOT IN itr_prog_name.
    ENDIF.
    IF itr_fugr_name IS NOT INITIAL.
      DELETE lt_tadir WHERE object = 'FUGR' AND obj_name NOT IN itr_fugr_name.
    ENDIF.
*    IF itr_clas_name IS NOT INITIAL.
*      DELETE lt_tadir WHERE object = 'TRAN' AND obj_name NOT IN itr_tran_name.
*    ENDIF.

    IF lt_tadir IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    LOOP AT lt_tadir REFERENCE INTO DATA(lr_tadir).
      CASE lr_tadir->object.
        WHEN 'CLAS'. "method -> class/interace
*          APPEND VALUE #( sign = 'I' option = 'CP' low = `ME.` && lr_tadir->obj_name && `\*` ) TO rtr_.
          APPEND LINES OF zcl_llm_00_yaac_ctx_clas=>get_node_clas( CONV #( lr_tadir->obj_name ) ) TO rt_.
        WHEN 'INTF'. "method -> class/interace
          "APPEND VALUE #( sign = 'I' option = 'CP' low = `ME.` && lr_tadir->obj_name && `\*` ) TO rtr_.
          "no callgraph from INTERFACE
        WHEN 'TY'. "dict type (structure/table/interface/class/local type (class/interface/table/structure)..
*         ls_ = zcl_llm_00_yaac_ctx_clas=>get_node_deep( lv_from ).
        WHEN 'FUGR'.  "function
          "ls_ = zcl_llm_00_yaac_ctx_fugr=>get_node_deep( lv_from ).
          SELECT *
            FROM enlfdir
            WHERE area = @lr_tadir->obj_name AND
                  funcname IN @itr_fm_name
            INTO TABLE @DATA(lt_enlfdir).
          LOOP AT lt_enlfdir REFERENCE INTO DATA(lr_enlfdir).
            APPEND INITIAL LINE TO rt_ REFERENCE INTO DATA(lr_).
            lr_->from  = `F.` && lr_enlfdir->funcname.
          ENDLOOP.
          DATA: lv_pname TYPE tfdir-pname.
          DATA: lv_group TYPE rs38l-area.
          lv_group = lr_tadir->obj_name.
          CALL FUNCTION 'FUNCTION_INCLUDE_INFO'
            IMPORTING
*             FUNCTAB             =
*             NAMESPACE           =
              pname               = lv_pname
            CHANGING
*             FUNCNAME            =
              group               = lv_group
*             INCLUDE             =
            EXCEPTIONS
              function_not_exists = 1
              include_not_exists  = 2
              group_not_exists    = 3
              no_selections       = 4
              no_function_include = 5
              OTHERS              = 6.
          IF sy-subrc <> 0.
* Implement suitable error handling here
          ENDIF.
          APPEND INITIAL LINE TO rt_ REFERENCE INTO lr_.
          lr_->from  = `R.` && lv_pname.

*          APPEND VALUE #( sign = 'I' option = 'CP' low = `ME.` && lr_tadir->obj_name && `\*` ).
        WHEN 'TRAN'.  "call transaction -> program -> include
          APPEND VALUE #( from = `T.` && lr_tadir->obj_name ) TO rt_.
*          ls_ = _transaction_to_node( lv_from ).
*          ls_-include = '.'.
        WHEN 'PROG'.  "submit report (program/include)
          APPEND VALUE #( from = `R.` && lr_tadir->obj_name ) TO rt_.
        WHEN 'U'.  "perform <form>(report) -> (program/include)
        WHEN 'G'.  "type pool
        WHEN 'EV'. "Event
        WHEN 'DA'. "Direct access to data (SY, or data/class data of other classes/instances)
        WHEN OTHERS.

      ENDCASE.
    ENDLOOP.

    LOOP AT rt_ REFERENCE INTO lr_ WHERE to IS INITIAL.
      lr_->to = ','.
    ENDLOOP.

  ENDMETHOD.


  METHOD process_from.
* CROSS
*~ 25 - DB procedure:   CALL DATABASE PROCEDURE bom_explode_mrp
*0 25,155 - message class (se91)
*1 89     - switch (?)
*2 20,461 - CALL TRANSFORMATION zoed_chip_extract
*3 16,306 - message class and messages in Exception (?)
*7 12,841 - enhancement spot /BEV2/ES_EDFPANM1_PDF
*A 19,143 - AUTHORITY-CHECK OBJECT '  ZREST_AUTH  '
*B 15,157 - ?
*D 758    - CALL DIALOG ' CALL_FOREX_AS_UNDERLYING  '
*E 998    - SET PF-STATUS '  ZSTANDARD_FULLSCREN1  ' OF PROGRAM 'Z_D_COMPARE_AUTO'.
*F 1,726,334 - FM
*G 193       - TYPE-POOLS: aiaw ,
*H 14,465    - /BCV/QRM checkpoint group
*I 986       - SET TITLEBAR '  113 ' OF PROGRAM 'RSVRSRS3'.
*K 4,371     - BREAK <username>
*L 2,681     - SWITCH (?)
*M 11,399    - Search Help - Screen (DynPro) (?)
*N 1,175,734 - Message Class (and messages) T100A
*O 3,316     - DATA: BEGIN OF COMMON PART ZVK.   (?RPBIDBD0)
*P 71,764    - GET/SET Parameter
*Q 18,731    - GET/SET Parameter
*R 97,990    - Report ( SUBMIT zar_automate_emigall_upload )
*S 90,509    - DB table in "TABLES" ?
*T 20,344    - CALL TRANSACTION ' ZUPLOAD_CG  '.
*U 133,671   -   PERFORM CB_CALLBACK_VALUE_GET(SAPLSEUJ)
*V 7,368     - Search Help MATCHCODE OBJECT zcol_801sh_text,
*W 919       - Switch (?)
*X 6         - ? C25-VKAPA X  C25-VKAPA 0121  SAPLCRA0
*Y 6,310     - ? Transaction


* WBCROSSGT - Cross, Global Types: only 5 otypes:
*DA  19,721,334 - data
*EV  94,357     - event (!)
*ME  4,786,227  - method
*TK  9,062      - type key (?) in Z* only used in ZABAPGIT
*TY  43,375,421 - type
    IF mv_bypass_cache NE abap_true.
      rt_ = process_from_cache( it_ ).
    ENDIF.
    IF rt_ IS NOT INITIAL.
      update_processed( rt_ ).
      DATA(lt_) = it_.
      DELETE lt_ WHERE from IN mtr_processed.
      IF  lt_ IS INITIAL.
        RETURN.
      ENDIF.
      "DATA(lt_node_db) = detect( lt_ ).
      DATA: lt_edge TYPE tt_edge.
      DATA(lt_node_db) = detect(
        EXPORTING it_ = it_
        IMPORTING et_edge = lt_edge
      ).
      APPEND LINES OF lt_edge TO rt_.
    ELSE.
      lt_node_db = detect(
        EXPORTING it_ = it_
        IMPORTING et_edge = lt_edge
      ).
      APPEND LINES OF lt_edge TO rt_.
    ENDIF.
*--------------------------------------------------------------------*
    APPEND LINES OF lt_node_db TO mt_node_db. "from -> incl dictionary
    "dedup incl
    SORT mt_node_db BY node.
    DELETE ADJACENT DUPLICATES FROM mt_node_db COMPARING node.
*--------------------------------------------------------------------*
    IF lt_node_db IS NOT INITIAL.
      SELECT *
        FROM cross
        FOR ALL ENTRIES IN @lt_node_db
        WHERE include = @lt_node_db-include AND
              name    IN @mtr_fm_filter
         "AND type    = 'F'
        INTO TABLE @DATA(lt_cross).
      "filter message classes/messages T100A
      LOOP AT lt_cross REFERENCE INTO DATA(lr_cross).
        DATA(lr_node_db) = REF #( lt_node_db[ include = lr_cross->include ] OPTIONAL ).
        IF lr_node_db IS NOT BOUND.
          CONTINUE.
        ENDIF.
        APPEND VALUE #(
          from = lr_node_db->node
          to   = lr_cross->type && `.` &&
                 lr_cross->name &&
               COND #( WHEN lr_cross->prog IS NOT INITIAL THEN `\R:` && lr_cross->prog ELSE `` )
        ) TO rt_.
      ENDLOOP.

      SELECT *
        FROM wbcrossgt
        FOR ALL ENTRIES IN @lt_node_db
        WHERE include = @lt_node_db-include AND (
              ( name    IN @mtr_me_filter AND otype    = 'ME' ) OR
              ( name    IN @mtr_ty_filter AND otype    = 'TY' ) OR
              ( name    IN @mtr_da_filter AND otype    = 'DA' ) OR
              ( name    IN @mtr_ev_filter AND otype    = 'EV' ) OR
              ( name    IN @mtr_tk_filter AND otype    = 'TK' )
        )
        INTO TABLE @DATA(lt_cross_t).

      LOOP AT lt_cross_t REFERENCE INTO DATA(lr_cross_t).
        lr_node_db = REF #( lt_node_db[ include = lr_cross_t->include ] OPTIONAL ).
        IF lr_node_db IS NOT BOUND.
          CONTINUE.
        ENDIF.
        APPEND VALUE #(
          from = lr_node_db->node
          to   = lr_cross_t->otype && `.` &&
                 lr_cross_t->name
        ) TO rt_.
      ENDLOOP.
    ENDIF.

    LOOP AT rt_ REFERENCE INTO DATA(lr_).
      IF lr_->from = lr_->to.
        lr_->to = '<-.'. "recursive
      ENDIF.
    ENDLOOP.

*    LOOP AT lt_node_db REFERENCE INTO lr_node_db WHERE include CS 'R.' AND node CS 'T.'.
*      APPEND VALUE #(
*        from = lr_node_db->node
*        to   = lr_node_db->include
*      ) TO rt_.
*    ENDLOOP.

  ENDMETHOD.


  METHOD process_from_cache.
    DATA(ltr_node) = zcl_llm_00_edge=>range_from( it_ ).
*    APPEND LINES OF zcl_llm_00_edge=>range_from( it_ ) TO ltr_node.
    ltr_node = zcl_llm_00_edge=>compress( ltr_node ).

    DATA(lo_slice) = zcl_llm_00_slice=>new(
                       it_      = ltr_node
                       iv_slice = 5000
                     ).
    DATA:ltr_node_slice LIKE ltr_node.
    WHILE lo_slice->next( CHANGING ct_ = ltr_node_slice ).
      SELECT id, node, encl_obj_type, encl_obj_name
        FROM zllm_00_node
        WHERE seed     = @mv_seed         AND
              node     IN @ltr_node_slice AND
              devclass IN @mtr_pa_filter
        APPENDING TABLE @DATA(lt_from_id).
    ENDWHILE.

    IF lt_from_id IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    DATA:lt_from_id_slice LIKE lt_from_id.
    DATA(lo_slice_from_id) = zcl_llm_00_slice=>new(
      it_      = lt_from_id
      iv_slice = 5000
    ).

    WHILE lo_slice_from_id->next( CHANGING ct_ = lt_from_id_slice ).
      SELECT f, t
        FROM zllm_00_edge
        FOR ALL ENTRIES IN @lt_from_id_slice
        WHERE seed = @mv_seed AND
              f    = @lt_from_id_slice-id
        APPENDING TABLE @DATA(lt_edge_db).
    ENDWHILE.

    update_processed_id( CORRESPONDING #( lt_edge_db ) ).
    DATA(lt_edge_db_level) = lt_edge_db.
*--------------------------------------------------------------------*
* traverse the graph f->t, filtering f by package
* (t, pointing to the outer world, - will remain and it will be possible to
* present them differently: as one node "out of scope", as packages, or as leaves

    WHILE lines( lt_edge_db_level ) > 0.
      SELECT f,t
        FROM zllm_00_edge_i_01
        FOR ALL ENTRIES IN @lt_edge_db_level
        WHERE seed = @mv_seed AND
              f    = @lt_edge_db_level-t  AND
              devclass_f IN @mtr_pa_filter
*             devclass_t IN @mtr_pa_filter
        INTO TABLE @lt_edge_db_level.
      update_processed_id( CORRESPONDING #( lt_edge_db_level ) ).
      DELETE lt_edge_db_level WHERE t IN mtr_processed_id.
      APPEND LINES OF lt_edge_db_level TO lt_edge_db.
    ENDWHILE.

    " all levels traversed
    SORT lt_edge_db BY f t.
    DELETE ADJACENT DUPLICATES FROM lt_edge_db COMPARING f t.
*--------------------------------------------------------------------*
    IF lt_edge_db IS INITIAL.
      RETURN.
    ENDIF.

    " materializing nodes (f and t)
    SELECT *
      FROM zllm_00_node
      FOR ALL ENTRIES IN @lt_edge_db
      WHERE seed = @mv_seed AND
          ( id   = @lt_edge_db-f OR
            id   = @lt_edge_db-t )
      APPENDING TABLE @mt_node_db.

    "SORT mt_node_db by seed id.
    SORT mt_node_db BY seed node.
    DELETE ADJACENT DUPLICATES FROM mt_node_db COMPARING seed node.
*--------------------------------------------------------------------*
    " materializing as FROM and TO (string)
    LOOP AT lt_edge_db REFERENCE INTO DATA(lr_edge_db).
      DATA(lr_from) = REF #( mt_node_db[ seed = mv_seed id = lr_edge_db->f ]-node OPTIONAL ).
      DATA(lr_to)   = REF #( mt_node_db[ seed = mv_seed id = lr_edge_db->t ]-node OPTIONAL ).
      IF lr_from IS NOT BOUND.
        CONTINUE.
      ENDIF.
      IF lr_to   IS NOT BOUND.
        APPEND VALUE #(
          from = lr_from->*
          to   = '.'
        ) TO rt_.
        CONTINUE.
      ENDIF.
      IF lr_from->* = lr_to->*.
        APPEND VALUE #(
          from = lr_from->*
          to   = `<-.` "recursive
        ) TO rt_.
        CONTINUE.
      ENDIF.
      APPEND VALUE #(
        from = lr_from->*
        to   = lr_to->*
      ) TO rt_.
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


  METHOD save_edge.
    DATA: lt_edge_db TYPE zllm_00_edge_t.
    LOOP AT it_ REFERENCE INTO DATA(lr_).
      DATA(lr_from) = REF #( mt_node_db[ node = lr_->from ] OPTIONAL ) .
      IF lr_from IS NOT BOUND.
        CONTINUE.
      ENDIF.
      DATA(lr_to)   = REF #( mt_node_db[ node = lr_->to   ] OPTIONAL ) .
      IF lr_to IS NOT BOUND.
*        CONTINUE. "no need to store leaves explicitly
        lr_to = REF #( mt_node_db[ node = '.' ] OPTIONAL ) .
        IF lr_to IS NOT BOUND.
          CONTINUE.
        ENDIF.
      ENDIF.
*--------------------------------------------------------------------*
      APPEND VALUE #(
        seed = mv_seed
        f    = lr_from->id
        t    = lr_to->id
      ) TO lt_edge_db.
    ENDLOOP.
*--------------------------------------------------------------------*
    SORT lt_edge_db BY f t.
    DELETE ADJACENT DUPLICATES FROM lt_edge_db COMPARING f t.
    MODIFY zllm_00_edge FROM TABLE lt_edge_db.
  ENDMETHOD.


  METHOD save_node.
*   SELECT SINGLE *
*     FROM  zllm_00_node
*     WHERE id = '00000000000000000000000000000000' AND
*           seed = @mv_seed
*     INTO @data(ls_leaf).
*   MODIFY zllm_00_node FROM @( VALUE zllm_00_node( seed = mv_seed id = '00000000000000000000000000000000' ) ).
*   MODIFY zllm_00_node FROM @( VALUE #( seed = mv_seed id = '00000000000000000000000000000000' node = '.' ) ).
    APPEND VALUE #( seed = mv_seed id = '00000000000000000000000000000001' node = '.'          devclass = 'outOfScope' ) TO mt_node_db.
    APPEND VALUE #( seed = mv_seed id = '00000000000000000000000000000002' node = '<-.'                                ) TO mt_node_db.
    APPEND VALUE #( seed = mv_seed id = '00000000000000000000000000000003' node = ','          devclass = 'outOfScope' ) TO mt_node_db.
    APPEND VALUE #( seed = mv_seed id = '00000000000000000000000000000004' node = 'notFound'   devclass = 'outOfScope' ) TO mt_node_db.
    APPEND VALUE #( seed = mv_seed id = '00000000000000000000000000000005' node = 'outOfScope' devclass = 'outOfScope' ) TO mt_node_db.

    SELECT *
      FROM zllm_00_node
      FOR ALL ENTRIES IN @mt_node_db
      WHERE seed = @mv_seed AND
            node = @mt_node_db-node
      APPENDING TABLE @mt_node_db.
*--------------------------------------------------------------------*
    SORT mt_node_db BY node id DESCENDING devclass DESCENDING.
    DELETE ADJACENT DUPLICATES FROM mt_node_db COMPARING node.
*--------------------------------------------------------------------*
*    DATA(lt_node_db) = mt_node_db.
*    DELETE lt_node_db WHERE id IS NOT INITIAL.
*--------------------------------------------------------------------*
    LOOP AT mt_node_db REFERENCE INTO DATA(lr_node_db) WHERE id IS INITIAL.
      lr_node_db->seed = mv_seed.
      lr_node_db->id   = zcl_llm=>guid( ).
    ENDLOOP.
    MODIFY zllm_00_node FROM TABLE mt_node_db.
  ENDMETHOD.


  METHOD to_range_incl.

    rtr_ = VALUE ttr_incl( FOR ls_ IN it_
      ( sign   = 'I'
        option = 'EQ'
        low = ls_-incl )
    ).

  ENDMETHOD.


  METHOD update_processed.

    APPEND LINES OF edge_to_range_edge( it_ ) TO mtr_processed.
    SORT mtr_processed BY low.
    DELETE ADJACENT DUPLICATES FROM mtr_processed.

  ENDMETHOD.


  METHOD update_processed_from_range.

    APPEND LINES OF itr_ TO mtr_processed.
    SORT mtr_processed BY low.
    DELETE ADJACENT DUPLICATES FROM mtr_processed.

  ENDMETHOD.


  METHOD update_processed_id.

    APPEND LINES OF id_to_range_id( it_ ) TO mtr_processed_id.
    SORT mtr_processed_id BY low.
    DELETE ADJACENT DUPLICATES FROM mtr_processed_id.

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


  METHOD _get_ctx_node.
    rs_ = zcl_llm_00_yaac_ctx=>get_ctx_node( iv_ ).
  ENDMETHOD.


  method _GET_INCLUDES_FOR.
  endmethod.


  METHOD _transaction_to_node.
    SELECT SINGLE *
      FROM tstc
      WHERE tcode = @iv_
      INTO @DATA(ls_).

    IF sy-subrc NE 0.
      RETURN.
    ENDIF.
*    rs_ = CORRESPONDING #( _get_ctx_node( CONV #( ls_-pgmna ) ) ).
*    rs_ = VALUE #(
*      node = iv_
*    ).

  ENDMETHOD.
ENDCLASS.
