CLASS zcl_llm_00_agent_t_query DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    CONSTANTS c_max_rows TYPE i VALUE 100.
    CONSTANTS c_max_width TYPE i VALUE 200.

    METHODS execute_select
      IMPORTING iv_table   TYPE tabname
                iv_fields  TYPE string
                iv_where   TYPE string
                iv_max     TYPE i
      RETURNING VALUE(rv_) TYPE string.

    METHODS format_table_result
      IMPORTING ir_data    TYPE REF TO data
                iv_max     TYPE i
      RETURNING VALUE(rv_) TYPE string.

    METHODS escape_value
      IMPORTING iv_        TYPE any
      RETURNING VALUE(rv_) TYPE string.

ENDCLASS.

CLASS zcl_llm_00_agent_t_query IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'query_table'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Query data from an ABAP table. Returns rows in text format. ' &&
          'Only SELECT is allowed. Use for investigating master data, configuration, etc. ' &&
          'Maximum 100 rows returned by default.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'table'
               iv_desc = 'Table name (e.g., T000, MARA, USR02)' ).
    add_param( iv_name = 'fields'
               iv_type = 'string'
               iv_desc = 'Fields to select, comma-separated. Use * for all fields (default).'
               iv_required = abap_false ).
    add_param( iv_name = 'where'
               iv_type = 'string'
               iv_desc = 'WHERE condition (e.g., MATNR = ''12345'' AND WERKS = ''1000''). Optional.'
               iv_required = abap_false ).
    add_param( iv_name = 'max_rows'
               iv_type = 'integer'
               iv_desc = 'Maximum rows to return (default 100, max 100)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_table TYPE tabname.
    DATA lv_fields TYPE string.
    DATA lv_where TYPE string.
    DATA lv_max TYPE i.

    lv_table = to_upper( get_arg( 'table' ) ).
    lv_fields = get_arg( 'fields' ).
    lv_where = get_arg( 'where' ).
    lv_max = get_arg_int( 'max_rows' ).

    IF lv_table IS INITIAL.
      fail( 'Parameter table is required' ).
      RETURN.
    ENDIF.

    " Validate table exists
    SELECT SINGLE tabname FROM dd02l
      WHERE tabname = @lv_table AND as4local = 'A'
      INTO @DATA(lv_exists).
    IF sy-subrc <> 0.
      fail( |Table { lv_table } not found| ).
      RETURN.
    ENDIF.

    " Default/limit max rows
    IF lv_max <= 0 OR lv_max > c_max_rows.
      lv_max = c_max_rows.
    ENDIF.

    " Default fields
    IF lv_fields IS INITIAL OR lv_fields = '*'.
      lv_fields = '*'.
    ELSE.
      lv_fields = to_upper( lv_fields ).
    ENDIF.

    " Security: block dangerous patterns in WHERE clause
    IF lv_where IS NOT INITIAL.
      DATA(lv_where_upper) = to_upper( lv_where ).
      IF lv_where_upper CS 'DELETE' OR lv_where_upper CS 'UPDATE' OR
         lv_where_upper CS 'INSERT' OR lv_where_upper CS 'MODIFY' OR
         lv_where_upper CS ';'.
        fail( 'Invalid WHERE clause - only SELECT conditions allowed' ).
        RETURN.
      ENDIF.
    ENDIF.

    rv_ = execute_select( iv_table = lv_table
                          iv_fields = lv_fields
                          iv_where = lv_where
                          iv_max = lv_max ).
  ENDMETHOD.

  METHOD execute_select.
    DATA lo_struct TYPE REF TO cl_abap_structdescr.
    DATA lo_table TYPE REF TO cl_abap_tabledescr.
    DATA lr_data TYPE REF TO data.
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.

    TRY.
        " Get table type
        lo_struct ?= cl_abap_typedescr=>describe_by_name( iv_table ).
        lo_table = cl_abap_tabledescr=>create( p_line_type = lo_struct ).
        CREATE DATA lr_data TYPE HANDLE lo_table.
        ASSIGN lr_data->* TO <lt_data>.

        " Build and execute SELECT
        IF iv_where IS NOT INITIAL.
          SELECT * FROM (iv_table)
            WHERE (iv_where)
            INTO TABLE @<lt_data>
            UP TO @iv_max ROWS.
        ELSE.
          SELECT * FROM (iv_table)
            INTO TABLE @<lt_data>
            UP TO @iv_max ROWS.
        ENDIF.

        IF sy-subrc <> 0 OR lines( <lt_data> ) = 0.
          rv_ = |No data found in { iv_table }|.
          IF iv_where IS NOT INITIAL.
            rv_ = rv_ && | with condition: { iv_where }|.
          ENDIF.
          RETURN.
        ENDIF.

        rv_ = format_table_result( ir_data = lr_data iv_max = iv_max ).

      CATCH cx_sy_sql_error INTO DATA(lx_sql).
        fail( |SQL Error: { lx_sql->get_text( ) }| ).
      CATCH cx_root INTO DATA(lx_other).
        fail( |Error: { lx_other->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD format_table_result.
    DATA lo_struct TYPE REF TO cl_abap_structdescr.
    DATA lv_width TYPE i.
    DATA lv_val TYPE string.
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_row> TYPE any.

    ASSIGN ir_data->* TO <lt_data>.
    CHECK sy-subrc = 0.

    DATA(lv_count) = lines( <lt_data> ).
    rv_ = |Found { lv_count } row(s)|.
    IF lv_count >= iv_max.
      rv_ = rv_ && | (limited to { iv_max })|.
    ENDIF.
    rv_ = rv_ && |:\n\n|.

    " Get structure components
    READ TABLE <lt_data> INDEX 1 ASSIGNING <ls_row>.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    lo_struct ?= cl_abap_typedescr=>describe_by_data( <ls_row> ).

    " Build header
    DATA lv_header TYPE string.
    DATA lv_sep TYPE string.
    LOOP AT lo_struct->components INTO DATA(ls_comp).
      lv_width = COND i( WHEN ls_comp-length > strlen( ls_comp-name )
                         THEN ls_comp-length ELSE strlen( ls_comp-name ) ).
      IF lv_width > 40. lv_width = 40. ENDIF.
      IF lv_width < 5. lv_width = 5. ENDIF.

      DATA lv_name TYPE string.
      lv_name = ls_comp-name.
      WHILE strlen( lv_name ) < lv_width. lv_name = lv_name && ` `. ENDWHILE.
      lv_header = lv_header && lv_name && ` `.

      DATA lv_dash TYPE string.
      CLEAR lv_dash.
      DO lv_width TIMES. lv_dash = lv_dash && '-'. ENDDO.
      lv_sep = lv_sep && lv_dash && ` `.
    ENDLOOP.

    rv_ = rv_ && lv_header && |\n| && lv_sep && |\n|.

    " Build rows
    LOOP AT <lt_data> ASSIGNING <ls_row>.
      DATA lv_row TYPE string.
      CLEAR lv_row.

      LOOP AT lo_struct->components INTO ls_comp.
        ASSIGN COMPONENT ls_comp-name OF STRUCTURE <ls_row> TO FIELD-SYMBOL(<fs_val>).
        IF sy-subrc = 0.
          lv_val = escape_value( <fs_val> ).

          lv_width = COND i( WHEN ls_comp-length > strlen( ls_comp-name )
                             THEN ls_comp-length ELSE strlen( ls_comp-name ) ).
          IF lv_width > 40. lv_width = 40. ENDIF.
          IF lv_width < 5. lv_width = 5. ENDIF.

          " Truncate if needed
          IF strlen( lv_val ) > lv_width.
            DATA(lv_trunc) = lv_width - 2.
            lv_val = lv_val+0(lv_trunc) && '..'.
          ENDIF.
          WHILE strlen( lv_val ) < lv_width. lv_val = lv_val && ` `. ENDWHILE.
          lv_row = lv_row && lv_val && ` `.
        ENDIF.
      ENDLOOP.

      rv_ = rv_ && lv_row && |\n|.

      " Limit output size
      IF strlen( rv_ ) > 50000.
        rv_ = rv_ && |\n... (output truncated)|.
        EXIT.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD escape_value.
    TRY.
        rv_ = iv_.
        " Remove control characters
        REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN rv_ WITH ' '.
        REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN rv_ WITH ' '.
        REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN rv_ WITH ' '.
        CONDENSE rv_.
      CATCH cx_root.
        rv_ = '[complex]'.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
