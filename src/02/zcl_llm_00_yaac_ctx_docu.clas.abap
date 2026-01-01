CLASS zcl_llm_00_yaac_ctx_docu DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.
    TYPES: string_t TYPE Zif_LLM_00_types=>string_t.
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

    CLASS-METHODS get_documentation
      IMPORTING
        !iv_name   TYPE string
        !iv_type   TYPE string
      RETURNING
        VALUE(rt_) TYPE string_t .
  PROTECTED SECTION.

  PRIVATE SECTION.

    DATA mo_gui_abap_editor TYPE REF TO cl_gui_abapedit .
    DATA mv_main TYPE ts_ctx-mainprogname .
    DATA mv_incl TYPE ts_ctx-includename .
ENDCLASS.



CLASS zcl_llm_00_yaac_ctx_docu IMPLEMENTATION.


  METHOD get_documentation.

    DATA: lv_doktitle TYPE dsyst-doktitle,
          lv_head     TYPE thead,
          lv_id       TYPE dokil-id.

    DATA(lv_name) = iv_name.

    CASE iv_type.
      WHEN 'CLAS'.
        lv_id = 'CL'.
      WHEN 'DOMA'.
        lv_id = 'DO'.
      WHEN 'DTEL'.
        lv_id = 'DE'.
      WHEN 'FUGR'.
        lv_id = 'RE'. " FG documentation = FG main program
        lv_name = 'SAPL' && iv_name.
      WHEN 'FUNC'.
        lv_id = 'FU'. "FM (Function Module)
      WHEN 'PROG'.
        lv_id = 'RE'.
      WHEN 'TABL'.
        lv_id = 'TB'.
      WHEN 'TTYP'.
        lv_id = 'TT'.
*      WHEN 'WAPA'.
*        lv_id = 'TT'.
*      WHEN 'WDYN'.
*        lv_id = 'TT'.
      WHEN 'SHLP'.
        lv_id = 'DH'.
      WHEN 'NROB'.
        lv_id = 'NR'.
    ENDCASE.

    SELECT SINGLE *
      FROM dokil
      INTO @DATA(ls_dokil)
      WHERE id     = @lv_id
        AND object = @lv_name
        AND langu  = @sy-langu.

    IF sy-subrc NE 0.
      RETURN.
    ENDIF.

    DATA: lt_tline TYPE tline_tab.

    CALL FUNCTION 'DOCU_READ'
      EXPORTING
        id       = ls_dokil-id
        langu    = ls_dokil-langu
        object   = ls_dokil-object
        typ      = ls_dokil-typ
        version  = ls_dokil-version
      IMPORTING
        doktitle = lv_doktitle
        head     = lv_head
      TABLES
        line     = lt_tline.

    "@todo convert docs to MARKDOWN
    IF lt_tline IS INITIAL.
      RETURN.
    ENDIF.
    APPEND |"$. region    { iv_type } { iv_name } Documentation \{| TO rt_.
    LOOP AT lt_tline REFERENCE INTO DATA(lr_tline).
      APPEND CONV #( lr_tline->tdline ) TO rt_.
    ENDLOOP.
    APPEND |"$. endregion { iv_type } { iv_name } Documentation \}| TO rt_.
  ENDMETHOD.
ENDCLASS.
