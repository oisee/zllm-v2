class ZCL_LLM_00_GRAPH_TO_DOC definition
  public
  final
  create private .

public section.

  types:
*    TYPES: BEGIN OF ts_res,
*             res  TYPE REF TO zif_llm_00_step_result,
**            file TYPE REF TO zif_llm_00_file,
**            abap TYPE string,
*           END OF ts_res.
    tt_res TYPE STANDARD TABLE OF REF TO zif_llm_00_step_result WITH DEFAULT KEY .

  class-methods NEW
    importing
      !IT_NODE type ZCL_LLM_00_CGI=>TT_NODE_DB
      !IT_EDGE type ZCL_LLM_00_CGI=>TT_E
    returning
      value(RO_) type ref to ZCL_LLM_00_GRAPH_TO_DOC .
  methods RENDER
    raising
      ZCX_S .
  methods COMMIT .
  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mt_node TYPE zcl_llm_00_cgi=>tt_node_db .
    DATA mt_edge TYPE zcl_llm_00_cgi=>tt_e .
    DATA mo_e TYPE REF TO zcl_llm_00_es.

    METHODS constructor
      IMPORTING
        !it_node TYPE zcl_llm_00_cgi=>tt_node_db
        !it_edge TYPE zcl_llm_00_cgi=>tt_e .
ENDCLASS.



CLASS ZCL_LLM_00_GRAPH_TO_DOC IMPLEMENTATION.


  METHOD commit.
    COMMIT WORK AND WAIT.
  ENDMETHOD.


  METHOD constructor.

    mt_node = it_node.
    mt_edge = it_edge.
    mo_e = zcl_llm_00_es=>new( mt_edge ).

  ENDMETHOD.


  METHOD new.

    ro_ = NEW zcl_llm_00_graph_to_doc(
      it_node = it_node
      it_edge = it_edge
    ).

  ENDMETHOD.


  METHOD render.
    DATA:lt_string TYPE zif_llm=>string_t.
    DATA(lt_edge) = mt_edge.
    DATA(ltr_leaf) = mo_e->leaf( mt_edge ). "lowest level 1st iteration


    DATA: lt_doc TYPE STANDARD TABLE OF REF TO zcl_llm_00_node_to_doc.
    DATA: lt_res TYPE tt_res.

    WHILE ltr_leaf IS NOT INITIAL.
      LOOP AT mt_node REFERENCE INTO DATA(lr_node) WHERE id IN ltr_leaf.
        IF lr_node->devclass(1) CN 'ZY$'.
          CONTINUE.
        ENDIF.
        DATA(lo_doc) = zcl_llm_00_node_to_doc=>new( lr_node->* ).

*        APPEND |{ lr_node->obj_type }:{ lr_node->obj_name } - { lr_node->encl_obj_type }:{ lr_node->encl_obj_name }|
*        TO lt_string.

        DATA  lt_rel_res TYPE tt_res.
        CLEAR lt_rel_res.
        DATA(lt_rel) = VALUE zif_llm=>string_t( ).
        LOOP AT mt_edge REFERENCE INTO DATA(lr_echild) WHERE from = lr_node->id.
          READ TABLE mt_node REFERENCE INTO DATA(lr_nchild) WITH KEY id = lr_echild->to.
          IF sy-subrc = 0.
*            APPEND |  --> { lr_nchild->obj_type }:{ lr_nchild->obj_name } - { lr_nchild->encl_obj_type }:{ lr_nchild->encl_obj_name }|
*            TO lt_string.
            DATA(lo_rel) = zcl_llm_00_node_to_doc=>new( lr_nchild->* ).
            APPEND lo_rel->render( ) TO lt_rel_res.
          ENDIF.
        ENDLOOP.

        LOOP AT lt_rel_res INTO DATA(lo_rel_res).
          DATA(lv_res) = lo_rel_res->to_string( ).
          APPEND lv_res TO lt_rel.
        ENDLOOP.

        DATA(lo_res) = lo_doc->render( lt_rel ).
        APPEND lo_res TO lt_res.
        APPEND lo_doc TO lt_doc.
      ENDLOOP.
      lt_edge  = mo_e->trim( lt_edge ).
      ltr_leaf = mo_e->leaf( lt_edge ).
    ENDWHILE.


    LOOP AT lt_res INTO lo_res.
      DATA(lv_) = lo_res->to_string( ).
    ENDLOOP.
    LOOP AT lt_doc INTO lo_doc.
      lo_doc->save( ).
    ENDLOOP.
*--------------------------------------------------------------------*
    CLEAR lt_res.
    CLEAR lt_doc.
    DATA(ltr_root) = mo_e->root( mt_edge ).

    LOOP AT mt_node REFERENCE INTO lr_node WHERE id IN ltr_root.
      IF lr_node->devclass(1) CN 'ZY$'.
        CONTINUE.
      ENDIF.
      lo_doc = zcl_llm_00_node_to_doc=>new( lr_node->* ).

*     APPEND |{ lr_node->obj_type }:{ lr_node->obj_name } - { lr_node->encl_obj_type }:{ lr_node->encl_obj_name }|
*     TO lt_string.

      "DATA  lt_rel_res TYPE tt_res.
      CLEAR lt_rel_res.
      lt_rel = VALUE zif_llm=>string_t( ).
      LOOP AT mt_edge REFERENCE INTO lr_echild WHERE from = lr_node->id.
        READ TABLE mt_node REFERENCE INTO lr_nchild WITH KEY id = lr_echild->to.
        IF sy-subrc = 0.
*            APPEND |  --> { lr_nchild->obj_type }:{ lr_nchild->obj_name } - { lr_nchild->encl_obj_type }:{ lr_nchild->encl_obj_name }|
*            TO lt_string.
          lo_rel = zcl_llm_00_node_to_doc=>new( lr_nchild->* ).
          APPEND lo_rel->render( ) TO lt_rel_res.
        ENDIF.
      ENDLOOP.

      LOOP AT lt_rel_res INTO lo_rel_res.
        lv_res = lo_rel_res->to_string( ).
        APPEND lv_res TO lt_rel.
      ENDLOOP.

      lo_res = lo_doc->render( lt_rel ).
      APPEND lo_res TO lt_res.
      APPEND lo_doc TO lt_doc.
    ENDLOOP.
    lt_edge  = mo_e->trim( lt_edge ).
    ltr_leaf = mo_e->leaf( lt_edge ).

    LOOP AT lt_res INTO lo_res.
      lv_ = lo_res->to_string( ).
      APPEND lv_ to lt_string.
    ENDLOOP.
    LOOP AT lt_doc INTO lo_doc.
      lo_doc->save( ).
    ENDLOOP.

    DATA(lo_md) = zcl_markdown=>new( ).
    DATA(lv_html) = lo_md->text( zcl_llm=>tab_to_string( lt_string ) ).

    cl_demo_output=>set_mode( cl_demo_output=>html_mode ).
    cl_demo_output=>display_html(
      lv_html
    ).
  ENDMETHOD.
ENDCLASS.
