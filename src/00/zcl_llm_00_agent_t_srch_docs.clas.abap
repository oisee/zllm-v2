CLASS zcl_llm_00_agent_t_srch_docs DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PUBLIC SECTION.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    " Unified result structure for aggregation
    TYPES: BEGIN OF ts_doc_result,
             source       TYPE string,     " AGENT|XRAY
             doc_id       TYPE string,
             name         TYPE string,
             doc_type     TYPE string,
             scope        TYPE string,
             node         TYPE string,     " For XRAY docs
             content_size TYPE i,
             created_by   TYPE syuname,
             created_at   TYPE timestampl,
           END OF ts_doc_result.
    TYPES tt_doc_results TYPE STANDARD TABLE OF ts_doc_result WITH EMPTY KEY.

    METHODS search_agent_docs
      IMPORTING iv_pattern  TYPE string
                iv_scope    TYPE string
                iv_type     TYPE string
                iv_category TYPE string
                iv_max      TYPE i
      RETURNING VALUE(rt_)  TYPE tt_doc_results.

    METHODS search_xray_docs
      IMPORTING iv_pattern  TYPE string
                iv_type     TYPE string
                iv_max      TYPE i
      RETURNING VALUE(rt_)  TYPE tt_doc_results.

ENDCLASS.

CLASS zcl_llm_00_agent_t_srch_docs IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'search_documents'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Search through saved documents from multiple sources: ' &&
          'AGENT (investigation docs), XRAY (code docs, data models). ' &&
          'Filter by source, type, or content pattern.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'pattern'
               iv_type = 'string'
               iv_desc = 'Search pattern in document content or name (case-insensitive)'
               iv_required = abap_false ).
    add_param( iv_name = 'source'
               iv_type = 'string'
               iv_desc = 'Document source: ALL (default), AGENT (investigation docs), XRAY (code docs)'
               iv_required = abap_false ).
    add_param( iv_name = 'scope'
               iv_type = 'string'
               iv_desc = 'For AGENT docs: USER, GLOBAL, SESSION, or ALL'
               iv_required = abap_false ).
    add_param( iv_name = 'doc_type'
               iv_type = 'string'
               iv_desc = 'Document type filter (AGENT: markdown/json; XRAY: DOCUMENT/DM/MERMAID/SUM-PACKAGE)'
               iv_required = abap_false ).
    add_param( iv_name = 'max_results'
               iv_type = 'integer'
               iv_desc = 'Maximum number of documents (default: 20)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_pattern  TYPE string.
    DATA lv_source   TYPE string.
    DATA lv_scope    TYPE string.
    DATA lv_type     TYPE string.
    DATA lv_max      TYPE i.

    lv_pattern = get_arg( 'pattern' ).
    lv_source  = get_arg( 'source' ).
    lv_scope   = get_arg( 'scope' ).
    lv_type    = get_arg( 'doc_type' ).
    lv_max     = get_arg_int( 'max_results' ).

    IF lv_max <= 0.
      lv_max = 20.
    ENDIF.

    IF lv_source IS INITIAL.
      lv_source = 'ALL'.
    ENDIF.
    TRANSLATE lv_source TO UPPER CASE.

    " Aggregate results from sources
    DATA lt_results TYPE tt_doc_results.

    IF lv_source = 'ALL' OR lv_source = 'AGENT'.
      APPEND LINES OF search_agent_docs(
        iv_pattern  = lv_pattern
        iv_scope    = lv_scope
        iv_type     = lv_type
        iv_category = ''
        iv_max      = lv_max
      ) TO lt_results.
    ENDIF.

    IF lv_source = 'ALL' OR lv_source = 'XRAY'.
      APPEND LINES OF search_xray_docs(
        iv_pattern = lv_pattern
        iv_type    = lv_type
        iv_max     = lv_max
      ) TO lt_results.
    ENDIF.

    " Limit total results
    IF lines( lt_results ) > lv_max.
      DELETE lt_results FROM lv_max + 1.
    ENDIF.

    IF lt_results IS INITIAL.
      rv_ = 'No documents found matching the criteria.'.
      RETURN.
    ENDIF.

    " Build result table
    DATA lv_result TYPE string.
    lv_result = |Found { lines( lt_results ) } document(s):\n\n|.
    lv_result = lv_result && '| Source | Doc ID | Name/Node | Type | Scope | Size |' &&
                cl_abap_char_utilities=>newline.
    lv_result = lv_result && '|--------|--------|-----------|------|-------|------|' &&
                cl_abap_char_utilities=>newline.

    LOOP AT lt_results INTO DATA(ls_r).
      DATA(lv_doc_id) = ls_r-doc_id.
      IF strlen( lv_doc_id ) > 10.
        lv_doc_id = lv_doc_id(10) && '..'.
      ENDIF.

      DATA(lv_name) = COND string( WHEN ls_r-name IS NOT INITIAL THEN ls_r-name ELSE ls_r-node ).
      IF strlen( lv_name ) > 25.
        lv_name = lv_name(25) && '...'.
      ENDIF.

      lv_result = lv_result && '| ' && ls_r-source && ' | ' && lv_doc_id &&
                  ' | ' && lv_name && ' | ' && ls_r-doc_type &&
                  ' | ' && ls_r-scope && ' | ' && ls_r-content_size &&
                  ' |' && cl_abap_char_utilities=>newline.
    ENDLOOP.

    lv_result = lv_result && cl_abap_char_utilities=>newline &&
                |For AGENT docs: read_document(doc_id)\n| &&
                |For XRAY docs: Use ZXRAY_DOC transaction or get_source tool.|.

    rv_ = lv_result.
  ENDMETHOD.

  METHOD search_agent_docs.
    " Search ZLLM_00_DOCUMENT
    DATA ls_filter TYPE zif_llm_00_doc_store=>ts_filter.

    IF iv_scope IS NOT INITIAL AND iv_scope <> 'ALL'.
      ls_filter-scope = to_upper( iv_scope ).
    ENDIF.
    IF iv_type IS NOT INITIAL.
      ls_filter-doc_type = to_lower( iv_type ).
    ENDIF.

    TRY.
        DATA(lo_store) = zcl_llm_00_doc_store=>get_instance( ).
        DATA(lt_docs) = lo_store->list( is_filter = ls_filter iv_max = iv_max * 3 ).

        DATA lv_pattern_upper TYPE string.
        IF iv_pattern IS NOT INITIAL.
          lv_pattern_upper = to_upper( iv_pattern ).
        ENDIF.

        LOOP AT lt_docs INTO DATA(ls_meta).
          IF lines( rt_ ) >= iv_max.
            EXIT.
          ENDIF.

          " Filter by pattern in name or content
          DATA lv_match TYPE abap_bool VALUE abap_true.
          IF iv_pattern IS NOT INITIAL.
            lv_match = abap_false.
            IF to_upper( ls_meta-name ) CS lv_pattern_upper.
              lv_match = abap_true.
            ELSE.
              " Check content
              DATA(ls_doc) = lo_store->load( ls_meta-doc_id ).
              IF to_upper( ls_doc-content ) CS lv_pattern_upper.
                lv_match = abap_true.
              ENDIF.
            ENDIF.
          ENDIF.

          IF lv_match = abap_true.
            APPEND VALUE #(
              source       = 'AGENT'
              doc_id       = ls_meta-doc_id
              name         = ls_meta-name
              doc_type     = ls_meta-doc_type
              scope        = ls_meta-scope
              content_size = ls_meta-content_size
              created_by   = ls_meta-created_by
              created_at   = ls_meta-created_at
            ) TO rt_.
          ENDIF.
        ENDLOOP.
      CATCH cx_root.
        " Silently handle errors - table might not exist
    ENDTRY.
  ENDMETHOD.

  METHOD search_xray_docs.
    " Search ZRAY_00_DOC
    DATA lv_pattern_upper TYPE string.
    IF iv_pattern IS NOT INITIAL.
      lv_pattern_upper = to_upper( iv_pattern ).
    ENDIF.

    TRY.
        SELECT id, doc_type, node, doc, summary, ts, created_by
          FROM zray_00_doc
          INTO TABLE @DATA(lt_xray)
          UP TO @iv_max ROWS.

        LOOP AT lt_xray INTO DATA(ls_x).
          IF lines( rt_ ) >= iv_max.
            EXIT.
          ENDIF.

          " Filter by type if specified
          IF iv_type IS NOT INITIAL AND ls_x-doc_type <> to_upper( iv_type ).
            CONTINUE.
          ENDIF.

          " Filter by pattern
          DATA lv_match TYPE abap_bool VALUE abap_true.
          IF iv_pattern IS NOT INITIAL.
            lv_match = abap_false.
            IF to_upper( ls_x-node ) CS lv_pattern_upper.
              lv_match = abap_true.
            ELSEIF to_upper( ls_x-doc ) CS lv_pattern_upper.
              lv_match = abap_true.
            ELSEIF to_upper( ls_x-summary ) CS lv_pattern_upper.
              lv_match = abap_true.
            ENDIF.
          ENDIF.

          IF lv_match = abap_true.
            DATA lv_size TYPE i.
            lv_size = strlen( ls_x-doc ) + strlen( ls_x-summary ).

            APPEND VALUE #(
              source       = 'XRAY'
              doc_id       = ls_x-id
              node         = ls_x-node
              doc_type     = ls_x-doc_type
              scope        = 'GLOBAL'
              content_size = lv_size
              created_by   = ls_x-created_by
              created_at   = CONV timestampl( ls_x-ts )
            ) TO rt_.
          ENDIF.
        ENDLOOP.
      CATCH cx_root.
        " Silently handle errors - table might not exist
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
