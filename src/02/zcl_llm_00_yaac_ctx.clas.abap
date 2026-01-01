CLASS zcl_llm_00_yaac_ctx DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ts_ctx_node,
        devclass      TYPE devclass,
        obj_type      TYPE trobjtype,
        obj_name      TYPE trobj_name,
        encl_obj_type TYPE trobjtype,
        encl_obj_name TYPE trobj_name,
        include       TYPE progname,
      END OF ts_ctx_node .
    TYPES ts_ctx TYPE zif_llm_00_yaac_ae=>ts_ctx .
    TYPES ts_ctx_type TYPE zif_llm_00_yaac_ae=>ts_ctx_type .
    TYPES:
      BEGIN OF ts_ec,
        src    TYPE REF TO rswsourcet,
        cur    TYPE REF TO zif_llm_00_yaac_ae=>ts_cursor,
        key    TYPE smodi_log_key,
        v1     TYPE trdir-name,
        v2     TYPE trdir-name,
        v3     TYPE pgmid,
        v4     TYPE trobjtype,
        v5     TYPE trobj_name,
        sel    TYPE string,
        editor TYPE REF TO cl_gui_abapedit,
      END OF ts_ec .

    DATA ms_ec TYPE ts_ec .

    CLASS-METHODS get_context_type
      IMPORTING
        !iv_main   TYPE ts_ctx-mainprogname
        !iv_incl   TYPE ts_ctx-includename OPTIONAL
      RETURNING
        VALUE(rs_) TYPE ts_ctx_type .
    METHODS get_editor_context
      RETURNING
        VALUE(rs_) TYPE ts_ec .
    CLASS-METHODS new
      IMPORTING
        !iv_main   TYPE ts_ctx-mainprogname OPTIONAL
        !iv_incl   TYPE ts_ctx-includename OPTIONAL
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_yaac_ctx .
    CLASS-METHODS get_ctx_node
      IMPORTING
        !iv_          TYPE ts_ctx_node-include
        !iv_namespase TYPE string OPTIONAL
      RETURNING
        VALUE(rs_)    TYPE ts_ctx_node .
  PROTECTED SECTION.

  PRIVATE SECTION.
    METHODS constructor
      IMPORTING
        !iv_main TYPE ts_ctx-mainprogname
        !iv_incl TYPE ts_ctx-includename.
    DATA mo_gui_abap_editor TYPE REF TO cl_gui_abapedit .
    DATA:
      mv_main TYPE ts_ctx-mainprogname,
      mv_incl TYPE ts_ctx-includename.

ENDCLASS.



CLASS ZCL_LLM_00_YAAC_CTX IMPLEMENTATION.


  METHOD constructor.
    mv_main = iv_main.
    mv_incl = iv_incl.
  ENDMETHOD.


  METHOD get_context_type.
*    IF iv_main IS INITIAL.
*      DATA(lv_main) = iv_main.
*    ELSE.
*      lv_main = mv_main.
*    ENDIF.
*    IF iv_incl IS INITIAL.
*      DATA(lv_incl) = iv_incl.
*    ELSE.
*      lv_incl = mv_incl.
*    ENDIF.
*--------------------------------------------------------------------*
*    DATA lv_include            TYPE progname.
*    DATA lv_object             TYPE trobjtype.
*    DATA lv_obj_name           TYPE trobj_name.
*    DATA lv_enclosing_obj_name TYPE trobj_name.
*    DATA lv_enclosing_object   TYPE trobjtype.

    CALL FUNCTION 'RS_PROGNAME_DECIDER'
      EXPORTING
        include            = iv_main
      IMPORTING
        object             = rs_-m-object
        obj_name           = rs_-m-obj_name
        enclosing_obj_name = rs_-m-enclosing_obj_name
        enclosing_object   = rs_-m-enclosing_object
      EXCEPTIONS
        not_decideable     = 1.
*--------------------------------------------------------------------*
    IF iv_incl IS INITIAL.
      RETURN.
    ENDIF.

    CALL FUNCTION 'RS_PROGNAME_DECIDER'
      EXPORTING
        include            = iv_incl
      IMPORTING
        object             = rs_-i-object
        obj_name           = rs_-i-obj_name
        enclosing_obj_name = rs_-i-enclosing_obj_name
        enclosing_object   = rs_-i-enclosing_object
      EXCEPTIONS
        not_decideable     = 1.

  ENDMETHOD.


  METHOD get_ctx_node.
    IF iv_ IS INITIAL.
      RETURN.
    ENDIF.

    rs_-include = iv_.

    CALL FUNCTION 'RS_PROGNAME_DECIDER'
      EXPORTING
        include            = rs_-include
      IMPORTING
        object             = rs_-obj_type
        obj_name           = rs_-obj_name
        enclosing_object   = rs_-encl_obj_type
        enclosing_obj_name = rs_-encl_obj_name
      EXCEPTIONS
        not_decideable     = 1.

    IF sy-subrc NE 0.
      RETURN.
    ENDIF.

    IF rs_-encl_obj_type = 'FUGR'.
      IF rs_-encl_obj_name CS '/SAPL'.
        DATA(lv_fugr) = rs_-encl_obj_name.
        REPLACE FIRST OCCURRENCE OF '/SAPL' IN lv_fugr WITH `/`.
        rs_-encl_obj_name = lv_fugr.
      ELSE.
        rs_-encl_obj_name = rs_-encl_obj_name+4.
      ENDIF.
    ENDIF.

    SELECT SINGLE devclass
      FROM tadir
      WHERE object   = @rs_-encl_obj_type AND
            obj_name = @rs_-encl_obj_name
      INTO @rs_-devclass.

    IF sy-subrc = 0.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    "   function group (?)
    SELECT SINGLE *
      FROM tfdir
      WHERE pname_main = @rs_-include
      INTO @DATA(ls_tfdir).
    IF sy-subrc NE 0.
      "I do not know!
      CLEAR rs_.
      rs_-include = iv_.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    rs_ = CORRESPONDING #( zcl_llm_00_yaac_ctx_fugr=>get_node_deep( CONV #( ls_tfdir-funcname ) ) ).
    rs_-obj_name = rs_-encl_obj_name.
    rs_-obj_type = rs_-encl_obj_type.
    rs_-include  = iv_.

  ENDMETHOD.


  METHOD get_editor_context.
*
*    DATA lc_c_handle        TYPE c LENGTH 40 VALUE '(SAPLLOCAL_EDT1)C_HANDLE'.
*    DATA lo_handle          TYPE REF TO object.
*
*    DATA lv_deployment      TYPE rvari_val_255.
*
*    FIELD-SYMBOLS <lfo_wb_editor> TYPE REF TO cl_wb_editor.
*    ASSIGN (lc_c_handle) TO <lfo_wb_editor>.
*
*    IF <lfo_wb_editor> IS ASSIGNED.
*      lo_handle = <lfo_wb_editor>->get_control_handle( ) . "IMPORTING handle = lo_handle ).
*      "<lfo_wb_editor>->get_control_handle( IMPORTING handle = lo_handle ).
*      mo_gui_abap_editor ?= lo_handle.
*      IF mo_gui_abap_editor IS BOUND.
*        mo_gui_abap_editor->get_selected_text_as_stream(
*          IMPORTING  selected_text = ms_ec-sel
*          EXCEPTIONS error_dp = 1
*          OTHERS              = 2
*        ).
*      ENDIF.
*      ms_ec-editor = mo_gui_abap_editor.
*    ENDIF.
*
**    DATA mr_src TYPE REF TO rswsourcet .
**    DATA mr_cur TYPE REF TO zif_llm_00_yaac_ae=>ts_cursor .
**    DATA ms_key TYPE smodi_log_key .
**    DATA mv_1 TYPE trdir-name .
**    DATA mv_2 TYPE trdir-name .
**    DATA mv_3 TYPE pgmid .
**    DATA mv_4 TYPE trobjtype .
**    DATA mv_5 TYPE trobj_name .
*
*
*    CALL FUNCTION 'ZOAI_01_IMPORT_ABAP_EDITOR_CTX'
*      IMPORTING
*        er_src = ms_ec-src
*        er_cur = ms_ec-cur
*        es_key = ms_ec-key
*        ev_1   = ms_ec-v1
*        ev_2   = ms_ec-v2
*        ev_3   = ms_ec-v3
*        ev_4   = ms_ec-v4
*        ev_5   = ms_ec-v5.
*
*    rs_ = ms_ec.
*
**    ro_ = NEW #(
**      is_cursor  = er_cur->*
**      iv_keyword = iv_
**      is_smodi   = es_key
**      ir_        = REF #( ct_ )
**      ir_fs      = er_src
**    ).
*

  ENDMETHOD.


  METHOD new.
    ro_ = NEW zcl_llm_00_yaac_ctx(
      iv_main = iv_main
      iv_incl = iv_incl
    ).
  ENDMETHOD.
ENDCLASS.
