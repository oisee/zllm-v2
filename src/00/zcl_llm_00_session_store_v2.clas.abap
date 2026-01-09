CLASS zcl_llm_00_session_store_v2 DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_session_store.

    CLASS-METHODS get_instance
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_session_store.

  PRIVATE SECTION.
    CLASS-DATA go_instance TYPE REF TO zcl_llm_00_session_store_v2.
    DATA mo_codec TYPE REF TO zif_llm_00_codec.

    METHODS constructor.

    METHODS compress_content
      IMPORTING iv_json    TYPE string
      RETURNING VALUE(rv_) TYPE string.

    METHODS decompress_content
      IMPORTING iv_compressed TYPE string
      RETURNING VALUE(rv_)    TYPE string.

    METHODS extract_metadata
      IMPORTING io_session TYPE REF TO zif_llm_00_session
      RETURNING VALUE(rs_) TYPE zllm_00_session.

ENDCLASS.


CLASS zcl_llm_00_session_store_v2 IMPLEMENTATION.

  METHOD get_instance.
    IF go_instance IS NOT BOUND.
      go_instance = NEW #( ).
    ENDIF.
    ro_ = go_instance.
  ENDMETHOD.

  METHOD constructor.
    mo_codec = zcl_llm_00_codec=>new( ).
  ENDMETHOD.

  METHOD zif_llm_00_session_store~save.
    DATA ls_db TYPE zllm_00_session.

    " Extract metadata
    ls_db = extract_metadata( io_session ).

    " Compress and store JSON content
    DATA(lv_json) = io_session->to_json( ).
    ls_db-content = compress_content( lv_json ).

    " Upsert
    MODIFY zllm_00_session FROM ls_db.
    COMMIT WORK.
  ENDMETHOD.

  METHOD zif_llm_00_session_store~load.
    DATA lv_content TYPE string.

    SELECT SINGLE content FROM zllm_00_session
      WHERE session_id = @iv_session_id
      INTO @lv_content.

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    " Decompress and parse
    DATA(lv_json) = decompress_content( lv_content ).
    ro_ = zcl_llm_00_session=>from_json( lv_json ).
  ENDMETHOD.

  METHOD zif_llm_00_session_store~delete.
    DELETE FROM zllm_00_session WHERE session_id = iv_session_id.
    COMMIT WORK.
  ENDMETHOD.

  METHOD zif_llm_00_session_store~exists.
    SELECT SINGLE session_id FROM zllm_00_session
      WHERE session_id = @iv_session_id
      INTO @DATA(lv_dummy).
    rv_ = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD zif_llm_00_session_store~list.
    DATA lv_where TYPE string.
    DATA lt_where TYPE string_table.

    " Build dynamic WHERE clause
    IF is_filter-uname IS NOT INITIAL.
      APPEND |uname = '{ is_filter-uname }'| TO lt_where.
    ENDIF.

    IF is_filter-status IS NOT INITIAL.
      APPEND |status = '{ is_filter-status }'| TO lt_where.
    ENDIF.

    IF is_filter-package IS NOT INITIAL.
      APPEND |packages LIKE '%{ is_filter-package }%'| TO lt_where.
    ENDIF.

    IF is_filter-date_from IS NOT INITIAL.
      APPEND |created_at >= '{ is_filter-date_from }000000'| TO lt_where.
    ENDIF.

    IF is_filter-date_to IS NOT INITIAL.
      APPEND |created_at <= '{ is_filter-date_to }235959'| TO lt_where.
    ENDIF.

    IF is_filter-question IS NOT INITIAL.
      APPEND |question LIKE '%{ is_filter-question }%'| TO lt_where.
    ENDIF.

    " Combine WHERE parts
    IF lt_where IS NOT INITIAL.
      lv_where = concat_lines_of( table = lt_where sep = | AND | ).
    ELSE.
      lv_where = '1 = 1'.
    ENDIF.

    " Query with dynamic WHERE
    SELECT session_id, uname, question, status, packages,
           tool_calls, findings_cnt, artifacts_cnt, hyper_runs_cnt,
           created_at, updated_at
      FROM zllm_00_session
      WHERE (lv_where)
      ORDER BY created_at DESCENDING
      INTO CORRESPONDING FIELDS OF TABLE @rt_
      UP TO @iv_max ROWS
      OFFSET @iv_offset.
  ENDMETHOD.

  METHOD zif_llm_00_session_store~count.
    DATA lv_where TYPE string.
    DATA lt_where TYPE string_table.

    " Build dynamic WHERE clause (same as list)
    IF is_filter-uname IS NOT INITIAL.
      APPEND |uname = '{ is_filter-uname }'| TO lt_where.
    ENDIF.

    IF is_filter-status IS NOT INITIAL.
      APPEND |status = '{ is_filter-status }'| TO lt_where.
    ENDIF.

    IF lt_where IS NOT INITIAL.
      lv_where = concat_lines_of( table = lt_where sep = | AND | ).
    ELSE.
      lv_where = '1 = 1'.
    ENDIF.

    SELECT COUNT(*) FROM zllm_00_session
      WHERE (lv_where)
      INTO @rv_.
  ENDMETHOD.

  METHOD zif_llm_00_session_store~cleanup_old.
    DATA(lv_cutoff) = cl_abap_tstmp=>subtractsecs(
      tstmp = utclong_current( )
      secs  = iv_days_old * 86400
    ).

    DELETE FROM zllm_00_session WHERE created_at < lv_cutoff.
    rv_cnt = sy-dbcnt.
    COMMIT WORK.
  ENDMETHOD.

  METHOD extract_metadata.
    DATA(ls_data) = io_session->get_data( ).

    rs_-session_id     = ls_data-session_id.
    rs_-uname          = sy-uname.
    rs_-question       = ls_data-question.
    rs_-status         = ls_data-status.
    rs_-packages       = concat_lines_of( table = ls_data-packages sep = ',' ).
    rs_-tool_calls     = ls_data-total_tool_calls.
    rs_-findings_cnt   = lines( ls_data-findings ).
    rs_-artifacts_cnt  = lines( ls_data-artifacts ).
    rs_-hyper_runs_cnt = lines( ls_data-hyper_runs ).
    rs_-created_at     = ls_data-created_at.
    rs_-updated_at     = ls_data-updated_at.

    " Truncate question if too long
    IF strlen( rs_-question ) > 255.
      rs_-question = rs_-question(255).
    ENDIF.
  ENDMETHOD.

  METHOD compress_content.
    DATA lv_xstring TYPE xstring.

    " Convert to UTF-8 bytes
    DATA(lo_conv) = cl_abap_conv_out_ce=>create( encoding = 'UTF-8' ).
    lo_conv->convert( EXPORTING data = iv_json IMPORTING buffer = lv_xstring ).

    " Compress using codec
    DATA(lv_encoded) = mo_codec->encode( lv_xstring ).
    rv_ = lv_encoded.
  ENDMETHOD.

  METHOD decompress_content.
    " Decompress using codec
    DATA(lv_xstring) = mo_codec->decode( CONV xstring( iv_compressed ) ).

    " Convert from UTF-8 bytes
    DATA(lo_conv) = cl_abap_conv_in_ce=>create( encoding = 'UTF-8' input = lv_xstring ).
    lo_conv->read( IMPORTING data = rv_ ).
  ENDMETHOD.

ENDCLASS.
