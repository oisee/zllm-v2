CLASS zcl_llm_00_agent_t_read_doc DEFINITION PUBLIC FINAL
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

CLASS zcl_llm_00_agent_t_read_doc IMPLEMENTATION.

  METHOD set_session.
    mo_session = io_.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'read_document'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Read a document from storage by ID or by name+scope. ' &&
          'Provide either doc_id OR (name + scope) to find the document. ' &&
          'Returns document content, metadata, and creation info.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'doc_id'
               iv_type = 'string'
               iv_desc = 'Document ID (UUID) - use this if you know the exact ID'
               iv_required = abap_false ).
    add_param( iv_name = 'name'
               iv_type = 'string'
               iv_desc = 'Document name - use with scope to find by name'
               iv_required = abap_false ).
    add_param( iv_name = 'scope'
               iv_type = 'string'
               iv_desc = 'Scope to search: SESSION, USER, or GLOBAL (default: SESSION)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_doc_id TYPE string.
    DATA lv_name   TYPE string.
    DATA lv_scope  TYPE string.

    lv_doc_id = get_arg( 'doc_id' ).
    lv_name   = get_arg( 'name' ).
    lv_scope  = get_arg( 'scope' ).

    " Default scope
    IF lv_scope IS INITIAL.
      lv_scope = zif_llm_00_doc_store=>c_scope_session.
    ENDIF.
    TRANSLATE lv_scope TO UPPER CASE.

    " Validate - need either doc_id or name
    IF lv_doc_id IS INITIAL AND lv_name IS INITIAL.
      fail( 'Provide either doc_id or name to read a document' ).
      RETURN.
    ENDIF.

    DATA(lo_store) = zcl_llm_00_doc_store=>get_instance( ).
    DATA ls_doc TYPE zif_llm_00_doc_store=>ts_document.

    TRY.
        IF lv_doc_id IS NOT INITIAL.
          " Read by ID
          ls_doc = lo_store->load( CONV #( lv_doc_id ) ).
        ELSE.
          " Search by name + scope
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
          ENDCASE.

          " List and find by name
          DATA ls_filter TYPE zif_llm_00_doc_store=>ts_filter.
          ls_filter-scope    = lv_scope.
          ls_filter-scope_id = lv_scope_id.
          ls_filter-name     = lv_name.
          DATA(lt_docs) = lo_store->list( is_filter = ls_filter iv_max = 1 ).

          IF lt_docs IS INITIAL.
            fail( |Document "{ lv_name }" not found in { lv_scope } scope| ).
            RETURN.
          ENDIF.

          " Load full document
          ls_doc = lo_store->load( lt_docs[ 1 ]-doc_id ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_err).
        fail( |Read failed: { lx_err->get_text( ) }| ).
        RETURN.
    ENDTRY.

    " Check if document found
    IF ls_doc-doc_id IS INITIAL.
      IF lv_doc_id IS NOT INITIAL.
        fail( |Document ID { lv_doc_id } not found| ).
      ELSE.
        fail( |Document "{ lv_name }" not found in { lv_scope } scope| ).
      ENDIF.
      RETURN.
    ENDIF.

    " Format output
    DATA lv_result TYPE string.
    lv_result = |## { ls_doc-name }\n\n|.
    lv_result = lv_result && |**ID:** { ls_doc-doc_id }\n|.
    lv_result = lv_result && |**Scope:** { ls_doc-scope } ({ ls_doc-scope_id })\n|.
    lv_result = lv_result && |**Type:** { ls_doc-doc_type }\n|.
    lv_result = lv_result && |**Category:** { ls_doc-category }\n|.
    IF ls_doc-description IS NOT INITIAL.
      lv_result = lv_result && |**Description:** { ls_doc-description }\n|.
    ENDIF.
    lv_result = lv_result && |**Created:** { ls_doc-created_at TIMESTAMP = ISO } by { ls_doc-created_by }\n|.
    lv_result = lv_result && |**Size:** { ls_doc-content_size } chars\n|.
    lv_result = lv_result && |\n---\n\n|.
    lv_result = lv_result && ls_doc-content.

    rv_ = lv_result.
  ENDMETHOD.

ENDCLASS.
