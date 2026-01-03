CLASS zcl_llm_00_qa_store DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_qa_store.

    CLASS-METHODS new
      IMPORTING iv_bin TYPE string DEFAULT 'ZLLM_QA'
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_qa_store.

  PRIVATE SECTION.
    DATA mv_bin TYPE string.
    DATA mt_pairs TYPE zif_llm_00_qa_store=>tt_qa_pairs.
    DATA mv_session_id TYPE string.
    DATA mv_seq TYPE i.

    METHODS constructor IMPORTING iv_bin TYPE string.
    METHODS generate_id RETURNING VALUE(rv_) TYPE sysuuid_c32.
    METHODS compute_hash IMPORTING iv_ TYPE string RETURNING VALUE(rv_) TYPE hash160.
    METHODS save_to_bin.
    METHODS load_from_bin IMPORTING iv_session_id TYPE string.

ENDCLASS.

CLASS zcl_llm_00_qa_store IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #( iv_bin ).
  ENDMETHOD.

  METHOD constructor.
    mv_bin = iv_bin.
  ENDMETHOD.

  METHOD generate_id.
    TRY.
        rv_ = cl_system_uuid=>create_uuid_c32_static( ).
      CATCH cx_uuid_error.
        rv_ = |{ sy-datum }{ sy-uzeit }{ sy-uname }{ mv_seq }|.
    ENDTRY.
  ENDMETHOD.

  METHOD compute_hash.
    rv_ = zcl_llm=>string_hash( iv_ ).
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~put.
    DATA ls_qa TYPE zif_llm_00_qa_store=>ts_qa_pair.
    ls_qa = is_qa.

    IF ls_qa-id IS INITIAL.
      ls_qa-id = generate_id( ).
    ENDIF.

    IF ls_qa-timestamp IS INITIAL.
      GET TIME STAMP FIELD ls_qa-timestamp.
    ENDIF.

    IF ls_qa-hash IS INITIAL AND ls_qa-request IS NOT INITIAL.
      ls_qa-hash = compute_hash( ls_qa-request ).
    ENDIF.

    " Track session for auto-save
    IF ls_qa-session_id IS NOT INITIAL.
      IF mv_session_id IS INITIAL OR mv_session_id <> ls_qa-session_id.
        " New session - load existing if any
        load_from_bin( ls_qa-session_id ).
        mv_session_id = ls_qa-session_id.
      ENDIF.
    ENDIF.

    mv_seq = mv_seq + 1.
    ls_qa-seq = mv_seq.

    APPEND ls_qa TO mt_pairs.
    rv_id = ls_qa-id.

    " Auto-save
    IF mv_session_id IS NOT INITIAL.
      save_to_bin( ).
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~store.
    DATA ls_qa TYPE zif_llm_00_qa_store=>ts_qa_pair.

    ls_qa-id         = generate_id( ).
    ls_qa-session_id = iv_session_id.
    ls_qa-parent_id  = iv_parent_id.
    ls_qa-request    = iv_request.
    ls_qa-response   = iv_response.
    ls_qa-model      = iv_model.
    ls_qa-duration   = iv_duration.
    ls_qa-hash       = compute_hash( iv_request ).
    GET TIME STAMP FIELD ls_qa-timestamp.

    " Determine direction
    IF iv_parent_id IS NOT INITIAL.
      ls_qa-direction = 'TOOL_RESULT'.
    ELSE.
      ls_qa-direction = 'REQUEST'.
    ENDIF.

    rv_id = zif_llm_00_qa_store~put( ls_qa ).
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~get.
    READ TABLE mt_pairs INTO rs_ WITH KEY id = iv_id.
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~get_by_hash.
    READ TABLE mt_pairs INTO rs_ WITH KEY hash = iv_hash.
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~get_by_request.
    DATA(lv_hash) = compute_hash( iv_request ).
    rs_ = zif_llm_00_qa_store~get_by_hash( lv_hash ).
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~get_session.
    IF iv_session_id <> mv_session_id.
      load_from_bin( iv_session_id ).
    ENDIF.
    rt_ = mt_pairs.
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~get_thread.
    LOOP AT mt_pairs INTO DATA(ls_pair)
      WHERE id = iv_parent_id OR parent_id = iv_parent_id.
      APPEND ls_pair TO rt_.
    ENDLOOP.
    SORT rt_ BY seq.
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~delete.
    DELETE mt_pairs WHERE id = iv_id.
    save_to_bin( ).
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~delete_session.
    " Delete from BIN
    DELETE FROM zllm_00_bin WHERE bin = @mv_bin AND name = @iv_session_id.
    COMMIT WORK.

    IF iv_session_id = mv_session_id.
      CLEAR mt_pairs.
      CLEAR mv_session_id.
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~export_session_json.
    IF iv_session_id <> mv_session_id.
      load_from_bin( iv_session_id ).
    ENDIF.

    " Build export structure
    DATA: BEGIN OF ls_export,
            session_id TYPE string,
            exported   TYPE timestampl,
            count      TYPE i,
            pairs      TYPE zif_llm_00_qa_store=>tt_qa_pairs,
          END OF ls_export.

    ls_export-session_id = iv_session_id.
    GET TIME STAMP FIELD ls_export-exported.
    ls_export-count = lines( mt_pairs ).
    ls_export-pairs = mt_pairs.

    rv_ = zcl_llm_00_json=>to_json( ls_export ).
  ENDMETHOD.

  METHOD zif_llm_00_qa_store~trim.
    DATA lv_cutoff TYPE timestampl.
    DATA lv_now TYPE timestampl.

    GET TIME STAMP FIELD lv_now.
    " Calculate cutoff (approximate - days * seconds)
    lv_cutoff = lv_now - ( iv_days * 86400 ).

    DELETE mt_pairs WHERE timestamp < lv_cutoff.
    save_to_bin( ).
  ENDMETHOD.

  METHOD save_to_bin.
    CHECK mv_session_id IS NOT INITIAL.

    DATA(lv_json) = zcl_llm_00_json=>to_json( mt_pairs ).
    DATA(lv_content) = zcl_llm=>string_to_xstring( lv_json ).
    DATA(lo_codec) = zcl_llm_00_codec=>new( ).
    lv_content = lo_codec->encode( lv_content ).

    DATA ls_bin TYPE zllm_00_bin.
    ls_bin-bin  = mv_bin.
    ls_bin-name = mv_session_id.
    ls_bin-v    = lv_content.
    GET TIME STAMP FIELD ls_bin-ts.

    MODIFY zllm_00_bin FROM ls_bin.
    COMMIT WORK.
  ENDMETHOD.

  METHOD load_from_bin.
    DATA lv_content TYPE xstring.

    SELECT SINGLE v FROM zllm_00_bin
      WHERE bin = @mv_bin AND name = @iv_session_id
      INTO @lv_content.

    IF sy-subrc <> 0.
      CLEAR mt_pairs.
      mv_session_id = iv_session_id.
      mv_seq = 0.
      RETURN.
    ENDIF.

    DATA(lo_codec) = zcl_llm_00_codec=>new( ).
    lv_content = lo_codec->decode( lv_content ).
    DATA(lv_json) = zcl_llm=>xstring_to_string( lv_content ).

    " Parse into pairs
    CLEAR mt_pairs.
    DATA lr_data TYPE REF TO data.
    lr_data = zcl_llm_00_json=>js_to_dref( lv_json ).

    FIELD-SYMBOLS <fs_tab> TYPE ANY TABLE.
    ASSIGN lr_data->* TO <fs_tab>.
    IF sy-subrc = 0.
      mt_pairs = <fs_tab>.
    ENDIF.

    mv_session_id = iv_session_id.

    " Find max seq
    mv_seq = 0.
    LOOP AT mt_pairs INTO DATA(ls_pair).
      IF ls_pair-seq > mv_seq.
        mv_seq = ls_pair-seq.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
