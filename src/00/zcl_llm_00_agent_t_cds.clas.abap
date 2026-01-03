CLASS zcl_llm_00_agent_t_cds DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_dep,
             ddlname    TYPE ddlname,
             objectname TYPE sobj_name,
             objecttype TYPE trobjtype,
           END OF ty_dep,
           tt_dep TYPE STANDARD TABLE OF ty_dep WITH EMPTY KEY.

    METHODS get_cds_source
      IMPORTING iv_name    TYPE ddlname
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_cds_dependencies
      IMPORTING iv_name    TYPE ddlname
      RETURNING VALUE(rv_) TYPE string.

ENDCLASS.

CLASS zcl_llm_00_agent_t_cds IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_cds'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Get CDS view definition (DDL source) and its base objects. ' &&
          'Returns the CDS DDL source code.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'name'
               iv_desc = 'CDS view name (e.g., I_COSTCENTER, DEMO_CDS_SPFLI)' ).
    add_param( iv_name = 'include_deps'
               iv_type = 'boolean'
               iv_desc = 'Include list of base objects. Default: true.'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_name TYPE ddlname.
    DATA lv_include_deps TYPE abap_bool.
    DATA lv_result TYPE string.

    lv_name = to_upper( get_arg( 'name' ) ).
    lv_include_deps = get_arg_bool( 'include_deps' ).

    IF lv_name IS INITIAL.
      fail( 'Parameter name is required' ).
      RETURN.
    ENDIF.

    IF NOT has_arg( 'include_deps' ).
      lv_include_deps = abap_true.
    ENDIF.

    lv_result = get_cds_source( lv_name ).

    IF lv_result IS INITIAL.
      fail( |CDS view { lv_name } not found| ).
      RETURN.
    ENDIF.

    IF lv_include_deps = abap_true.
      DATA(lv_deps) = get_cds_dependencies( lv_name ).
      IF lv_deps IS NOT INITIAL.
        lv_result = lv_result && |\n\n| && lv_deps.
      ENDIF.
    ENDIF.

    rv_ = lv_result.
  ENDMETHOD.

  METHOD get_cds_source.
    DATA lv_source TYPE string.
    DATA lv_ddlname TYPE ddlname.
    DATA lv_ddtext TYPE ddtext.

    lv_ddlname = iv_name.

    " Read from DDDDLSRC table
    SELECT SINGLE source FROM ddddlsrc
      WHERE ddlname = @lv_ddlname AND as4local = 'A'
      INTO @lv_source.

    IF sy-subrc <> 0 OR lv_source IS INITIAL.
      RETURN.
    ENDIF.

    " Get description from text table
    SELECT SINGLE ddtext FROM ddddlsrct
      WHERE ddlname = @lv_ddlname
        AND ddlanguage = @sy-langu
        AND as4local = 'A'
      INTO @lv_ddtext.

    rv_ = |CDS View: { iv_name }|.
    IF lv_ddtext IS NOT INITIAL.
      rv_ = rv_ && |\nDescription: { lv_ddtext }|.
    ENDIF.
    rv_ = rv_ && |\n\nDDL Source:\n|.
    rv_ = rv_ && lv_source.
  ENDMETHOD.

  METHOD get_cds_dependencies.
    DATA lt_deps TYPE tt_dep.

    SELECT ddlname, objectname, objecttype
      FROM ddldependency
      WHERE ddlname = @iv_name AND state = 'A'
      INTO TABLE @lt_deps.

    IF sy-subrc <> 0 OR lines( lt_deps ) = 0.
      RETURN.
    ENDIF.

    rv_ = |Base Objects (dependencies):\n|.
    rv_ = rv_ && |{ repeat( val = '-' occ = 50 ) }\n|.

    DATA lv_prev_type TYPE trobjtype.
    SORT lt_deps BY objecttype objectname.

    LOOP AT lt_deps INTO DATA(ls_dep).
      IF ls_dep-objecttype <> lv_prev_type.
        DATA lv_type_text TYPE string.
        lv_type_text = SWITCH #( ls_dep-objecttype
          WHEN 'TABL' THEN 'Tables'
          WHEN 'VIEW' THEN 'Database Views'
          WHEN 'STOB' THEN 'CDS Views'
          WHEN 'DTEL' THEN 'Data Elements'
          ELSE ls_dep-objecttype ).
        rv_ = rv_ && |\n{ lv_type_text }:\n|.
        lv_prev_type = ls_dep-objecttype.
      ENDIF.

      DATA lv_desc TYPE string.
      CLEAR lv_desc.
      CASE ls_dep-objecttype.
        WHEN 'TABL' OR 'VIEW'.
          SELECT SINGLE ddtext FROM dd02t
            WHERE tabname = @ls_dep-objectname
              AND ddlanguage = @sy-langu AND as4local = 'A'
            INTO @lv_desc.
        WHEN 'STOB'.
          SELECT SINGLE ddtext FROM ddddlsrct
            WHERE ddlname = @ls_dep-objectname
              AND ddlanguage = @sy-langu AND as4local = 'A'
            INTO @lv_desc.
        WHEN 'DTEL'.
          SELECT SINGLE ddtext FROM dd04t
            WHERE rollname = @ls_dep-objectname
              AND ddlanguage = @sy-langu AND as4local = 'A'
            INTO @lv_desc.
      ENDCASE.

      rv_ = rv_ && |  { ls_dep-objectname }|.
      IF lv_desc IS NOT INITIAL.
        rv_ = rv_ && | - { lv_desc }|.
      ENDIF.
      rv_ = rv_ && |\n|.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
