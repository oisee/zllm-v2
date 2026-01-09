CLASS zcl_llm_00_doc_store DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_doc_store.

    CLASS-METHODS get_instance
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_doc_store.

  PRIVATE SECTION.
    CLASS-DATA go_instance TYPE REF TO zcl_llm_00_doc_store.

    METHODS generate_uuid
      RETURNING VALUE(rv_) TYPE sysuuid_c32.

ENDCLASS.


CLASS zcl_llm_00_doc_store IMPLEMENTATION.

  METHOD get_instance.
    IF go_instance IS NOT BOUND.
      go_instance = NEW #( ).
    ENDIF.
    ro_ = go_instance.
  ENDMETHOD.

  METHOD generate_uuid.
    TRY.
        rv_ = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        " Fallback: timestamp-based ID
        rv_ = |{ sy-datum }{ sy-uzeit }{ sy-uname(8) }|.
    ENDTRY.
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~save.
    DATA ls_db TYPE zllm_00_document.

    " Generate ID if not provided
    IF is_document-doc_id IS INITIAL.
      ls_db-doc_id = generate_uuid( ).
    ELSE.
      ls_db-doc_id = is_document-doc_id.
    ENDIF.

    ls_db-scope          = is_document-scope.
    ls_db-scope_id       = is_document-scope_id.
    ls_db-name           = is_document-name.
    ls_db-doc_type       = is_document-doc_type.
    ls_db-category       = is_document-category.
    ls_db-description    = is_document-description.
    ls_db-content        = is_document-content.
    ls_db-content_size   = strlen( is_document-content ).
    ls_db-source_session = is_document-source_session.
    ls_db-source_doc_id  = is_document-source_doc_id.

    " Set timestamps
    IF is_document-created_at IS INITIAL.
      GET TIME STAMP FIELD ls_db-created_at.
      ls_db-created_by = sy-uname.
    ELSE.
      ls_db-created_at = is_document-created_at.
      ls_db-created_by = is_document-created_by.
    ENDIF.

    GET TIME STAMP FIELD ls_db-updated_at.
    ls_db-updated_by = sy-uname.

    " Truncate name if too long
    IF strlen( ls_db-name ) > 128.
      ls_db-name = ls_db-name(128).
    ENDIF.

    " Truncate description if too long
    IF strlen( ls_db-description ) > 255.
      ls_db-description = ls_db-description(255).
    ENDIF.

    MODIFY zllm_00_document FROM ls_db.
    COMMIT WORK.

    rv_id = ls_db-doc_id.
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~load.
    SELECT SINGLE * FROM zllm_00_document
      WHERE doc_id = @iv_doc_id
      INTO @DATA(ls_db).

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    rs_-doc_id         = ls_db-doc_id.
    rs_-scope          = ls_db-scope.
    rs_-scope_id       = ls_db-scope_id.
    rs_-name           = ls_db-name.
    rs_-doc_type       = ls_db-doc_type.
    rs_-category       = ls_db-category.
    rs_-description    = ls_db-description.
    rs_-content        = ls_db-content.
    rs_-content_size   = ls_db-content_size.
    rs_-created_by     = ls_db-created_by.
    rs_-created_at     = ls_db-created_at.
    rs_-updated_by     = ls_db-updated_by.
    rs_-updated_at     = ls_db-updated_at.
    rs_-source_session = ls_db-source_session.
    rs_-source_doc_id  = ls_db-source_doc_id.
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~delete.
    DELETE FROM zllm_00_document WHERE doc_id = iv_doc_id.
    COMMIT WORK.
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~exists.
    SELECT SINGLE doc_id FROM zllm_00_document
      WHERE doc_id = @iv_doc_id
      INTO @DATA(lv_dummy).
    rv_ = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~list.
    DATA lv_where TYPE string.
    DATA lt_where TYPE string_table.

    " Build dynamic WHERE clause
    IF is_filter-scope IS NOT INITIAL.
      APPEND |scope = '{ is_filter-scope }'| TO lt_where.
    ENDIF.

    IF is_filter-scope_id IS NOT INITIAL.
      APPEND |scope_id = '{ is_filter-scope_id }'| TO lt_where.
    ENDIF.

    IF is_filter-name IS NOT INITIAL.
      APPEND |name LIKE '%{ is_filter-name }%'| TO lt_where.
    ENDIF.

    IF is_filter-doc_type IS NOT INITIAL.
      APPEND |doc_type = '{ is_filter-doc_type }'| TO lt_where.
    ENDIF.

    IF is_filter-category IS NOT INITIAL.
      APPEND |category = '{ is_filter-category }'| TO lt_where.
    ENDIF.

    IF is_filter-created_by IS NOT INITIAL.
      APPEND |created_by = '{ is_filter-created_by }'| TO lt_where.
    ENDIF.

    IF lt_where IS NOT INITIAL.
      lv_where = concat_lines_of( table = lt_where sep = | AND | ).
    ELSE.
      lv_where = '1 = 1'.
    ENDIF.

    SELECT doc_id, scope, scope_id, name, doc_type, category,
           content_size, created_by, created_at
      FROM zllm_00_document
      WHERE (lv_where)
      ORDER BY created_at DESCENDING
      INTO CORRESPONDING FIELDS OF TABLE @rt_
      UP TO @iv_max ROWS.
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~list_session_docs.
    rt_ = zif_llm_00_doc_store~list(
      is_filter = VALUE #(
        scope    = zif_llm_00_doc_store=>c_scope_session
        scope_id = iv_session_id
      )
    ).
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~list_user_docs.
    rt_ = zif_llm_00_doc_store~list(
      is_filter = VALUE #(
        scope    = zif_llm_00_doc_store=>c_scope_user
        scope_id = iv_uname
      )
    ).
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~list_global_docs.
    rt_ = zif_llm_00_doc_store~list(
      is_filter = VALUE #( scope = zif_llm_00_doc_store=>c_scope_global )
    ).
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~elevate.
    " Load original document
    DATA(ls_doc) = zif_llm_00_doc_store~load( iv_doc_id ).
    IF ls_doc-doc_id IS INITIAL.
      RETURN.
    ENDIF.

    " Create elevated copy
    ls_doc-doc_id         = ''.  " Generate new ID
    ls_doc-scope          = iv_new_scope.
    ls_doc-scope_id       = COND #(
      WHEN iv_new_scope_id IS NOT INITIAL THEN iv_new_scope_id
      WHEN iv_new_scope = zif_llm_00_doc_store=>c_scope_user THEN sy-uname
      ELSE ''
    ).
    ls_doc-source_session = COND #(
      WHEN ls_doc-source_session IS NOT INITIAL THEN ls_doc-source_session
      ELSE ls_doc-scope_id  " Original session ID if elevating from SESSION
    ).
    ls_doc-source_doc_id  = iv_doc_id.

    " Clear timestamps for new creation
    CLEAR: ls_doc-created_at, ls_doc-created_by, ls_doc-updated_at, ls_doc-updated_by.

    rv_new_id = zif_llm_00_doc_store~save( ls_doc ).
  ENDMETHOD.

  METHOD zif_llm_00_doc_store~copy_to_scope.
    " Load original document
    DATA(ls_doc) = zif_llm_00_doc_store~load( iv_doc_id ).
    IF ls_doc-doc_id IS INITIAL.
      RETURN.
    ENDIF.

    " Create copy with new scope and optionally new name
    ls_doc-doc_id  = ''.  " Generate new ID
    ls_doc-scope   = iv_new_scope.
    ls_doc-scope_id = COND #(
      WHEN iv_new_scope = zif_llm_00_doc_store=>c_scope_user THEN sy-uname
      WHEN iv_new_scope = zif_llm_00_doc_store=>c_scope_global THEN ''
      ELSE ls_doc-scope_id
    ).

    IF iv_new_name IS NOT INITIAL.
      ls_doc-name = iv_new_name.
    ENDIF.

    " Keep source reference
    ls_doc-source_doc_id = iv_doc_id.

    " Clear timestamps for new creation
    CLEAR: ls_doc-created_at, ls_doc-created_by, ls_doc-updated_at, ls_doc-updated_by.

    rv_new_id = zif_llm_00_doc_store~save( ls_doc ).
  ENDMETHOD.

ENDCLASS.
