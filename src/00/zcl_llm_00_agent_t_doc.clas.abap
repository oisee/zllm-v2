CLASS zcl_llm_00_agent_t_doc DEFINITION PUBLIC FINAL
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

CLASS zcl_llm_00_agent_t_doc IMPLEMENTATION.

  METHOD set_context.
    mo_context = io_.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'create_doc'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Create a markdown document as investigation output. ' &&
          'Use for summaries, analysis reports, or documentation. ' &&
          'If type=summary, collected findings and cited sources will be appended automatically.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'title'
               iv_desc = 'Document title' ).
    add_param( iv_name = 'content'
               iv_desc = 'Main content in markdown format' ).
    add_param( iv_name = 'type'
               iv_type = 'string'
               iv_desc = 'Document type: summary, analysis, or notes. Summary auto-includes findings.'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_title   TYPE string.
    DATA lv_content TYPE string.
    DATA lv_type    TYPE string.
    DATA lv_doc     TYPE string.

    lv_title   = get_arg( 'title' ).
    lv_content = get_arg( 'content' ).
    lv_type    = get_arg( 'type' ).

    IF lv_type IS INITIAL. lv_type = 'notes'. ENDIF.

    " Validate
    IF lv_title IS INITIAL.
      fail( 'Title is required' ).
      RETURN.
    ENDIF.

    " Build markdown document
    lv_doc = |# { lv_title }\n\n|.
    lv_doc = lv_doc && |**Generated:** { sy-datum DATE = ISO } { sy-uzeit TIME = ISO }\n|.
    lv_doc = lv_doc && |**Type:** { lv_type }\n\n|.
    lv_doc = lv_doc && |---\n\n|.
    lv_doc = lv_doc && lv_content.

    " If summary type and context available, append findings and sources
    IF lv_type = 'summary' AND mo_context IS BOUND.
      DATA(lt_findings) = mo_context->get_findings( ).
      IF lt_findings IS NOT INITIAL.
        lv_doc = lv_doc && |\n\n---\n\n## Findings\n\n|.

        LOOP AT lt_findings INTO DATA(ls_finding).
          lv_doc = lv_doc && |### { ls_finding-title }\n\n|.
          lv_doc = lv_doc && |**Severity:** { ls_finding-severity } |.
          lv_doc = lv_doc && |**Category:** { ls_finding-category }\n\n|.
          IF ls_finding-source IS NOT INITIAL.
            lv_doc = lv_doc && |**Source:** `{ ls_finding-source }`\n\n|.
          ENDIF.
          lv_doc = lv_doc && |{ ls_finding-description }\n\n|.
        ENDLOOP.
      ENDIF.

      " Append sources (references)
      DATA(lt_sources) = mo_context->get_sources( ).
      IF lt_sources IS NOT INITIAL.
        lv_doc = lv_doc && |\n\n---\n\n## Sources\n\n|.
        lv_doc = lv_doc && |Objects consulted during this investigation:\n\n|.

        LOOP AT lt_sources INTO DATA(ls_source).
          lv_doc = lv_doc && '| ' && ls_source-object_type &&
                   ' | `' && ls_source-object_name && '` | ' &&
                   ls_source-relevance && ' | ' &&
                   ls_source-description && ' |' && cl_abap_char_utilities=>newline.
        ENDLOOP.

        " Add table header at beginning
        DATA lv_sources_table TYPE string.
        lv_sources_table = '| Type | Object | Relevance | Description |' && cl_abap_char_utilities=>newline.
        lv_sources_table = lv_sources_table && '|------|--------|-----------|-------------|' && cl_abap_char_utilities=>newline.

        " Find position after "Objects consulted..." line and insert header
        DATA(lv_pos) = find( val = lv_doc sub = 'Objects consulted during this investigation:' ).
        IF lv_pos >= 0.
          DATA(lv_insert_pos) = lv_pos + strlen( 'Objects consulted during this investigation:' ) + 2.
          lv_doc = lv_doc(lv_insert_pos) && lv_sources_table && lv_doc+lv_insert_pos.
        ENDIF.
      ENDIF.
    ENDIF.

    " Generate UUID for artifact
    DATA lv_uuid TYPE sysuuid_c32.
    TRY.
        lv_uuid = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        lv_uuid = |{ sy-datum }{ sy-uzeit }|.
    ENDTRY.

    " Store in context if available
    IF mo_context IS BOUND.
      mo_context->add_artifact( VALUE #(
        id      = lv_uuid
        name    = lv_title
        type    = 'markdown'
        content = lv_doc
      ) ).
    ENDIF.

    rv_ = |Document "{ lv_title }" created ({ strlen( lv_doc ) } chars)|.
  ENDMETHOD.

ENDCLASS.
