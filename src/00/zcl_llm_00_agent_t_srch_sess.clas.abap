CLASS zcl_llm_00_agent_t_srch_sess DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PUBLIC SECTION.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

ENDCLASS.

CLASS zcl_llm_00_agent_t_srch_sess IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'search_sessions'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Search/grep through past session content (questions, answers, findings). ' &&
          'Returns matching sessions with context snippets. ' &&
          'Use to find prior investigations that may contain relevant information.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'pattern'
               iv_desc = 'Search pattern (case-insensitive substring match)' ).
    add_param( iv_name = 'search_in'
               iv_type = 'string'
               iv_desc = 'Where to search: all (default), question, answer, findings'
               iv_required = abap_false ).
    add_param( iv_name = 'max_results'
               iv_type = 'integer'
               iv_desc = 'Maximum number of matching sessions (default: 10)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_pattern   TYPE string.
    DATA lv_search_in TYPE string.
    DATA lv_max       TYPE i.
    DATA lv_matches   TYPE i.

    lv_pattern   = get_arg( 'pattern' ).
    lv_search_in = get_arg( 'search_in' ).
    lv_max       = get_arg_int( 'max_results' ).

    IF lv_pattern IS INITIAL.
      fail( 'Search pattern is required' ).
      RETURN.
    ENDIF.

    TRANSLATE lv_pattern TO UPPER CASE.

    IF lv_search_in IS INITIAL.
      lv_search_in = 'all'.
    ENDIF.
    TRANSLATE lv_search_in TO LOWER CASE.

    IF lv_max <= 0.
      lv_max = 10.
    ENDIF.

    " Get all sessions (load more to filter through)
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lt_sessions) = lo_store->list( iv_max = 100 ).

    " Build result
    DATA lv_result TYPE string.
    lv_result = |Searching for "{ lv_pattern }" in { lv_search_in }...\n\n|.

    LOOP AT lt_sessions INTO DATA(ls_meta).
      IF lv_matches >= lv_max.
        EXIT.
      ENDIF.

      " Load full session to search content
      DATA(lo_session) = lo_store->load( ls_meta-session_id ).
      IF lo_session IS NOT BOUND.
        CONTINUE.
      ENDIF.

      DATA(ls_data) = lo_session->get_data( ).
      DATA lv_found TYPE abap_bool.
      DATA lv_context TYPE string.
      DATA lv_match_location TYPE string.

      " Search in question
      IF lv_search_in = 'all' OR lv_search_in = 'question'.
        DATA(lv_question_upper) = to_upper( ls_data-question ).
        IF lv_question_upper CS lv_pattern.
          lv_found = abap_true.
          lv_match_location = 'question'.
          lv_context = ls_data-question.
          IF strlen( lv_context ) > 100.
            lv_context = lv_context(100) && '...'.
          ENDIF.
        ENDIF.
      ENDIF.

      " Search in answer
      IF lv_found = abap_false AND ( lv_search_in = 'all' OR lv_search_in = 'answer' ).
        DATA(lv_answer_upper) = to_upper( ls_data-answer ).
        IF lv_answer_upper CS lv_pattern.
          lv_found = abap_true.
          lv_match_location = 'answer'.
          " Extract context around match
          DATA(lv_pos) = find( val = lv_answer_upper sub = lv_pattern ).
          DATA(lv_start) = lv_pos - 30.
          IF lv_start < 0. lv_start = 0. ENDIF.
          DATA(lv_len) = 100.
          IF lv_start + lv_len > strlen( ls_data-answer ).
            lv_len = strlen( ls_data-answer ) - lv_start.
          ENDIF.
          lv_context = ls_data-answer+lv_start(lv_len).
          IF lv_start > 0. lv_context = '...' && lv_context. ENDIF.
          IF lv_start + lv_len < strlen( ls_data-answer ). lv_context = lv_context && '...'. ENDIF.
        ENDIF.
      ENDIF.

      " Search in findings
      IF lv_found = abap_false AND ( lv_search_in = 'all' OR lv_search_in = 'findings' ).
        LOOP AT ls_data-findings INTO DATA(ls_finding).
          DATA(lv_finding_text) = to_upper( ls_finding-title && ' ' && ls_finding-description ).
          IF lv_finding_text CS lv_pattern.
            lv_found = abap_true.
            lv_match_location = 'finding'.
            lv_context = ls_finding-title && ': ' && ls_finding-description.
            IF strlen( lv_context ) > 100.
              lv_context = lv_context(100) && '...'.
            ENDIF.
            EXIT.
          ENDIF.
        ENDLOOP.
      ENDIF.

      " Add to results if found
      IF lv_found = abap_true.
        lv_matches = lv_matches + 1.
        REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN lv_context WITH ' '.
        REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN lv_context WITH ' '.

        lv_result = lv_result && |### { lv_matches }. Session { ls_meta-session_id(12) }...\n|.
        lv_result = lv_result && |**Status:** { ls_data-status } |.
        lv_result = lv_result && |**Match in:** { lv_match_location }\n|.
        lv_result = lv_result && |**Context:** { lv_context }\n\n|.
      ENDIF.
    ENDLOOP.

    IF lv_matches = 0.
      rv_ = |No sessions found containing "{ lv_pattern }".|.
    ELSE.
      lv_result = lv_result && |---\nFound { lv_matches } matching session(s). |.
      lv_result = lv_result && |Use get_session_info(session_id) for full details.|.
      rv_ = lv_result.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
