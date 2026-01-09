CLASS zcl_llm_00_agent_t_save_doc DEFINITION PUBLIC FINAL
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

CLASS zcl_llm_00_agent_t_save_doc IMPLEMENTATION.

  METHOD set_session.
    mo_session = io_.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'save_document'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Save a document to persistent storage. ' &&
          'Documents can be scoped to SESSION (default), USER, or GLOBAL. ' &&
          'SESSION docs are linked to current investigation. ' &&
          'USER docs are personal and persist across sessions. ' &&
          'GLOBAL docs are shared with all users. ' &&
          'Use for summaries, notes, analysis results, or artifacts.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'name'
               iv_desc = 'Document name (unique within scope)' ).
    add_param( iv_name = 'content'
               iv_desc = 'Document content (markdown, JSON, etc.)' ).
    add_param( iv_name = 'scope'
               iv_type = 'string'
               iv_desc = 'Storage scope: SESSION (default), USER, or GLOBAL'
               iv_required = abap_false ).
    add_param( iv_name = 'doc_type'
               iv_type = 'string'
               iv_desc = 'Document type: markdown (default), json, abap, csv'
               iv_required = abap_false ).
    add_param( iv_name = 'category'
               iv_type = 'string'
               iv_desc = 'Category: summary, analysis, notes, artifact, reference'
               iv_required = abap_false ).
    add_param( iv_name = 'description'
               iv_type = 'string'
               iv_desc = 'Brief description of the document'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_name    TYPE string.
    DATA lv_content TYPE string.
    DATA lv_scope   TYPE string.
    DATA lv_type    TYPE string.
    DATA lv_cat     TYPE string.
    DATA lv_desc    TYPE string.

    lv_name    = get_arg( 'name' ).
    lv_content = get_arg( 'content' ).
    lv_scope   = get_arg( 'scope' ).
    lv_type    = get_arg( 'doc_type' ).
    lv_cat     = get_arg( 'category' ).
    lv_desc    = get_arg( 'description' ).

    " Defaults
    IF lv_scope IS INITIAL.
      lv_scope = zif_llm_00_doc_store=>c_scope_session.
    ENDIF.
    TRANSLATE lv_scope TO UPPER CASE.

    IF lv_type IS INITIAL.
      lv_type = zif_llm_00_doc_store=>c_type_markdown.
    ENDIF.

    IF lv_cat IS INITIAL.
      lv_cat = 'notes'.
    ENDIF.

    " Validate
    IF lv_name IS INITIAL.
      fail( 'Document name is required' ).
      RETURN.
    ENDIF.

    IF lv_content IS INITIAL.
      fail( 'Document content is required' ).
      RETURN.
    ENDIF.

    " For SESSION scope, need session ID
    DATA lv_scope_id TYPE string.
    CASE lv_scope.
      WHEN zif_llm_00_doc_store=>c_scope_session.
        IF mo_session IS BOUND.
          lv_scope_id = mo_session->get_id( ).
        ELSE.
          fail( 'SESSION scope requires active session' ).
          RETURN.
        ENDIF.
      WHEN zif_llm_00_doc_store=>c_scope_user.
        lv_scope_id = sy-uname.
      WHEN zif_llm_00_doc_store=>c_scope_global.
        lv_scope_id = 'GLOBAL'.
      WHEN OTHERS.
        fail( |Invalid scope: { lv_scope }. Use SESSION, USER, or GLOBAL| ).
        RETURN.
    ENDCASE.

    " Build document structure
    DATA ls_doc TYPE zif_llm_00_doc_store=>ts_document.
    ls_doc-scope       = lv_scope.
    ls_doc-scope_id    = lv_scope_id.
    ls_doc-name        = lv_name.
    ls_doc-doc_type    = lv_type.
    ls_doc-category    = lv_cat.
    ls_doc-description = lv_desc.
    ls_doc-content     = lv_content.

    " If SESSION scope, record source session
    IF lv_scope = zif_llm_00_doc_store=>c_scope_session AND mo_session IS BOUND.
      ls_doc-source_session = mo_session->get_id( ).
    ENDIF.

    " Save to store
    TRY.
        DATA(lo_store) = zcl_llm_00_doc_store=>get_instance( ).
        DATA(lv_doc_id) = lo_store->save( ls_doc ).
      CATCH cx_root INTO DATA(lx_err).
        fail( |Save failed: { lx_err->get_text( ) }| ).
        RETURN.
    ENDTRY.

    rv_ = |Document "{ lv_name }" saved to { lv_scope } scope | &&
          |(ID: { lv_doc_id }, { strlen( lv_content ) } chars)|.
  ENDMETHOD.

ENDCLASS.
