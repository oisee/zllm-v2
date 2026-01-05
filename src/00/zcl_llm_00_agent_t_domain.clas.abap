CLASS zcl_llm_00_agent_t_domain DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params REDEFINITION.
    METHODS execute REDEFINITION.

  PRIVATE SECTION.
    TYPES: BEGIN OF ts_value,
             domvalue_l TYPE domvalue_l,
             ddtext     TYPE val_text,
           END OF ts_value.
    TYPES tt_values TYPE STANDARD TABLE OF ts_value WITH EMPTY KEY.

ENDCLASS.

CLASS zcl_llm_00_agent_t_domain IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_domain_values'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Get fixed values (value range) from a domain. ' &&
          'Returns allowed values and their descriptions. ' &&
          'Useful for understanding valid values for fields like tax codes, order types, etc.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'domain' iv_desc = 'Domain name (e.g., MWSKZ for tax codes, AUART for order types)' ).
    add_param( iv_name = 'language' iv_desc = 'Language key (default: EN)' iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lt_values TYPE tt_values.

    " Get parameters
    DATA(lv_domain) = to_upper( get_arg( 'domain' ) ).
    DATA(lv_language) = get_arg( 'language' ).

    IF lv_language IS INITIAL.
      lv_language = 'E'.
    ELSE.
      lv_language = to_upper( lv_language ).
    ENDIF.

    IF lv_domain IS INITIAL.
      fail( 'Parameter domain is required' ).
      RETURN.
    ENDIF.

    " Get domain info first
    DATA: ls_dd01v TYPE dd01v.
    CALL FUNCTION 'DDIF_DOMA_GET'
      EXPORTING
        name          = CONV ddobjname( lv_domain )
        langu         = CONV sy-langu( lv_language )
      IMPORTING
        dd01v_wa      = ls_dd01v
      EXCEPTIONS
        illegal_input = 1
        OTHERS        = 2.

    IF sy-subrc <> 0.
      rv_ = |Domain { lv_domain } not found|.
      RETURN.
    ENDIF.

    " Query DD07T for fixed values with texts
    SELECT domvalue_l, ddtext
      FROM dd07t
      WHERE domname = @lv_domain
        AND ddlanguage = @lv_language
      ORDER BY valpos
      INTO TABLE @lt_values.

    " Format output
    rv_ = |Domain: { lv_domain }\n|.
    rv_ = rv_ && |Description: { ls_dd01v-ddtext }\n|.
    rv_ = rv_ && |Data Type: { ls_dd01v-datatype } ({ ls_dd01v-leng })\n|.

    IF lt_values IS INITIAL.
      rv_ = rv_ && |\nNo fixed values defined (open value range)|.
      RETURN.
    ENDIF.

    rv_ = rv_ && |Fixed Values: { lines( lt_values ) }\n\n|.

    " Determine max value length for formatting
    DATA(lv_max_len) = 5.
    LOOP AT lt_values INTO DATA(ls_val).
      DATA(lv_len) = strlen( ls_val-domvalue_l ).
      IF lv_len > lv_max_len.
        lv_max_len = lv_len.
      ENDIF.
    ENDLOOP.

    rv_ = rv_ && |Value{ repeat( val = ` ` occ = lv_max_len - 4 ) } Description\n|.
    rv_ = rv_ && |{ repeat( val = '-' occ = lv_max_len + 1 ) } { repeat( val = '-' occ = 60 ) }\n|.

    LOOP AT lt_values INTO ls_val.
      DATA(lv_padded) = |{ ls_val-domvalue_l WIDTH = lv_max_len }|.
      rv_ = rv_ && |{ lv_padded } { ls_val-ddtext }\n|.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
