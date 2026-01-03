CLASS zcl_llm_00_agent_t_finding DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS set_context
      IMPORTING io_ TYPE REF TO zif_llm_00_agent_ctx.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    DATA mo_context TYPE REF TO zif_llm_00_agent_ctx.

ENDCLASS.

CLASS zcl_llm_00_agent_t_finding IMPLEMENTATION.

  METHOD set_context.
    mo_context = io_.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'add_finding'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Record an important finding during investigation. ' &&
          'Use this to document key discoveries, issues, or insights. ' &&
          'Findings are collected and can be included in the final report.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'title'
               iv_desc = 'Short title for the finding (max 100 chars)' ).
    add_param( iv_name = 'description'
               iv_desc = 'Detailed description of what was found' ).
    add_param( iv_name = 'category'
               iv_type = 'string'
               iv_desc = 'Category: code, data, dependency, issue, or info'
               iv_required = abap_false ).
    add_param( iv_name = 'severity'
               iv_type = 'string'
               iv_desc = 'Severity: info, warning, important, or critical'
               iv_required = abap_false ).
    add_param( iv_name = 'source'
               iv_type = 'string'
               iv_desc = 'Source object or location (e.g., ZCL_MY_CLASS=>METHOD)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_title    TYPE string.
    DATA lv_desc     TYPE string.
    DATA lv_category TYPE string.
    DATA lv_severity TYPE string.
    DATA lv_source   TYPE string.

    lv_title    = get_arg( 'title' ).
    lv_desc     = get_arg( 'description' ).
    lv_category = get_arg( 'category' ).
    lv_severity = get_arg( 'severity' ).
    lv_source   = get_arg( 'source' ).

    " Defaults
    IF lv_category IS INITIAL. lv_category = 'info'. ENDIF.
    IF lv_severity IS INITIAL. lv_severity = 'info'. ENDIF.

    " Validate
    IF lv_title IS INITIAL.
      fail( 'Title is required' ).
      RETURN.
    ENDIF.

    IF lv_desc IS INITIAL.
      fail( 'Description is required' ).
      RETURN.
    ENDIF.

    " Check context
    IF mo_context IS NOT BOUND.
      " No context - just acknowledge
      rv_ = |Finding recorded: { lv_title }|.
      RETURN.
    ENDIF.

    " Generate UUID
    DATA lv_uuid TYPE sysuuid_c32.
    TRY.
        lv_uuid = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        lv_uuid = |{ sy-datum }{ sy-uzeit }{ sy-uname }|.
    ENDTRY.

    " Get timestamp
    DATA lv_ts TYPE timestampl.
    GET TIME STAMP FIELD lv_ts.

    " Add finding to context
    mo_context->add_finding( VALUE #(
      id          = lv_uuid
      timestamp   = lv_ts
      category    = lv_category
      title       = lv_title
      description = lv_desc
      source      = lv_source
      severity    = lv_severity
    ) ).

    rv_ = |Finding recorded: { lv_title } [{ lv_severity }]|.
  ENDMETHOD.

ENDCLASS.
