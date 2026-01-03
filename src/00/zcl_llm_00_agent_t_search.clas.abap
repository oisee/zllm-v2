CLASS zcl_llm_00_agent_t_search DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

ENDCLASS.

CLASS zcl_llm_00_agent_t_search IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'search_object'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Search for ABAP objects by name pattern. ' &&
          'Returns list of matching objects with type and package. ' &&
          'Use * as wildcard. Example: ZCL_MY* finds all classes starting with ZCL_MY.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'pattern'
               iv_desc = 'Search pattern with optional * wildcard (e.g., ZCL_TEST*, *BAPI*, Z_FM_*)' ).
    add_param( iv_name = 'type'
               iv_type = 'string'
               iv_desc = 'Object type filter: CLAS, PROG, FUNC, INTF, TABL, VIEW, DDLS, or * for all'
               iv_required = abap_false ).
    add_param( iv_name = 'package'
               iv_type = 'string'
               iv_desc = 'Package filter pattern (e.g., $ZLLM*, $TMP)'
               iv_required = abap_false ).
    add_param( iv_name = 'max_results'
               iv_type = 'integer'
               iv_desc = 'Maximum results to return (default 50)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lt_result TYPE string_table.
    DATA lv_pattern TYPE string.
    DATA lv_type TYPE string.
    DATA lv_package TYPE string.
    DATA lv_max TYPE i.

    lv_pattern = to_upper( get_arg( 'pattern' ) ).
    lv_type    = to_upper( get_arg( 'type' ) ).
    lv_package = to_upper( get_arg( 'package' ) ).
    lv_max     = get_arg_int( 'max_results' ).
    IF lv_max <= 0. lv_max = 50. ENDIF.

    " Convert * to % for SQL LIKE
    REPLACE ALL OCCURRENCES OF '*' IN lv_pattern WITH '%'.
    REPLACE ALL OCCURRENCES OF '*' IN lv_package WITH '%'.

    " Map type to TADIR pgmid/object
    DATA lv_obj_type TYPE trobjtype.
    CASE lv_type.
      WHEN 'CLAS'. lv_obj_type = 'CLAS'.
      WHEN 'PROG'. lv_obj_type = 'PROG'.
      WHEN 'FUNC'. lv_obj_type = 'FUNC'.
      WHEN 'INTF'. lv_obj_type = 'INTF'.
      WHEN 'TABL'. lv_obj_type = 'TABL'.
      WHEN 'VIEW'. lv_obj_type = 'VIEW'.
      WHEN 'DDLS'. lv_obj_type = 'DDLS'.
      WHEN 'FUGR'. lv_obj_type = 'FUGR'.
      WHEN OTHERS. CLEAR lv_obj_type.  " All types
    ENDCASE.

    " Query TADIR
    DATA lt_tadir TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.

    IF lv_obj_type IS NOT INITIAL AND lv_package IS NOT INITIAL.
      SELECT * FROM tadir
        WHERE pgmid = 'R3TR'
          AND object = @lv_obj_type
          AND obj_name LIKE @lv_pattern
          AND devclass LIKE @lv_package
        INTO TABLE @lt_tadir
        UP TO @lv_max ROWS.
    ELSEIF lv_obj_type IS NOT INITIAL.
      SELECT * FROM tadir
        WHERE pgmid = 'R3TR'
          AND object = @lv_obj_type
          AND obj_name LIKE @lv_pattern
        INTO TABLE @lt_tadir
        UP TO @lv_max ROWS.
    ELSEIF lv_package IS NOT INITIAL.
      SELECT * FROM tadir
        WHERE pgmid = 'R3TR'
          AND obj_name LIKE @lv_pattern
          AND devclass LIKE @lv_package
        INTO TABLE @lt_tadir
        UP TO @lv_max ROWS.
    ELSE.
      SELECT * FROM tadir
        WHERE pgmid = 'R3TR'
          AND obj_name LIKE @lv_pattern
        INTO TABLE @lt_tadir
        UP TO @lv_max ROWS.
    ENDIF.

    " Format results
    IF lt_tadir IS INITIAL.
      rv_ = |No objects found matching "{ lv_pattern }"|.
      RETURN.
    ENDIF.

    LOOP AT lt_tadir INTO DATA(ls_tadir).
      APPEND |{ ls_tadir-object } { ls_tadir-obj_name } ({ ls_tadir-devclass })| TO lt_result.
    ENDLOOP.

    rv_ = |Found { lines( lt_tadir ) } objects:\n| &&
          concat_lines_of( table = lt_result sep = |\n| ).
  ENDMETHOD.

ENDCLASS.
