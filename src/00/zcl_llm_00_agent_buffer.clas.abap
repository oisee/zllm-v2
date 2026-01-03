CLASS zcl_llm_00_agent_buffer DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    TYPES: BEGIN OF ts_entry,
             id         TYPE string,
             content    TYPE string,
             total_len  TYPE i,
             created_at TYPE timestampl,
             source     TYPE string,  " tool that created this
           END OF ts_entry.

    CONSTANTS c_default_chunk   TYPE i VALUE 8000.
    CONSTANTS c_max_direct      TYPE i VALUE 12000.  " max before buffering
    CONSTANTS c_truncate_marker TYPE string VALUE '... [TRUNCATED - use read_buffer/search_buffer for full content]'.

    CLASS-METHODS get_instance
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_agent_buffer.

    " Store content and get ID
    METHODS store
      IMPORTING iv_content TYPE string
                iv_source  TYPE string OPTIONAL
      RETURNING VALUE(rv_) TYPE string.  " buffer ID

    " Get entry metadata
    METHODS get_info
      IMPORTING iv_id      TYPE string
      RETURNING VALUE(rs_) TYPE ts_entry.

    " Read chunk from buffer
    METHODS read_chunk
      IMPORTING iv_id      TYPE string
                iv_offset  TYPE i DEFAULT 0
                iv_length  TYPE i DEFAULT 0  " 0 = default chunk
      RETURNING VALUE(rv_) TYPE string.

    " Search within buffered content
    METHODS search
      IMPORTING iv_id          TYPE string
                iv_pattern     TYPE string
                iv_context     TYPE i DEFAULT 2  " lines before/after
                iv_max_matches TYPE i DEFAULT 20
      RETURNING VALUE(rv_)     TYPE string.

    " Check if content needs buffering
    METHODS needs_buffering
      IMPORTING iv_content TYPE string
      RETURNING VALUE(rv_) TYPE abap_bool.

    " Truncate and buffer if needed, return truncated or original
    METHODS truncate_if_needed
      IMPORTING iv_content   TYPE string
                iv_source    TYPE string OPTIONAL
      EXPORTING ev_buffer_id TYPE string
      RETURNING VALUE(rv_)   TYPE string.

    " List all buffers
    METHODS list
      RETURNING VALUE(rt_) TYPE string_table.

    " Clear buffer
    METHODS clear
      IMPORTING iv_id TYPE string OPTIONAL.  " empty = clear all

  PRIVATE SECTION.
    CLASS-DATA go_instance TYPE REF TO zcl_llm_00_agent_buffer.

    DATA mt_buffer TYPE HASHED TABLE OF ts_entry WITH UNIQUE KEY id.
    DATA mv_counter TYPE i.

    METHODS generate_id
      RETURNING VALUE(rv_) TYPE string.

ENDCLASS.

CLASS zcl_llm_00_agent_buffer IMPLEMENTATION.

  METHOD get_instance.
    IF go_instance IS NOT BOUND.
      go_instance = NEW #( ).
    ENDIF.
    ro_ = go_instance.
  ENDMETHOD.

  METHOD generate_id.
    ADD 1 TO mv_counter.
    DATA lv_ts TYPE timestampl.
    GET TIME STAMP FIELD lv_ts.
    rv_ = |BUF{ mv_counter WIDTH = 4 ALIGN = RIGHT PAD = '0' }|.
  ENDMETHOD.

  METHOD store.
    DATA ls_entry TYPE ts_entry.

    ls_entry-id        = generate_id( ).
    ls_entry-content   = iv_content.
    ls_entry-total_len = strlen( iv_content ).
    ls_entry-source    = iv_source.
    GET TIME STAMP FIELD ls_entry-created_at.

    INSERT ls_entry INTO TABLE mt_buffer.
    rv_ = ls_entry-id.
  ENDMETHOD.

  METHOD get_info.
    READ TABLE mt_buffer INTO rs_ WITH KEY id = iv_id.
  ENDMETHOD.

  METHOD read_chunk.
    DATA ls_entry TYPE ts_entry.
    DATA lv_length TYPE i.
    DATA lv_offset TYPE i.

    READ TABLE mt_buffer INTO ls_entry WITH KEY id = iv_id.
    IF sy-subrc <> 0.
      rv_ = |Buffer { iv_id } not found|.
      RETURN.
    ENDIF.

    lv_offset = iv_offset.
    lv_length = COND #( WHEN iv_length <= 0 THEN c_default_chunk ELSE iv_length ).

    " Bounds check
    IF lv_offset < 0. lv_offset = 0. ENDIF.
    IF lv_offset >= ls_entry-total_len.
      rv_ = |Offset { lv_offset } exceeds content length { ls_entry-total_len }|.
      RETURN.
    ENDIF.

    IF lv_offset + lv_length > ls_entry-total_len.
      lv_length = ls_entry-total_len - lv_offset.
    ENDIF.

    DATA(lv_chunk) = ls_entry-content+lv_offset(lv_length).

    rv_ = |Buffer { iv_id } [{ lv_offset }-{ lv_offset + lv_length }/{ ls_entry-total_len }]:\n\n{ lv_chunk }|.

    IF lv_offset + lv_length < ls_entry-total_len.
      rv_ = rv_ && |\n\n[More content available - use offset={ lv_offset + lv_length }]|.
    ENDIF.
  ENDMETHOD.

  METHOD search.
    DATA ls_entry TYPE ts_entry.
    DATA lt_lines TYPE string_table.
    DATA lv_matches TYPE i.

    READ TABLE mt_buffer INTO ls_entry WITH KEY id = iv_id.
    IF sy-subrc <> 0.
      rv_ = |Buffer { iv_id } not found|.
      RETURN.
    ENDIF.

    " Split into lines
    SPLIT ls_entry-content AT |\n| INTO TABLE lt_lines.

    rv_ = |Search "{ iv_pattern }" in buffer { iv_id } ({ ls_entry-total_len } chars, { lines( lt_lines ) } lines):\n|.
    rv_ = rv_ && |{ repeat( val = '-' occ = 60 ) }\n|.

    " Search lines
    LOOP AT lt_lines INTO DATA(lv_line).
      DATA(lv_idx) = sy-tabix.

      IF lv_line CS iv_pattern.
        ADD 1 TO lv_matches.
        IF lv_matches > iv_max_matches.
          rv_ = rv_ && |\n... (more matches, showing first { iv_max_matches })|.
          EXIT.
        ENDIF.

        rv_ = rv_ && |\nLine { lv_idx }:\n|.

        " Context before
        DATA(lv_from) = lv_idx - iv_context.
        IF lv_from < 1. lv_from = 1. ENDIF.

        DATA(lv_to) = lv_idx + iv_context.
        IF lv_to > lines( lt_lines ). lv_to = lines( lt_lines ). ENDIF.

        LOOP AT lt_lines INTO DATA(lv_ctx) FROM lv_from TO lv_to.
          DATA(lv_ctx_idx) = sy-tabix.
          DATA lv_marker TYPE string.
          lv_marker = COND #( WHEN lv_ctx_idx = lv_idx THEN '>>>' ELSE '   ' ).
          rv_ = rv_ && |{ lv_marker } { lv_ctx_idx WIDTH = 5 }: { lv_ctx }\n|.
        ENDLOOP.
      ENDIF.
    ENDLOOP.

    IF lv_matches = 0.
      rv_ = rv_ && |\nNo matches found.|.
    ELSE.
      rv_ = rv_ && |\n\nTotal matches: { lv_matches }|.
    ENDIF.
  ENDMETHOD.

  METHOD needs_buffering.
    rv_ = xsdbool( strlen( iv_content ) > c_max_direct ).
  ENDMETHOD.

  METHOD truncate_if_needed.
    CLEAR ev_buffer_id.

    IF NOT needs_buffering( iv_content ).
      rv_ = iv_content.
      RETURN.
    ENDIF.

    " Store full content
    ev_buffer_id = store( iv_content = iv_content iv_source = iv_source ).

    " Return truncated version
    DATA(lv_preview_len) = c_max_direct - strlen( c_truncate_marker ) - 200.
    IF lv_preview_len < 1000. lv_preview_len = 1000. ENDIF.

    rv_ = iv_content+0(lv_preview_len).
    rv_ = rv_ && |\n\n{ c_truncate_marker }|.
    rv_ = rv_ && |\nBuffer ID: { ev_buffer_id }|.
    rv_ = rv_ && |\nTotal length: { strlen( iv_content ) } chars|.
    rv_ = rv_ && |\nUse read_buffer(id="{ ev_buffer_id }", offset=0) to read more|.
    rv_ = rv_ && |\nUse search_buffer(id="{ ev_buffer_id }", pattern="...") to search|.
  ENDMETHOD.

  METHOD list.
    LOOP AT mt_buffer INTO DATA(ls_entry).
      APPEND |{ ls_entry-id }: { ls_entry-total_len } chars, source={ ls_entry-source }| TO rt_.
    ENDLOOP.
  ENDMETHOD.

  METHOD clear.
    IF iv_id IS INITIAL.
      CLEAR mt_buffer.
    ELSE.
      DELETE mt_buffer WHERE id = iv_id.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
