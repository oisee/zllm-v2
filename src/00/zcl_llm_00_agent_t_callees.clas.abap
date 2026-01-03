CLASS zcl_llm_00_agent_t_callees DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

ENDCLASS.

CLASS zcl_llm_00_agent_t_callees IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_callees'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Find what an object calls (dependency analysis). ' &&
          'Shows which classes, function modules, or methods are called by the specified object. ' &&
          'Useful for understanding code dependencies.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'object'
               iv_desc = 'Object name: class (ZCL_*), function module (Z_FM_*), or program (ZPROG)' ).
    add_param( iv_name = 'max_results'
               iv_type = 'integer'
               iv_desc = 'Maximum callees to return (default 100)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lt_result TYPE string_table.
    DATA lv_object TYPE string.
    DATA lv_max TYPE i.

    lv_object = to_upper( get_arg( 'object' ) ).
    lv_max = get_arg_int( 'max_results' ).
    IF lv_max <= 0. lv_max = 100. ENDIF.

    " Determine include name pattern for this object
    DATA lv_include_pattern TYPE string.

    SELECT SINGLE object FROM tadir
      WHERE pgmid = 'R3TR'
        AND obj_name = @lv_object
      INTO @DATA(lv_type).

    CASE lv_type.
      WHEN 'CLAS'.
        " Class pool includes: ZCL_XXX=================CP, CM001, etc.
        lv_include_pattern = |{ lv_object }%|.
      WHEN 'PROG'.
        lv_include_pattern = lv_object.
      WHEN 'FUNC'.
        " Get function group program
        SELECT SINGLE pname FROM tfdir
          WHERE funcname = @lv_object
          INTO @DATA(lv_fugr_prog).
        IF sy-subrc = 0.
          lv_include_pattern = lv_fugr_prog.
        ENDIF.
      WHEN 'FUGR'.
        lv_include_pattern = |SAPL{ lv_object }|.
      WHEN OTHERS.
        " Try as function module
        SELECT SINGLE funcname FROM tfdir
          WHERE funcname = @lv_object
          INTO @DATA(lv_fm).
        IF sy-subrc = 0.
          SELECT SINGLE pname FROM tfdir
            WHERE funcname = @lv_object
            INTO @lv_fugr_prog.
          lv_include_pattern = lv_fugr_prog.
        ELSE.
          fail( |Object { lv_object } not found| ).
          RETURN.
        ENDIF.
    ENDCASE.

    " Query CROSS table - find what this include calls
    DATA lt_callees TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.

    " Find FM calls
    SELECT DISTINCT name, type FROM cross
      WHERE include LIKE @lv_include_pattern
      INTO TABLE @DATA(lt_cross)
      UP TO @lv_max ROWS.

    LOOP AT lt_cross INTO DATA(ls_cross).
      DATA(lv_callee) = |{ ls_cross-name } (type: { ls_cross-type })|.
      INSERT lv_callee INTO TABLE lt_callees.
    ENDLOOP.

    " Also check WBCROSSGT
    SELECT DISTINCT name, otype FROM wbcrossgt
      WHERE include LIKE @lv_include_pattern
      INTO TABLE @DATA(lt_wbcross)
      UP TO @lv_max ROWS.

    LOOP AT lt_wbcross INTO DATA(ls_wbcross).
      lv_callee = |{ ls_wbcross-name } (otype: { ls_wbcross-otype })|.
      INSERT lv_callee INTO TABLE lt_callees.
    ENDLOOP.

    IF lt_callees IS INITIAL.
      rv_ = |No callees found for { lv_object }|.
      RETURN.
    ENDIF.

    " Convert to string table for output
    DATA lv_count TYPE i.
    LOOP AT lt_callees INTO DATA(lv_line).
      APPEND lv_line TO lt_result.
      lv_count = lv_count + 1.
      IF lv_count >= lv_max.
        EXIT.
      ENDIF.
    ENDLOOP.

    rv_ = |Found { lines( lt_result ) } callees of { lv_object }:\n| &&
          concat_lines_of( table = lt_result sep = |\n| ).
  ENDMETHOD.

ENDCLASS.
