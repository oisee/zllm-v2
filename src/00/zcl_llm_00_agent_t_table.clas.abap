CLASS zcl_llm_00_agent_t_table DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    METHODS get_table_structure
      IMPORTING iv_name    TYPE tabname
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_structure_def
      IMPORTING iv_name    TYPE tabname
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_data_element_def
      IMPORTING iv_name    TYPE rollname
      RETURNING VALUE(rv_) TYPE string.

    METHODS format_field
      IMPORTING is_field   TYPE dfies
      RETURNING VALUE(rv_) TYPE string.

ENDCLASS.

CLASS zcl_llm_00_agent_t_table IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_table'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Get ABAP dictionary object definition (table, structure, or data element). ' &&
          'Returns field list with types, lengths, descriptions, and key information.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'name'
               iv_desc = 'Dictionary object name (e.g., MARA, T000, BAPI_ALM_ORDER_HEAD)' ).
    add_param( iv_name = 'type'
               iv_type = 'string'
               iv_desc = 'Object type: TABLE (default), STRUCT, DTEL. Auto-detects if not specified.'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_name TYPE tabname.
    DATA lv_type TYPE string.
    DATA lv_result TYPE string.

    lv_name = to_upper( get_arg( 'name' ) ).
    lv_type = to_upper( get_arg( 'type' ) ).

    IF lv_name IS INITIAL.
      fail( 'Parameter name is required' ).
      RETURN.
    ENDIF.

    " Auto-detect type if not specified
    IF lv_type IS INITIAL.
      " Check if it's a data element
      SELECT SINGLE rollname FROM dd04l
        WHERE rollname = @lv_name
          AND as4local = 'A'
        INTO @DATA(lv_dtel).
      IF sy-subrc = 0.
        lv_type = 'DTEL'.
      ELSE.
        " Check DD02L for table/structure
        SELECT SINGLE tabclass FROM dd02l
          WHERE tabname = @lv_name
            AND as4local = 'A'
          INTO @DATA(lv_tabclass).
        IF sy-subrc = 0.
          lv_type = COND #( WHEN lv_tabclass = 'INTTAB' THEN 'STRUCT' ELSE 'TABLE' ).
        ELSE.
          fail( |Object { lv_name } not found in DDIC| ).
          RETURN.
        ENDIF.
      ENDIF.
    ENDIF.

    " Get definition based on type
    CASE lv_type.
      WHEN 'TABLE'.
        lv_result = get_table_structure( lv_name ).
      WHEN 'STRUCT'.
        lv_result = get_structure_def( lv_name ).
      WHEN 'DTEL'.
        lv_result = get_data_element_def( CONV #( lv_name ) ).
      WHEN OTHERS.
        fail( |Unknown type: { lv_type }. Use TABLE, STRUCT, or DTEL.| ).
        RETURN.
    ENDCASE.

    IF lv_result IS INITIAL.
      fail( |Could not read { lv_type } { lv_name }| ).
      RETURN.
    ENDIF.

    rv_ = lv_result.
  ENDMETHOD.

  METHOD get_table_structure.
    DATA lt_dfies TYPE STANDARD TABLE OF dfies.
    DATA lv_tabclass TYPE dd02l-tabclass.
    DATA lv_ddtext TYPE dd02t-ddtext.

    " Get table class
    SELECT SINGLE tabclass FROM dd02l
      WHERE tabname = @iv_name AND as4local = 'A'
      INTO @lv_tabclass.

    " Get table description
    SELECT SINGLE ddtext FROM dd02t
      WHERE tabname = @iv_name AND ddlanguage = @sy-langu AND as4local = 'A'
      INTO @lv_ddtext.

    " Get field catalog
    CALL FUNCTION 'DDIF_FIELDINFO_GET'
      EXPORTING
        tabname        = iv_name
        langu          = sy-langu
      TABLES
        dfies_tab      = lt_dfies
      EXCEPTIONS
        not_found      = 1
        internal_error = 2
        OTHERS         = 3.

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    " Build output
    DATA lv_type_text TYPE string.
    lv_type_text = SWITCH #( lv_tabclass
      WHEN 'TRANSP' THEN 'Transparent Table'
      WHEN 'INTTAB' THEN 'Structure'
      WHEN 'CLUSTER' THEN 'Cluster Table'
      WHEN 'POOL' THEN 'Pool Table'
      WHEN 'VIEW' THEN 'View'
      WHEN 'APPEND' THEN 'Append Structure'
      ELSE lv_tabclass ).

    rv_ = |{ lv_type_text }: { iv_name }|.
    IF lv_ddtext IS NOT INITIAL.
      rv_ = rv_ && |\nDescription: { lv_ddtext }|.
    ENDIF.
    rv_ = rv_ && |\nFields: { lines( lt_dfies ) }|.
    rv_ = rv_ && |\n\n|.
    rv_ = rv_ && |Field                Type            Len   Key  Description\n|.
    rv_ = rv_ && |-------------------- --------------- ----- ---- --------------------------------------------------\n|.

    LOOP AT lt_dfies INTO DATA(ls_dfies).
      rv_ = rv_ && format_field( ls_dfies ) && |\n|.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_structure_def.
    " Reuse table structure method - works for structures too
    rv_ = get_table_structure( iv_name ).
  ENDMETHOD.

  METHOD get_data_element_def.
    DATA ls_dd04v TYPE dd04v.
    DATA lv_ddtext TYPE dd04t-ddtext.

    " Get data element definition
    CALL FUNCTION 'DDIF_DTEL_GET'
      EXPORTING
        name          = iv_name
        langu         = sy-langu
      IMPORTING
        dd04v_wa      = ls_dd04v
      EXCEPTIONS
        illegal_input = 1
        OTHERS        = 2.

    IF sy-subrc <> 0 OR ls_dd04v IS INITIAL.
      RETURN.
    ENDIF.

    " Get description
    SELECT SINGLE ddtext FROM dd04t
      WHERE rollname = @iv_name AND ddlanguage = @sy-langu AND as4local = 'A'
      INTO @lv_ddtext.

    rv_ = |Data Element: { iv_name }|.
    IF lv_ddtext IS NOT INITIAL.
      rv_ = rv_ && |\nDescription: { lv_ddtext }|.
    ENDIF.
    rv_ = rv_ && |\n\nTechnical:\n|.
    rv_ = rv_ && |  Data Type: { ls_dd04v-datatype }|.
    rv_ = rv_ && |\n  Length: { ls_dd04v-leng }|.
    IF ls_dd04v-decimals > 0.
      rv_ = rv_ && |\n  Decimals: { ls_dd04v-decimals }|.
    ENDIF.
    IF ls_dd04v-domname IS NOT INITIAL.
      rv_ = rv_ && |\n  Domain: { ls_dd04v-domname }|.
    ENDIF.
    IF ls_dd04v-reftype IS NOT INITIAL.
      rv_ = rv_ && |\n  Reference Type: { ls_dd04v-reftype }|.
    ENDIF.

    rv_ = rv_ && |\n\nField Labels:|.
    IF ls_dd04v-scrtext_s IS NOT INITIAL.
      rv_ = rv_ && |\n  Short (10): { ls_dd04v-scrtext_s }|.
    ENDIF.
    IF ls_dd04v-scrtext_m IS NOT INITIAL.
      rv_ = rv_ && |\n  Medium (20): { ls_dd04v-scrtext_m }|.
    ENDIF.
    IF ls_dd04v-scrtext_l IS NOT INITIAL.
      rv_ = rv_ && |\n  Long (40): { ls_dd04v-scrtext_l }|.
    ENDIF.
    IF ls_dd04v-reptext IS NOT INITIAL.
      rv_ = rv_ && |\n  Heading (55): { ls_dd04v-reptext }|.
    ENDIF.
  ENDMETHOD.

  METHOD format_field.
    DATA lv_name TYPE string.
    DATA lv_type TYPE string.
    DATA lv_len  TYPE string.
    DATA lv_key  TYPE string.
    DATA lv_desc TYPE string.

    lv_name = is_field-fieldname.
    lv_type = is_field-datatype.

    " Format length (include decimals if present)
    IF is_field-decimals > 0.
      lv_len = |{ is_field-leng }.{ is_field-decimals }|.
    ELSE.
      lv_len = |{ is_field-leng }|.
    ENDIF.

    lv_key = COND #( WHEN is_field-keyflag = 'X' THEN 'KEY' ELSE '' ).
    lv_desc = is_field-fieldtext.

    " Truncate description if too long
    IF strlen( lv_desc ) > 50.
      lv_desc = lv_desc(47) && '...'.
    ENDIF.

    " Pad fields for alignment
    WHILE strlen( lv_name ) < 20. lv_name = lv_name && ` `. ENDWHILE.
    WHILE strlen( lv_type ) < 15. lv_type = lv_type && ` `. ENDWHILE.
    WHILE strlen( lv_len ) < 5. lv_len = lv_len && ` `. ENDWHILE.
    WHILE strlen( lv_key ) < 4. lv_key = lv_key && ` `. ENDWHILE.

    rv_ = |{ lv_name }{ lv_type }{ lv_len }{ lv_key }{ lv_desc }|.
  ENDMETHOD.

ENDCLASS.
