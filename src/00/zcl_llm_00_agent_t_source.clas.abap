CLASS zcl_llm_00_agent_t_source DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    METHODS get_program_source
      IMPORTING iv_name TYPE progname
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_class_source
      IMPORTING iv_name TYPE seoclsname
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_function_source
      IMPORTING iv_name TYPE rs38l_fnam
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_interface_source
      IMPORTING iv_name TYPE seoclsname
      RETURNING VALUE(rv_) TYPE string.

ENDCLASS.

CLASS zcl_llm_00_agent_t_source IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_source'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Read ABAP source code for a program, class, function module, or interface. ' &&
          'Returns the source code as text. For classes, returns main class definition and implementation.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'name'
               iv_desc = 'Object name (e.g., ZTEST_PROG, ZCL_MY_CLASS, Z_MY_FM)' ).
    add_param( iv_name = 'type'
               iv_type = 'string'
               iv_desc = 'Object type: PROG, CLAS, FUNC, INTF. If not specified, auto-detects.'
               iv_required = abap_false ).
    add_param( iv_name = 'max_lines'
               iv_type = 'integer'
               iv_desc = 'Maximum lines to return (default 500, use 0 for unlimited)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_name TYPE string.
    DATA lv_type TYPE string.
    DATA lv_max  TYPE i.
    DATA lv_source TYPE string.

    lv_name = to_upper( get_arg( 'name' ) ).
    lv_type = to_upper( get_arg( 'type' ) ).
    lv_max  = get_arg_int( 'max_lines' ).
    IF lv_max <= 0. lv_max = 500. ENDIF.

    " Auto-detect type if not specified
    IF lv_type IS INITIAL.
      SELECT SINGLE object FROM tadir
        WHERE pgmid = 'R3TR'
          AND obj_name = @lv_name
        INTO @lv_type.
      IF sy-subrc <> 0.
        " Try as function module
        SELECT SINGLE funcname FROM tfdir
          WHERE funcname = @lv_name
          INTO @DATA(lv_fm).
        IF sy-subrc = 0.
          lv_type = 'FUNC'.
        ENDIF.
      ENDIF.
    ENDIF.

    " Get source based on type
    CASE lv_type.
      WHEN 'PROG'.
        lv_source = get_program_source( CONV #( lv_name ) ).
      WHEN 'CLAS'.
        lv_source = get_class_source( CONV #( lv_name ) ).
      WHEN 'FUNC'.
        lv_source = get_function_source( CONV #( lv_name ) ).
      WHEN 'INTF'.
        lv_source = get_interface_source( CONV #( lv_name ) ).
      WHEN OTHERS.
        fail( |Unknown or unsupported object type: { lv_type }| ).
        RETURN.
    ENDCASE.

    IF lv_source IS INITIAL.
      fail( |Could not read source for { lv_type } { lv_name }| ).
      RETURN.
    ENDIF.

    " Truncate if needed
    DATA lt_lines TYPE string_table.
    SPLIT lv_source AT |\n| INTO TABLE lt_lines.

    IF lv_max > 0 AND lines( lt_lines ) > lv_max.
      DATA(lv_total) = lines( lt_lines ).
      DELETE lt_lines FROM lv_max + 1.
      lv_source = concat_lines_of( table = lt_lines sep = |\n| ).
      lv_source = lv_source && |\n\n... (truncated, showing { lv_max } of { lv_total } lines)|.
    ENDIF.

    rv_ = |Source code for { lv_type } { lv_name }:\n\n{ lv_source }|.
  ENDMETHOD.

  METHOD get_program_source.
    DATA lt_source TYPE TABLE OF string.

    READ REPORT iv_name INTO lt_source.
    IF sy-subrc = 0.
      rv_ = concat_lines_of( table = lt_source sep = |\n| ).
    ENDIF.
  ENDMETHOD.

  METHOD get_class_source.
    DATA lt_source TYPE TABLE OF string.
    DATA lv_include TYPE programm.

    " Read class pool main include
    lv_include = cl_oo_classname_service=>get_cs_name( iv_name ).
    READ REPORT lv_include INTO lt_source.
    IF sy-subrc = 0.
      rv_ = concat_lines_of( table = lt_source sep = |\n| ).
    ENDIF.
  ENDMETHOD.

  METHOD get_function_source.
    DATA lt_source TYPE TABLE OF rssource.

    CALL FUNCTION 'RPY_FUNCTIONMODULE_READ'
      EXPORTING
        functionname       = iv_name
      TABLES
        source             = lt_source
      EXCEPTIONS
        error_message      = 1
        function_not_found = 2
        OTHERS             = 3.

    IF sy-subrc = 0.
      rv_ = concat_lines_of( table = lt_source sep = |\n| ).
    ENDIF.
  ENDMETHOD.

  METHOD get_interface_source.
    DATA lt_source TYPE TABLE OF string.
    DATA lv_include TYPE programm.

    " Read interface pool include
    lv_include = cl_oo_classname_service=>get_interfacepool_name( iv_name ).
    READ REPORT lv_include INTO lt_source.
    IF sy-subrc = 0.
      rv_ = concat_lines_of( table = lt_source sep = |\n| ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
