CLASS zcl_llm_00_agent_t_callers DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

ENDCLASS.

CLASS zcl_llm_00_agent_t_callers IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_callers'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Find all callers of an object (where-used analysis). ' &&
          'Shows which programs, classes, or function modules call the specified object. ' &&
          'Useful for impact analysis before making changes.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'object'
               iv_desc = 'Object name: class (ZCL_*), function module (Z_FM_*), method (ZCL_CLASS=>METHOD), or program (ZPROG)' ).
    add_param( iv_name = 'max_results'
               iv_type = 'integer'
               iv_desc = 'Maximum callers to return (default 100)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lt_result TYPE string_table.
    DATA lv_object TYPE string.
    DATA lv_max TYPE i.

    lv_object = to_upper( get_arg( 'object' ) ).
    lv_max = get_arg_int( 'max_results' ).
    IF lv_max <= 0. lv_max = 100. ENDIF.

    " Parse object - check if it's CLASS=>METHOD format
    DATA lv_class TYPE string.
    DATA lv_method TYPE string.
    DATA lv_include TYPE programm.

    IF lv_object CS '=>'.
      SPLIT lv_object AT '=>' INTO lv_class lv_method.
      " For class methods, we search for references to the method
      lv_include = |{ lv_class }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }CM{ lv_method WIDTH = 30 }|.
    ELSE.
      " Determine object type and get include name
      SELECT SINGLE object FROM tadir
        WHERE pgmid = 'R3TR'
          AND obj_name = @lv_object
        INTO @DATA(lv_type).

      CASE lv_type.
        WHEN 'CLAS'.
          lv_include = |{ lv_object }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }CP|.
        WHEN 'PROG'.
          lv_include = lv_object.
        WHEN 'FUNC'.
          " Get function group include
          SELECT SINGLE pname FROM tfdir
            WHERE funcname = @lv_object
            INTO @DATA(lv_fugr_prog).
          IF sy-subrc = 0.
            lv_include = lv_fugr_prog.
          ENDIF.
        WHEN 'INTF'.
          lv_include = |{ lv_object }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }{ '=' }IP|.
        WHEN OTHERS.
          " Try as function module
          SELECT SINGLE funcname FROM tfdir
            WHERE funcname = @lv_object
            INTO @DATA(lv_fm).
          IF sy-subrc = 0.
            lv_type = 'FUNC'.
            SELECT SINGLE pname FROM tfdir
              WHERE funcname = @lv_object
              INTO @lv_fugr_prog.
            lv_include = lv_fugr_prog.
          ELSE.
            fail( |Object { lv_object } not found| ).
            RETURN.
          ENDIF.
      ENDCASE.
    ENDIF.

    " Query CROSS table for callers (where-used)
    DATA lt_cross TYPE STANDARD TABLE OF cross WITH EMPTY KEY.

    SELECT * FROM cross
      WHERE name = @lv_object
      INTO TABLE @lt_cross
      UP TO @lv_max ROWS.

    " Also check WBCROSSGT for more complete results
    DATA lt_wbcross TYPE STANDARD TABLE OF wbcrossgt WITH EMPTY KEY.

    SELECT * FROM wbcrossgt
      WHERE name = @lv_object
      INTO TABLE @lt_wbcross
      UP TO @lv_max ROWS.

    " Combine and format results
    DATA lt_callers TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.

    LOOP AT lt_cross INTO DATA(ls_cross).
      DATA(lv_caller) = |{ ls_cross-include } (type: { ls_cross-type })|.
      INSERT lv_caller INTO TABLE lt_callers.
    ENDLOOP.

    LOOP AT lt_wbcross INTO DATA(ls_wbcross).
      lv_caller = |{ ls_wbcross-include } (otype: { ls_wbcross-otype })|.
      INSERT lv_caller INTO TABLE lt_callers.
    ENDLOOP.

    IF lt_callers IS INITIAL.
      rv_ = |No callers found for { lv_object }|.
      RETURN.
    ENDIF.

    " Convert to string table for output
    LOOP AT lt_callers INTO DATA(lv_line).
      APPEND lv_line TO lt_result.
      IF lines( lt_result ) >= lv_max.
        EXIT.
      ENDIF.
    ENDLOOP.

    rv_ = |Found { lines( lt_result ) } callers of { lv_object }:\n| &&
          concat_lines_of( table = lt_result sep = |\n| ).
  ENDMETHOD.

ENDCLASS.
