CLASS zcl_llm_00_agent_t_list_sess DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PUBLIC SECTION.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

ENDCLASS.

CLASS zcl_llm_00_agent_t_list_sess IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'list_sessions'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'List past investigation sessions to find relevant prior research. ' &&
          'Filter by status or question pattern to find specific investigations. ' &&
          'Use get_session_info to see full details of a session.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'status'
               iv_type = 'string'
               iv_desc = 'Filter by status: COMPLETE, PAUSED, IN_PROGRESS, or empty for all'
               iv_required = abap_false ).
    add_param( iv_name = 'question_pattern'
               iv_type = 'string'
               iv_desc = 'Filter sessions where question contains this pattern (case-insensitive)'
               iv_required = abap_false ).
    add_param( iv_name = 'max_results'
               iv_type = 'integer'
               iv_desc = 'Maximum number of sessions to return (default: 20)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_status   TYPE string.
    DATA lv_pattern  TYPE string.
    DATA lv_max      TYPE i.

    lv_status  = get_arg( 'status' ).
    lv_pattern = get_arg( 'question_pattern' ).
    lv_max     = get_arg_int( 'max_results' ).

    " Defaults
    IF lv_max <= 0.
      lv_max = 20.
    ENDIF.

    IF lv_status IS NOT INITIAL.
      TRANSLATE lv_status TO UPPER CASE.
    ENDIF.

    " Get sessions from store
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lt_sessions) = lo_store->list( iv_status = lv_status iv_max = lv_max * 3 ).

    " Filter by question pattern if specified
    IF lv_pattern IS NOT INITIAL.
      TRANSLATE lv_pattern TO UPPER CASE.
      DELETE lt_sessions WHERE NOT ( question CS lv_pattern ).
    ENDIF.

    " Limit results
    IF lines( lt_sessions ) > lv_max.
      DELETE lt_sessions FROM lv_max + 1.
    ENDIF.

    IF lt_sessions IS INITIAL.
      rv_ = 'No sessions found matching the criteria.'.
      RETURN.
    ENDIF.

    " Build result table
    DATA lv_result TYPE string.
    lv_result = |Found { lines( lt_sessions ) } session(s):\n\n|.
    lv_result = lv_result && '| Session ID | Status | Question | Date |' &&
                cl_abap_char_utilities=>newline.
    lv_result = lv_result && '|------------|--------|----------|------|' &&
                cl_abap_char_utilities=>newline.

    LOOP AT lt_sessions INTO DATA(ls_sess).
      " Truncate question to 50 chars
      DATA(lv_question) = ls_sess-question.
      IF strlen( lv_question ) > 50.
        lv_question = lv_question(50) && '...'.
      ENDIF.
      " Replace newlines with space
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_question WITH ' '.
      REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_question WITH ' '.

      " Format date
      DATA lv_date TYPE string.
      DATA lv_datum TYPE datum.
      CONVERT TIME STAMP ls_sess-created_at TIME ZONE sy-zonlo INTO DATE lv_datum.
      lv_date = |{ lv_datum DATE = ISO }|.

      " Short session ID (first 12 chars)
      DATA(lv_sid) = ls_sess-session_id.
      IF strlen( lv_sid ) > 12.
        lv_sid = lv_sid(12) && '...'.
      ENDIF.

      lv_result = lv_result && '| ' && lv_sid && ' | ' && ls_sess-status &&
                  ' | ' && lv_question &&
                  ' | ' && lv_date && ' |' && cl_abap_char_utilities=>newline.
    ENDLOOP.

    lv_result = lv_result && cl_abap_char_utilities=>newline &&
                |Use get_session_info(session_id) to see full details of a session.|.

    rv_ = lv_result.
  ENDMETHOD.

ENDCLASS.
