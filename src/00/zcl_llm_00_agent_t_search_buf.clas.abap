CLASS zcl_llm_00_agent_t_search_buf DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

ENDCLASS.

CLASS zcl_llm_00_agent_t_search_buf IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'search_buffer'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Search for a pattern within a buffered response. ' &&
          'Use when you need to find specific content in a large truncated result ' &&
          'without reading the entire buffer.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'id'
               iv_desc = 'Buffer ID (e.g., BUF0001)' ).
    add_param( iv_name = 'pattern'
               iv_desc = 'Text pattern to search for (case-insensitive)' ).
    add_param( iv_name = 'context'
               iv_type = 'integer'
               iv_desc = 'Lines of context before/after match. Default: 2'
               iv_required = abap_false ).
    add_param( iv_name = 'max_matches'
               iv_type = 'integer'
               iv_desc = 'Maximum matches to return. Default: 20'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA(lv_id) = to_upper( get_arg( 'id' ) ).
    DATA(lv_pattern) = get_arg( 'pattern' ).
    DATA(lv_context) = get_arg_int( 'context' ).
    DATA(lv_max) = get_arg_int( 'max_matches' ).

    IF lv_id IS INITIAL.
      fail( 'Parameter id is required' ).
      RETURN.
    ENDIF.

    IF lv_pattern IS INITIAL.
      fail( 'Parameter pattern is required' ).
      RETURN.
    ENDIF.

    IF lv_context <= 0. lv_context = 2. ENDIF.
    IF lv_max <= 0. lv_max = 20. ENDIF.

    DATA(lo_buffer) = zcl_llm_00_agent_buffer=>get_instance( ).

    " Check if buffer exists
    DATA(ls_info) = lo_buffer->get_info( lv_id ).
    IF ls_info IS INITIAL.
      DATA(lt_list) = lo_buffer->list( ).
      IF lines( lt_list ) = 0.
        fail( |Buffer { lv_id } not found. No buffers available.| ).
      ELSE.
        DATA(lv_avail) = concat_lines_of( table = lt_list sep = |\n| ).
        fail( |Buffer { lv_id } not found. Available buffers:\n{ lv_avail }| ).
      ENDIF.
      RETURN.
    ENDIF.

    rv_ = lo_buffer->search( iv_id = lv_id iv_pattern = lv_pattern
                             iv_context = lv_context iv_max_matches = lv_max ).
  ENDMETHOD.

ENDCLASS.
