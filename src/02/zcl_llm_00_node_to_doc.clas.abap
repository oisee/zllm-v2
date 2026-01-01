class ZCL_LLM_00_NODE_TO_DOC definition
  public
  final
  create private .

public section.

  types STRING_T type ZIF_LLM=>STRING_T .
  types:
    BEGIN OF ts_doc,
        source        TYPE string,
        documentation TYPE string,
        autodoc       TYPE string,
        related       TYPE string_t,
        flow          TYPE string,
      END OF ts_doc .

  class-methods CLASS_CONSTRUCTOR .
  class-methods NEW
    importing
      !IS_NODE type ZCL_LLM_00_CGI=>TS_NODE_DB
    returning
      value(RO_) type ref to ZCL_LLM_00_NODE_TO_DOC
    raising
      ZCX_S .
  class-methods NEW_BY_URI
    importing
      !IV_ type ZLLM_00_NODE-NODE
    returning
      value(RO_) type ref to ZCL_LLM_00_NODE_TO_DOC
    raising
      ZCX_S .
  methods RENDER
    importing
      !IT_RELATED type ZIF_LLM=>STRING_T optional
    returning
      value(RO_) type ref to ZIF_LLM_00_STEP_RESULT
    raising
      ZCX_S .
  methods SAVE .
  class-methods NEW_BY_ID
    importing
      !IV_ type ZLLM_00_NODE-ID
    returning
      value(RO_) type ref to ZCL_LLM_00_NODE_TO_DOC .
  PROTECTED SECTION.
private section.

  data MS_ type ZLLM_00_DOC .
  data MS_NODE type ZCL_LLM_00_CGI=>TS_NODE_DB .
  data MV_ID type ZCL_LLM_00_CGI=>TS_NODE_DB-ID .
*   DATA mv_doc  TYPE string.
  data MO_DOC type ref to ZIF_LLM_00_STEP_RESULT .
  class-data GO_FL type ref to ZIF_LLM_00_FILE_LIST .
  class-data GO_CACHE type ref to ZIF_LLM_00_CACHE .
  class-data GO_LLM type ref to ZIF_LLM_00_LLM_LAZY .
  class-data GO_STEP type ref to ZIF_LLM_00_STEP_LAZY .
  class-data GO_FLOW type ref to ZIF_LLM_00_FLOW_LAZY .
  class-data GO_FORMULA type ref to ZIF_LLM_00_FORMULA .
  data MV_NODE type ZCL_LLM_00_CGI=>TS_NODE_DB-NODE .

  methods CONSTRUCTOR
    importing
      !IS_NODE type ZCL_LLM_00_CGI=>TS_NODE_DB .
ENDCLASS.



CLASS ZCL_LLM_00_NODE_TO_DOC IMPLEMENTATION.


  METHOD class_constructor.

    DATA(lv_bin) = `$ZRAY_` && sy-uname.

    SELECT SINGLE *
      FROM zllm_00_bin
      WHERE bin = @lv_bin
      INTO @DATA(ls_bin).
    IF sy-subrc NE 0.
      lv_bin = `$ZRAY`.
    ENDIF.

    go_fl = zcl_llm_00_file_list_bin=>new_from_bin(
      iv_bin   = lv_bin
      iv_mask = '*.env;*.md'
    ).

    go_cache = zcl_llm_00_cache=>new( ).

    go_llm = zcl_llm_00_llm_lazy=>new_from_file(
     io_      = go_fl->get_by_name( 'DEFAULT.ENV'     )
     io_cache = go_cache
    ). "smart = gpt-4o

*--------------------------------------------------------------------*
    go_formula = zcl_llm_00_formula=>new_from_name(
      io_fl     = go_fl
      iv_name   = 'document'
    ).

    go_step = zcl_llm_00_step_lazy=>new_from_formula(
      io_       = go_formula
      io_llm    = go_llm
    ).

    " this flow is from one step
    go_flow = zcl_llm_00_flow_lazy=>new( VALUE #(
      ( go_step )
    ) ).

  ENDMETHOD.


  METHOD constructor.

    ms_node = is_node.
    mv_id   = is_node-id.
    mv_node = is_node-node.

    SELECT SINGLE *
      FROM zllm_00_doc
     "WHERE id = @mv_id
      WHERE node = @mv_node
      INTO CORRESPONDING FIELDS OF @ms_.

    IF sy-subrc NE 0.
      RETURN.
    ENDIF.

    mo_doc = zcl_llm_00_step_result=>new_from_string( ms_-doc ).

  ENDMETHOD.


  METHOD new.

    ro_ = NEW zcl_llm_00_node_to_doc( is_node ).

  ENDMETHOD.


  METHOD new_by_id.

    SELECT SINGLE *
      FROM zllm_00_node
     WHERE id = @iv_
      INTO @DATA(ls_node).

    IF sy-subrc NE 0.
      MESSAGE e000 WITH iv_ INTO DATA(lv_).
      zcx_s=>raise( sy ).
      RETURN.
    ENDIF.

    ro_ = NEW zcl_llm_00_node_to_doc( ls_node ).

  ENDMETHOD.


  METHOD new_by_uri.

    SELECT SINGLE *
      FROM zllm_00_node
     WHERE node = @iv_
      INTO @DATA(ls_node).

    IF sy-subrc NE 0.
      MESSAGE e000 WITH iv_ INTO DATA(lv_).
      zcx_s=>raise( sy ).
      RETURN.
    ENDIF.
    ro_ = NEW zcl_llm_00_node_to_doc( ls_node ).
  ENDMETHOD.


  METHOD render.

    IF mo_doc IS BOUND.
      ro_ = mo_doc.
      RETURN.
    ENDIF.

    CASE ms_node-obj_type.
      WHEN 'CLAS'.
        DATA(lt_src) = zcl_llm_00_yaac_ctx_clas=>get_src(
            EXPORTING
              iv_     = CONV #( ms_node-obj_name )
*            IMPORTING
*              et_test =
*              ev_desc =
          ).
      WHEN 'METH'.
        IF ms_node-encl_obj_name IS NOT INITIAL.
          lt_src = zcl_llm_00_yaac_ctx_clas=>get_src(
            EXPORTING
              iv_     = CONV #( ms_node-encl_obj_name )
*         IMPORTING
*           et_test =
*           ev_desc =
          ).
        ELSE.
          lt_src = zcl_llm_00_yaac_ctx_clas=>get_src(
            EXPORTING
              iv_     = CONV #( ms_node-obj_name )
*           IMPORTING
*             et_test =
*             ev_desc =
          ).
        ENDIF.
      WHEN 'FUNC'.
        lt_src = zcl_llm_00_yaac_ctx_fugr=>get_src(
          EXPORTING
            iv_     = CONV #( ms_node-obj_name )
*          IMPORTING
*            ev_desc =
        ).
      WHEN 'FUGR'.
        lt_src = VALUE #(
          ( |{ ms_node-obj_type } { ms_node-obj_name } | )
        ).
*        lt_src = zcl_llm_00_yaac_ctx_fugr=>get_src(
*          EXPORTING
*            iv_     = CONV #( ms_node-obj_name )
**          IMPORTING
**            ev_desc =
*        ).
      WHEN 'REPS'.
        lt_src = zcl_llm_00_yaac_ctx_prog=>get_src(
           EXPORTING
             iv_     = CONV #( ms_node-obj_name )
*          IMPORTING
*            ev_desc =                  " Description
*            et_incl =                  " Character Type Table
        ).
      WHEN 'PROG'.
        lt_src = zcl_llm_00_yaac_ctx_prog=>get_src(
           EXPORTING
             iv_     = CONV #( ms_node-obj_name )
*          IMPORTING
*            ev_desc =                  " Description
*            et_incl =                  " Character Type Table
        ).
      WHEN OTHERS.
    ENDCASE.

    DATA(ls_in)  = VALUE ts_doc(
      source  = zcl_llm=>tab_to_string( lt_src )
      related = it_related
    ).

    mo_doc = go_step->start(
      ir_ = REF #( ls_in )
    ).
    ro_ = mo_doc.

*    DATA(lr_res) = lo_res->collect( ).
*    DATA(lv_res) = zcl_llm_00_json=>to_json( lr_res ).
*
*    mv_doc = |TYPE:{ ms_node-obj_type } NAME:{ ms_node-obj_name } | && zif_llm=>n &&
*          lv_res.
*
*
*    rv_ = mv_doc.

*    DATA(ltr_leaf) = mo_e->leaf( mt_edge ).
*    WHILE ltr_leaf IS NOT INITIAL.
*      LOOP AT mt_node REFERENCE INTO DATA(lr_node) WHERE id IN ltr_leaf.
*        data(lo_doc) = zcl_llm_00_node_to_doc=>new( lr_node->* ).
*        lo_doc->render( ).
*        lo_doc->save( ).
*      ENDLOOP.
*      mt_edge = mo_e->trim( mt_edge ).
*      DATA(ltr_leaf) = mo_e->leaf( ).
*    ENDWHILE.
  ENDMETHOD.


  METHOD save.
    ms_ = CORRESPONDING #( ms_node ).
    IF mo_doc is BOUND.
      ms_-doc = mo_doc->to_string( ).
    ELSE.
      ms_-doc = '???'.
    ENDIF.
    GET TIME STAMP FIELD ms_-ts.
    ms_-cdate = sy-datum.
    MODIFY zllm_00_doc FROM ms_.
    COMMIT WORK AND WAIT.
  ENDMETHOD.
ENDCLASS.
