CLASS zcl_llm_00_agent_t_cite DEFINITION PUBLIC FINAL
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

CLASS zcl_llm_00_agent_t_cite IMPLEMENTATION.

  METHOD set_context.
    mo_context = io_.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'add_source'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Cite an important source/reference consulted during investigation. ' &&
          'Use this to document key objects that informed your analysis. ' &&
          'Sources are included in the final report as references. ' &&
          'Only cite objects that are significant to the findings.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'object_type'
               iv_desc = 'Object type: CLAS, PROG, FUNC, TABL, CDS, INTF, etc.' ).
    add_param( iv_name = 'object_name'
               iv_desc = 'Technical object name (e.g., ZCL_MY_CLASS)' ).
    add_param( iv_name = 'description'
               iv_type = 'string'
               iv_desc = 'Why this source is relevant to the investigation'
               iv_required = abap_false ).
    add_param( iv_name = 'relevance'
               iv_type = 'string'
               iv_desc = 'Relevance: key (central to findings), supporting (provides context), background (general reference)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_obj_type  TYPE string.
    DATA lv_obj_name  TYPE string.
    DATA lv_desc      TYPE string.
    DATA lv_relevance TYPE string.

    lv_obj_type  = get_arg( 'object_type' ).
    lv_obj_name  = get_arg( 'object_name' ).
    lv_desc      = get_arg( 'description' ).
    lv_relevance = get_arg( 'relevance' ).

    " Defaults
    IF lv_relevance IS INITIAL.
      lv_relevance = 'supporting'.
    ENDIF.
    TRANSLATE lv_obj_type TO UPPER CASE.
    TRANSLATE lv_obj_name TO UPPER CASE.

    " Validate
    IF lv_obj_type IS INITIAL.
      fail( 'Object type is required' ).
      RETURN.
    ENDIF.

    IF lv_obj_name IS INITIAL.
      fail( 'Object name is required' ).
      RETURN.
    ENDIF.

    " Check context
    IF mo_context IS NOT BOUND.
      rv_ = 'Source recorded: ' && lv_obj_type && ' ' && lv_obj_name.
      RETURN.
    ENDIF.

    " Build URI based on object type
    DATA lv_uri TYPE string.
    CASE lv_obj_type.
      WHEN 'CLAS'.
        lv_uri = '/sap/bc/adt/oo/classes/' && to_lower( lv_obj_name ).
      WHEN 'INTF'.
        lv_uri = '/sap/bc/adt/oo/interfaces/' && to_lower( lv_obj_name ).
      WHEN 'PROG'.
        lv_uri = '/sap/bc/adt/programs/programs/' && to_lower( lv_obj_name ).
      WHEN 'FUNC'.
        lv_uri = '/sap/bc/adt/functions/groups/' && to_lower( lv_obj_name ).
      WHEN 'TABL' OR 'DTEL' OR 'DOMA'.
        lv_uri = '/sap/bc/adt/ddic/tables/' && to_lower( lv_obj_name ).
      WHEN 'CDS' OR 'DDLS'.
        lv_uri = '/sap/bc/adt/ddic/ddl/sources/' && to_lower( lv_obj_name ).
      WHEN OTHERS.
        lv_uri = ''.
    ENDCASE.

    " Generate UUID
    DATA lv_uuid TYPE sysuuid_c32.
    TRY.
        lv_uuid = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        lv_uuid = sy-datum && sy-uzeit && sy-uname.
    ENDTRY.

    " Get timestamp
    DATA lv_ts TYPE timestampl.
    GET TIME STAMP FIELD lv_ts.

    " Add source to context
    mo_context->add_source( VALUE #(
      id          = lv_uuid
      timestamp   = lv_ts
      object_type = lv_obj_type
      object_name = lv_obj_name
      object_uri  = lv_uri
      description = lv_desc
      relevance   = lv_relevance
    ) ).

    rv_ = 'Source cited: ' && lv_obj_type && ' ' && lv_obj_name && ' [' && lv_relevance && ']'.
  ENDMETHOD.

ENDCLASS.
