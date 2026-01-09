CLASS zcl_llm_00_agent_t_list_docs DEFINITION PUBLIC FINAL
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

CLASS zcl_llm_00_agent_t_list_docs IMPLEMENTATION.

  METHOD set_session.
    mo_session = io_.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'list_documents'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'List documents in a given scope. ' &&
          'Scope can be SESSION (current investigation), USER (your personal docs), ' &&
          'GLOBAL (shared docs), or ALL (everything accessible). ' &&
          'Returns document metadata without full content.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'scope'
               iv_type = 'string'
               iv_desc = 'Scope: SESSION (default), USER, GLOBAL, or ALL'
               iv_required = abap_false ).
    add_param( iv_name = 'category'
               iv_type = 'string'
               iv_desc = 'Filter by category: summary, analysis, notes, artifact, reference'
               iv_required = abap_false ).
    add_param( iv_name = 'doc_type'
               iv_type = 'string'
               iv_desc = 'Filter by type: markdown, json, abap, csv'
               iv_required = abap_false ).
    add_param( iv_name = 'max'
               iv_type = 'integer'
               iv_desc = 'Maximum number of documents to return (default: 50)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_scope    TYPE string.
    DATA lv_category TYPE string.
    DATA lv_type     TYPE string.
    DATA lv_max      TYPE string.

    lv_scope    = get_arg( 'scope' ).
    lv_category = get_arg( 'category' ).
    lv_type     = get_arg( 'doc_type' ).
    lv_max      = get_arg( 'max' ).

    " Defaults
    IF lv_scope IS INITIAL.
      lv_scope = zif_llm_00_doc_store=>c_scope_session.
    ENDIF.
    TRANSLATE lv_scope TO UPPER CASE.

    DATA lv_max_i TYPE i.
    IF lv_max IS NOT INITIAL.
      lv_max_i = lv_max.
    ELSE.
      lv_max_i = 50.
    ENDIF.

    DATA(lo_store) = zcl_llm_00_doc_store=>get_instance( ).
    DATA lt_all TYPE zif_llm_00_doc_store=>tt_doc_meta.

    TRY.
        IF lv_scope = 'ALL'.
          " Gather from all scopes
          IF mo_session IS BOUND.
            APPEND LINES OF lo_store->list_session_docs( mo_session->get_id( ) ) TO lt_all.
          ENDIF.
          APPEND LINES OF lo_store->list_user_docs( sy-uname ) TO lt_all.
          APPEND LINES OF lo_store->list_global_docs( ) TO lt_all.
        ELSE.
          " Single scope
          DATA ls_filter TYPE zif_llm_00_doc_store=>ts_filter.
          ls_filter-scope    = lv_scope.
          ls_filter-category = lv_category.
          ls_filter-doc_type = lv_type.

          CASE lv_scope.
            WHEN zif_llm_00_doc_store=>c_scope_session.
              IF mo_session IS BOUND.
                ls_filter-scope_id = mo_session->get_id( ).
              ELSE.
                fail( 'SESSION scope requires active session' ).
                RETURN.
              ENDIF.
            WHEN zif_llm_00_doc_store=>c_scope_user.
              ls_filter-scope_id = sy-uname.
            WHEN zif_llm_00_doc_store=>c_scope_global.
              ls_filter-scope_id = 'GLOBAL'.
            WHEN OTHERS.
              fail( 'Invalid scope. Use SESSION, USER, GLOBAL, or ALL' ).
              RETURN.
          ENDCASE.

          lt_all = lo_store->list( is_filter = ls_filter iv_max = lv_max_i ).
        ENDIF.

      CATCH cx_root INTO DATA(lx_err).
        fail( lx_err->get_text( ) ).
        RETURN.
    ENDTRY.

    " Apply filters for ALL scope
    IF lv_scope = 'ALL'.
      IF lv_category IS NOT INITIAL.
        DELETE lt_all WHERE category <> lv_category.
      ENDIF.
      IF lv_type IS NOT INITIAL.
        DELETE lt_all WHERE doc_type <> lv_type.
      ENDIF.
      IF lines( lt_all ) > lv_max_i.
        DELETE lt_all FROM lv_max_i + 1.
      ENDIF.
    ENDIF.

    " Format output
    DATA lv_result TYPE string.
    DATA(lv_count) = lines( lt_all ).

    IF lv_count = 0.
      rv_ = 'No documents found in ' && lv_scope && ' scope'.
      RETURN.
    ENDIF.

    lv_result = 'Found ' && lv_count && ' document(s):\n\n'.

    LOOP AT lt_all INTO DATA(ls_doc).
      DATA(lv_id_short) = ls_doc-doc_id(8).
      lv_result = lv_result && sy-tabix && '. ' && ls_doc-name && '\n'.
      lv_result = lv_result && '   ID: ' && lv_id_short && '..., Type: ' && ls_doc-doc_type.
      lv_result = lv_result && ', Category: ' && ls_doc-category.
      lv_result = lv_result && ', Size: ' && ls_doc-content_size && ' chars\n'.
      lv_result = lv_result && '   Scope: ' && ls_doc-scope && ' (' && ls_doc-scope_id && ')\n\n'.
    ENDLOOP.

    rv_ = lv_result.
  ENDMETHOD.

ENDCLASS.
