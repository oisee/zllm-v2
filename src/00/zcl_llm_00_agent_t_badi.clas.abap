CLASS zcl_llm_00_agent_t_badi DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params REDEFINITION.
    METHODS execute REDEFINITION.

ENDCLASS.

CLASS zcl_llm_00_agent_t_badi IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_badi_implementations'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Find BAdI and enhancement implementations. ' &&
          'Search by name pattern or package. ' &&
          'Shows enhancement objects (ENHO), spots (ENHS), BAdI definitions. ' &&
          'Useful for finding custom enhancements like tax calculation BAdIs.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'pattern' iv_desc = 'Name pattern with * wildcard (e.g., *TAX*, *VERTEX*, BADI_SD*)' ).
    add_param( iv_name = 'package' iv_desc = 'Filter by package (e.g., $TMP, Z*)' iv_required = abap_false ).
    add_param( iv_name = 'object_type' iv_desc = 'Filter: ENHO (impl), ENHS (spot), ENHC (composite), or * for all' iv_required = abap_false ).
    add_param( iv_name = 'max_results' iv_type = 'integer' iv_desc = 'Maximum results (default: 50)' iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    TYPES: BEGIN OF ts_enh,
             object   TYPE trobjtype,
             obj_name TYPE sobj_name,
             devclass TYPE devclass,
           END OF ts_enh.
    DATA lt_results TYPE STANDARD TABLE OF ts_enh WITH EMPTY KEY.

    " Get parameters
    DATA(lv_pattern) = to_upper( get_arg( 'pattern' ) ).
    DATA(lv_package) = to_upper( get_arg( 'package' ) ).
    DATA(lv_type) = to_upper( get_arg( 'object_type' ) ).
    DATA(lv_max) = get_arg_int( 'max_results' ).

    IF lv_max <= 0.
      lv_max = 50.
    ENDIF.

    IF lv_pattern IS INITIAL.
      fail( 'Parameter pattern is required' ).
      RETURN.
    ENDIF.

    " Convert wildcard
    DATA(lv_name_cond) = replace( val = lv_pattern sub = '*' with = '%' ).
    DATA(lv_pkg_cond) = COND #( WHEN lv_package IS NOT INITIAL
                                 THEN replace( val = lv_package sub = '*' with = '%' )
                                 ELSE '%' ).

    " Query TADIR for enhancement objects
    IF lv_type IS INITIAL OR lv_type = '*'.
      SELECT object, obj_name, devclass
        FROM tadir
        WHERE pgmid = 'R3TR'
          AND object IN ('ENHO', 'ENHS', 'ENHC', 'SXCI', 'SXSD')
          AND obj_name LIKE @lv_name_cond
          AND devclass LIKE @lv_pkg_cond
        ORDER BY object, obj_name
        INTO TABLE @lt_results
        UP TO @lv_max ROWS.
    ELSE.
      SELECT object, obj_name, devclass
        FROM tadir
        WHERE pgmid = 'R3TR'
          AND object = @lv_type
          AND obj_name LIKE @lv_name_cond
          AND devclass LIKE @lv_pkg_cond
        ORDER BY object, obj_name
        INTO TABLE @lt_results
        UP TO @lv_max ROWS.
    ENDIF.

    IF lt_results IS INITIAL.
      rv_ = |No enhancement objects found for pattern "{ lv_pattern }"|.
      IF lv_package IS NOT INITIAL.
        rv_ = rv_ && | in package "{ lv_package }"|.
      ENDIF.
      RETURN.
    ENDIF.

    " Format output
    rv_ = |Enhancement Objects Found: { lines( lt_results ) }\n\n|.
    rv_ = rv_ && |Type  Object Name                              Package\n|.
    rv_ = rv_ && |----- { repeat( val = '-' occ = 40 ) } { repeat( val = '-' occ = 15 ) }\n|.

    LOOP AT lt_results INTO DATA(ls_enh).
      DATA(lv_type_desc) = SWITCH #( ls_enh-object
        WHEN 'ENHO' THEN 'ENHO'
        WHEN 'ENHS' THEN 'ENHS'
        WHEN 'ENHC' THEN 'ENHC'
        WHEN 'SXCI' THEN 'BADI'
        WHEN 'SXSD' THEN 'BDEF'
        ELSE ls_enh-object ).
      rv_ = rv_ && |{ lv_type_desc WIDTH = 5 } { ls_enh-obj_name WIDTH = 40 } { ls_enh-devclass }\n|.
    ENDLOOP.

    rv_ = rv_ && |\nLegend:\n|.
    rv_ = rv_ && |  ENHO = Enhancement Implementation\n|.
    rv_ = rv_ && |  ENHS = Enhancement Spot\n|.
    rv_ = rv_ && |  BADI = Classic BAdI Implementation\n|.
    rv_ = rv_ && |  BDEF = BAdI Definition\n|.
  ENDMETHOD.

ENDCLASS.
