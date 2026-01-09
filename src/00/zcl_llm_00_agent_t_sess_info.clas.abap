CLASS zcl_llm_00_agent_t_sess_info DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PUBLIC SECTION.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

ENDCLASS.

CLASS zcl_llm_00_agent_t_sess_info IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_session_info'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Get full details of a past investigation session including question, answer, ' &&
          'findings, and tool call summary. Use session_id from list_sessions or search_sessions.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'session_id'
               iv_desc = 'Session ID (full or partial - will match prefix)' ).
    add_param( iv_name = 'include_tool_calls'
               iv_type = 'boolean'
               iv_desc = 'Include tool call history summary (default: false)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_session_id TYPE string.
    DATA lv_include_tc TYPE abap_bool.

    lv_session_id = get_arg( 'session_id' ).
    lv_include_tc = get_arg_bool( 'include_tool_calls' ).

    IF lv_session_id IS INITIAL.
      fail( 'Session ID is required' ).
      RETURN.
    ENDIF.

    " Try to load session directly or find by prefix
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( lv_session_id ).

    " If not found directly, search by prefix
    IF lo_session IS NOT BOUND.
      DATA(lt_sessions) = lo_store->list( iv_max = 100 ).
      LOOP AT lt_sessions INTO DATA(ls_meta).
        IF ls_meta-session_id CP lv_session_id && '*'.
          lo_session = lo_store->load( ls_meta-session_id ).
          EXIT.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF lo_session IS NOT BOUND.
      fail( |Session not found: { lv_session_id }| ).
      RETURN.
    ENDIF.

    DATA(ls_data) = lo_session->get_data( ).

    " Build result
    DATA lv_result TYPE string.
    lv_result = |# Session: { ls_data-session_id }\n\n|.
    lv_result = lv_result && |**Status:** { ls_data-status }\n|.

    " Format dates
    DATA lv_created TYPE string.
    DATA lv_updated TYPE string.
    DATA lv_datum TYPE datum.
    DATA lv_uzeit TYPE uzeit.
    CONVERT TIME STAMP ls_data-created_at TIME ZONE sy-zonlo INTO DATE lv_datum TIME lv_uzeit.
    lv_created = |{ lv_datum DATE = ISO } { lv_uzeit TIME = ISO }|.
    CONVERT TIME STAMP ls_data-updated_at TIME ZONE sy-zonlo INTO DATE lv_datum TIME lv_uzeit.
    lv_updated = |{ lv_datum DATE = ISO } { lv_uzeit TIME = ISO }|.

    lv_result = lv_result && |**Created:** { lv_created }\n|.
    lv_result = lv_result && |**Updated:** { lv_updated }\n|.
    lv_result = lv_result && |**Tool Calls:** { ls_data-total_tool_calls }\n\n|.

    " Question
    lv_result = lv_result && |## Question\n\n{ ls_data-question }\n\n|.

    " Answer
    IF ls_data-answer IS NOT INITIAL.
      lv_result = lv_result && |## Answer\n\n{ ls_data-answer }\n\n|.
    ENDIF.

    " Findings
    IF ls_data-findings IS NOT INITIAL.
      lv_result = lv_result && |## Findings ({ lines( ls_data-findings ) })\n\n|.
      LOOP AT ls_data-findings INTO DATA(ls_finding).
        lv_result = lv_result && |### { ls_finding-title }\n|.
        lv_result = lv_result && |**Category:** { ls_finding-category } |.
        lv_result = lv_result && |**Severity:** { ls_finding-severity }\n\n|.
        lv_result = lv_result && |{ ls_finding-description }\n\n|.
      ENDLOOP.
    ENDIF.

    " Conclusions
    IF ls_data-conclusions IS NOT INITIAL.
      lv_result = lv_result && |## Conclusions ({ lines( ls_data-conclusions ) })\n\n|.
      LOOP AT ls_data-conclusions INTO DATA(ls_concl).
        lv_result = lv_result && |- **{ ls_concl-topic }** ({ ls_concl-confidence }): { ls_concl-conclusion }\n|.
      ENDLOOP.
      lv_result = lv_result && |\n|.
    ENDIF.

    " Tool call summary (optional)
    IF lv_include_tc = abap_true AND ls_data-hyper_runs IS NOT INITIAL.
      lv_result = lv_result && |## Tool Call Summary\n\n|.
      LOOP AT ls_data-hyper_runs INTO DATA(ls_run).
        lv_result = lv_result && |### Run { ls_run-hyper_id } ({ ls_run-verdict })\n|.
        DATA(lt_tools) = ls_run-executor-tool_calls.
        IF lt_tools IS NOT INITIAL.
          " Group by tool name
          TYPES: BEGIN OF ts_tool_count,
                   tool  TYPE string,
                   count TYPE i,
                 END OF ts_tool_count.
          DATA lt_counts TYPE STANDARD TABLE OF ts_tool_count.
          LOOP AT lt_tools INTO DATA(ls_tc).
            READ TABLE lt_counts WITH KEY tool = ls_tc-tool_name ASSIGNING FIELD-SYMBOL(<fs>).
            IF sy-subrc = 0.
              <fs>-count = <fs>-count + 1.
            ELSE.
              APPEND VALUE #( tool = ls_tc-tool_name count = 1 ) TO lt_counts.
            ENDIF.
          ENDLOOP.
          SORT lt_counts BY count DESCENDING.
          LOOP AT lt_counts INTO DATA(ls_cnt).
            lv_result = lv_result && |- { ls_cnt-tool }: { ls_cnt-count } calls\n|.
          ENDLOOP.
        ENDIF.
        lv_result = lv_result && |\n|.
      ENDLOOP.
    ENDIF.

    rv_ = lv_result.
  ENDMETHOD.

ENDCLASS.
