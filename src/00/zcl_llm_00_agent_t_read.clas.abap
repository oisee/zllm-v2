CLASS zcl_llm_00_agent_t_read DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

ENDCLASS.

CLASS zcl_llm_00_agent_t_read IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'read_buffer'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Read a chunk from a buffered response. Use when a previous tool result was truncated. ' &&
          'Provides paginated access to large content. Use offset to read subsequent chunks.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'id'
               iv_desc = 'Buffer ID (e.g., BUF0001) from truncated response' ).
    add_param( iv_name = 'offset'
               iv_type = 'integer'
               iv_desc = 'Character offset to start reading from. Default: 0'
               iv_required = abap_false ).
    add_param( iv_name = 'length'
               iv_type = 'integer'
               iv_desc = 'Number of characters to read. Default: 8000'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA(lv_id) = to_upper( get_arg( 'id' ) ).
    DATA(lv_offset) = get_arg_int( 'offset' ).
    DATA(lv_length) = get_arg_int( 'length' ).

    IF lv_id IS INITIAL.
      fail( 'Parameter id is required' ).
      RETURN.
    ENDIF.

    DATA(lo_buffer) = zcl_llm_00_agent_buffer=>get_instance( ).

    " Check if buffer exists
    DATA(ls_info) = lo_buffer->get_info( lv_id ).
    IF ls_info IS INITIAL.
      " List available buffers
      DATA(lt_list) = lo_buffer->list( ).
      IF lines( lt_list ) = 0.
        fail( |Buffer { lv_id } not found. No buffers available.| ).
      ELSE.
        DATA(lv_avail) = concat_lines_of( table = lt_list sep = |\n| ).
        fail( |Buffer { lv_id } not found. Available buffers:\n{ lv_avail }| ).
      ENDIF.
      RETURN.
    ENDIF.

    rv_ = lo_buffer->read_chunk( iv_id = lv_id iv_offset = lv_offset iv_length = lv_length ).
  ENDMETHOD.

ENDCLASS.
