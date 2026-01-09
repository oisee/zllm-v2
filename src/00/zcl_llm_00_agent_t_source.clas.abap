CLASS zcl_llm_00_agent_t_source DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    METHODS read_class_source
      IMPORTING iv_name    TYPE seoclsname
                iv_include TYPE string
      RETURNING VALUE(rv_) TYPE string.

    METHODS read_interface_source
      IMPORTING iv_name    TYPE seoclsname
      RETURNING VALUE(rv_) TYPE string.

ENDCLASS.

CLASS zcl_llm_00_agent_t_source IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_source'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Get source code of an ABAP object. ' &&
          'Supports programs, classes, interfaces, function modules, includes. ' &&
          'For classes, you can specify include type. ' &&
          'Large sources may be truncated.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'name'
               iv_desc = 'Object name (e.g., ZCL_MY_CLASS, ZPROGRAM, Z_MY_FM)' ).
    add_param( iv_name = 'type'
               iv_desc = 'Object type: PROG, CLAS, INTF, FUNC, FUGR, INCL' ).
    add_param( iv_name = 'include'
               iv_type = 'string'
               iv_desc = 'For CLAS: definitions, implementations, macros, testclasses (optional)'
               iv_required = abap_false ).
    add_param( iv_name = 'parent'
               iv_type = 'string'
               iv_desc = 'Function group name (required for FUNC type)'
               iv_required = abap_false ).
    add_param( iv_name = 'max_lines'
               iv_type = 'integer'
               iv_desc = 'Maximum lines to return (default 500)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_name    TYPE string.
    DATA lv_type    TYPE string.
    DATA lv_include TYPE string.
    DATA lv_parent  TYPE string.
    DATA lv_max     TYPE i.
    DATA lv_source  TYPE string.
    DATA lt_source  TYPE string_table.
    DATA lv_repname TYPE program.

    lv_name    = to_upper( get_arg( 'name' ) ).
    lv_type    = to_upper( get_arg( 'type' ) ).
    lv_include = to_lower( get_arg( 'include' ) ).
    lv_parent  = to_upper( get_arg( 'parent' ) ).
    lv_max     = get_arg_int( 'max_lines' ).
    IF lv_max <= 0. lv_max = 500. ENDIF.

    " Validate
    IF lv_name IS INITIAL.
      fail( 'Object name is required' ).
      RETURN.
    ENDIF.

    IF lv_type IS INITIAL.
      fail( 'Object type is required (PROG, CLAS, INTF, FUNC, etc.)' ).
      RETURN.
    ENDIF.

    TRY.
        CASE lv_type.
          WHEN 'PROG' OR 'INCL'.
            lv_repname = lv_name.
            READ REPORT lv_repname INTO lt_source.
            IF sy-subrc <> 0.
              fail( 'Program/Include not found: ' && lv_name ).
              RETURN.
            ENDIF.
            lv_source = concat_lines_of( table = lt_source sep = |\n| ).

          WHEN 'CLAS'.
            lv_source = read_class_source( iv_name = CONV #( lv_name ) iv_include = lv_include ).
            IF lv_source IS INITIAL.
              fail( 'Class not found or not readable: ' && lv_name ).
              RETURN.
            ENDIF.

          WHEN 'INTF'.
            lv_source = read_interface_source( CONV #( lv_name ) ).
            IF lv_source IS INITIAL.
              fail( 'Interface not found or not readable: ' && lv_name ).
              RETURN.
            ENDIF.

          WHEN 'FUNC'.
            IF lv_parent IS INITIAL.
              fail( 'Function group (parent) is required for FUNC type' ).
              RETURN.
            ENDIF.
            " Get function include name
            DATA lv_funcname TYPE rs38l_fnam.
            DATA lv_incl TYPE program.
            lv_funcname = lv_name.
            CALL FUNCTION 'FUNCTION_INCLUDE_INFO'
              EXPORTING
                funcname = lv_funcname
              IMPORTING
                include  = lv_incl
              EXCEPTIONS
                OTHERS   = 1.
            IF sy-subrc <> 0.
              fail( 'Function module not found: ' && lv_name ).
              RETURN.
            ENDIF.
            READ REPORT lv_incl INTO lt_source.
            IF sy-subrc <> 0.
              fail( 'Function include not readable: ' && lv_incl ).
              RETURN.
            ENDIF.
            lv_source = concat_lines_of( table = lt_source sep = |\n| ).

          WHEN 'FUGR'.
            lv_repname = 'SAPL' && lv_name.
            READ REPORT lv_repname INTO lt_source.
            IF sy-subrc <> 0.
              fail( 'Function group not found: ' && lv_name ).
              RETURN.
            ENDIF.
            lv_source = concat_lines_of( table = lt_source sep = |\n| ).

          WHEN OTHERS.
            fail( 'Unsupported type: ' && lv_type && '. Use PROG, CLAS, INTF, FUNC, FUGR, or INCL' ).
            RETURN.
        ENDCASE.

      CATCH cx_root INTO DATA(lx_err).
        fail( 'Error reading source: ' && lx_err->get_text( ) ).
        RETURN.
    ENDTRY.

    " Check if source was found
    IF lv_source IS INITIAL.
      fail( 'No source code found for ' && lv_type && ' ' && lv_name ).
      RETURN.
    ENDIF.

    " Count lines and truncate if needed
    SPLIT lv_source AT |\n| INTO TABLE lt_source.
    DATA(lv_lines) = lines( lt_source ).
    IF lv_lines > lv_max.
      " Truncate: keep only first lv_max lines
      DELETE lt_source FROM lv_max + 1.
      DATA(lv_truncated) = concat_lines_of( table = lt_source sep = |\n| ).
      rv_ = lv_truncated && |\n\n... (truncated, { lv_lines - lv_max } more lines)|.
    ELSE.
      rv_ = lv_source.
    ENDIF.
  ENDMETHOD.

  METHOD read_class_source.
    DATA lt_source TYPE string_table.
    DATA lv_incl TYPE program.

    " Determine include program name based on include type
    CASE iv_include.
      WHEN 'definitions'.
        lv_incl = cl_oo_classname_service=>get_ccdef_name( iv_name ).
      WHEN 'implementations'.
        lv_incl = cl_oo_classname_service=>get_ccimp_name( iv_name ).
      WHEN 'macros'.
        lv_incl = cl_oo_classname_service=>get_ccmac_name( iv_name ).
      WHEN 'testclasses'.
        lv_incl = cl_oo_classname_service=>get_ccau_name( iv_name ).
      WHEN OTHERS.
        " Main class source - public section
        lv_incl = cl_oo_classname_service=>get_pubsec_name( iv_name ).
    ENDCASE.

    READ REPORT lv_incl INTO lt_source.
    IF sy-subrc = 0.
      rv_ = concat_lines_of( table = lt_source sep = |\n| ).
    ENDIF.
  ENDMETHOD.

  METHOD read_interface_source.
    DATA lt_source TYPE string_table.
    DATA lv_incl TYPE program.

    lv_incl = cl_oo_classname_service=>get_intfsec_name( iv_name ).

    READ REPORT lv_incl INTO lt_source.
    IF sy-subrc = 0.
      rv_ = concat_lines_of( table = lt_source sep = |\n| ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
