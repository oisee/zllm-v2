CLASS zcl_llm_00_agent_t_elevate_doc DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS set_session
      IMPORTING io_ TYPE REF TO zif_llm_00_session.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    DATA mo_session TYPE REF TO zif_llm_00_session.

ENDCLASS.

CLASS zcl_llm_00_agent_t_elevate_doc IMPLEMENTATION.

  METHOD set_session.
    mo_session = io_.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'elevate_document'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Promote a document to a higher scope. ' &&
          'SESSION docs can be elevated to USER (personal) or GLOBAL (shared). ' &&
          'USER docs can be elevated to GLOBAL. ' &&
          'Creates a copy in the new scope while preserving the original. ' &&
          'Use this to share valuable session artifacts with yourself or others.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'doc_id'
               iv_desc = 'Document ID to elevate' ).
    add_param( iv_name = 'new_scope'
               iv_desc = 'Target scope: USER or GLOBAL' ).
    add_param( iv_name = 'new_name'
               iv_type = 'string'
               iv_desc = 'Optional new name for the elevated document'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_doc_id    TYPE string.
    DATA lv_new_scope TYPE string.
    DATA lv_new_name  TYPE string.

    lv_doc_id    = get_arg( 'doc_id' ).
    lv_new_scope = get_arg( 'new_scope' ).
    lv_new_name  = get_arg( 'new_name' ).

    " Validate
    IF lv_doc_id IS INITIAL.
      fail( 'Document ID is required' ).
      RETURN.
    ENDIF.

    IF lv_new_scope IS INITIAL.
      fail( 'New scope is required (USER or GLOBAL)' ).
      RETURN.
    ENDIF.
    TRANSLATE lv_new_scope TO UPPER CASE.

    " Validate scope
    IF lv_new_scope <> zif_llm_00_doc_store=>c_scope_user AND
       lv_new_scope <> zif_llm_00_doc_store=>c_scope_global.
      fail( 'New scope must be USER or GLOBAL' ).
      RETURN.
    ENDIF.

    DATA(lo_store) = zcl_llm_00_doc_store=>get_instance( ).

    " Check source document exists
    DATA(ls_doc) = lo_store->load( CONV #( lv_doc_id ) ).
    IF ls_doc-doc_id IS INITIAL.
      fail( 'Document not found: ' && lv_doc_id ).
      RETURN.
    ENDIF.

    " Validate elevation path
    CASE ls_doc-scope.
      WHEN zif_llm_00_doc_store=>c_scope_session.
        " SESSION can go to USER or GLOBAL - OK
      WHEN zif_llm_00_doc_store=>c_scope_user.
        IF lv_new_scope = zif_llm_00_doc_store=>c_scope_user.
          fail( 'Document is already USER-scoped' ).
          RETURN.
        ENDIF.
        " USER to GLOBAL - OK
      WHEN zif_llm_00_doc_store=>c_scope_global.
        fail( 'Document is already GLOBAL-scoped, cannot elevate further' ).
        RETURN.
    ENDCASE.

    " Perform elevation
    TRY.
        DATA lv_new_id TYPE sysuuid_c32.
        IF lv_new_name IS NOT INITIAL.
          lv_new_id = lo_store->copy_to_scope(
            iv_doc_id    = CONV #( lv_doc_id )
            iv_new_scope = lv_new_scope
            iv_new_name  = lv_new_name ).
        ELSE.
          lv_new_id = lo_store->elevate(
            iv_doc_id    = CONV #( lv_doc_id )
            iv_new_scope = lv_new_scope ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_err).
        fail( 'Elevation failed: ' && lx_err->get_text( ) ).
        RETURN.
    ENDTRY.

    DATA(lv_name) = COND string( WHEN lv_new_name IS NOT INITIAL
                                  THEN lv_new_name
                                  ELSE ls_doc-name ).
    rv_ = 'Document "' && lv_name && '" elevated from ' &&
          ls_doc-scope && ' to ' && lv_new_scope &&
          ' (new ID: ' && lv_new_id && ')'.
  ENDMETHOD.

ENDCLASS.
