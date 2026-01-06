CLASS zcl_llm_00_agent_t_report DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    CONSTANTS c_max_rows TYPE i VALUE 500.

    METHODS run_report_with_alv
      IMPORTING iv_report  TYPE syrepid
                iv_variant TYPE variant OPTIONAL
                it_params  TYPE rsparams_tt OPTIONAL
                iv_max     TYPE i
      RETURNING VALUE(rv_) TYPE string.

    METHODS format_alv_result
      IMPORTING ir_data    TYPE REF TO data
                iv_max     TYPE i
      RETURNING VALUE(rv_) TYPE string.

ENDCLASS.

CLASS zcl_llm_00_agent_t_report IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'run_report'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Run an ABAP report program and capture ALV grid output as table data. ' &&
          'Useful for extracting data from standard SAP reports. ' &&
          'Provide report name and optionally a variant or parameters. ' &&
          'Returns ALV data in text table format (max 500 rows).'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'report'
               iv_desc = 'Report program name (e.g., RFITEMGL, RMMVRZ00)' ).
    add_param( iv_name = 'variant'
               iv_type = 'string'
               iv_desc = 'Report variant name (optional). If provided, uses saved selection screen values.'
               iv_required = abap_false ).
    add_param( iv_name = 'params'
               iv_type = 'string'
               iv_desc = 'JSON object with selection screen parameters (optional). ' &&
                         'Format: {"P_BUKRS":"1000","P_GJAHR":"2024"}. ' &&
                         'For select-options use: {"S_MATNR":{"SIGN":"I","OPTION":"EQ","LOW":"MAT001"}}'
               iv_required = abap_false ).
    add_param( iv_name = 'max_rows'
               iv_type = 'integer'
               iv_desc = 'Maximum rows to return (default 500, max 500)'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lt_params TYPE rsparams_tt.
    DATA lv_report TYPE syrepid.
    DATA lv_variant TYPE variant.
    DATA lv_max TYPE i.

    lv_report = to_upper( get_arg( 'report' ) ).
    lv_variant = get_arg( 'variant' ).
    DATA(lv_params_json) = get_arg( 'params' ).
    lv_max = get_arg_int( 'max_rows' ).

    IF lv_report IS INITIAL.
      fail( 'Parameter report is required' ).
      RETURN.
    ENDIF.

    " Validate report exists
    SELECT SINGLE name FROM trdir
      WHERE name = @lv_report
      INTO @DATA(lv_exists).
    IF sy-subrc <> 0.
      fail( |Report { lv_report } not found| ).
      RETURN.
    ENDIF.

    " Default/limit max rows
    IF lv_max <= 0 OR lv_max > c_max_rows.
      lv_max = c_max_rows.
    ENDIF.

    " Parse params JSON if provided
    IF lv_params_json IS NOT INITIAL.
      TRY.
          " Parse as simple key:value pairs
          DATA(lv_json_clean) = lv_params_json.
          REPLACE ALL OCCURRENCES OF '{' IN lv_json_clean WITH ''.
          REPLACE ALL OCCURRENCES OF '}' IN lv_json_clean WITH ''.
          REPLACE ALL OCCURRENCES OF '"' IN lv_json_clean WITH ''.
          SPLIT lv_json_clean AT ',' INTO TABLE DATA(lt_pairs).

          LOOP AT lt_pairs INTO DATA(lv_pair).
            SPLIT lv_pair AT ':' INTO DATA(lv_key) DATA(lv_val).
            CONDENSE lv_key NO-GAPS.
            CONDENSE lv_val NO-GAPS.
            IF lv_key IS NOT INITIAL.
              DATA(lv_kind) = COND rsparams-kind(
                WHEN lv_key+0(2) = 'S_' THEN 'S'
                ELSE 'P' ).
              APPEND VALUE #(
                selname = to_upper( lv_key )
                kind    = lv_kind
                sign    = 'I'
                option  = 'EQ'
                low     = lv_val
              ) TO lt_params.
            ENDIF.
          ENDLOOP.
        CATCH cx_root INTO DATA(lx_parse).
          fail( |Error parsing params: { lx_parse->get_text( ) }| ).
          RETURN.
      ENDTRY.
    ENDIF.

    " Validate variant if provided
    IF lv_variant IS NOT INITIAL.
      SELECT SINGLE variant FROM varid
        WHERE report = @lv_report AND variant = @lv_variant
        INTO @DATA(lv_var_exists).
      IF sy-subrc <> 0.
        fail( |Variant { lv_variant } not found for report { lv_report }| ).
        RETURN.
      ENDIF.
    ENDIF.

    rv_ = run_report_with_alv(
      iv_report  = lv_report
      iv_variant = lv_variant
      it_params  = lt_params
      iv_max     = lv_max ).

    IF rv_ IS INITIAL.
      fail( 'Report execution returned no output' ).
    ENDIF.
  ENDMETHOD.

  METHOD run_report_with_alv.
    DATA lt_rsparams TYPE rsparams_tt.

    " If variant provided, load it
    IF iv_variant IS NOT INITIAL.
      CALL FUNCTION 'RS_VARIANT_CONTENTS'
        EXPORTING
          report               = iv_report
          variant              = iv_variant
        TABLES
          valutab              = lt_rsparams
        EXCEPTIONS
          variant_non_existent = 1
          variant_obsolete     = 2
          OTHERS               = 3.
      IF sy-subrc <> 0.
        rv_ = |Cannot load variant { iv_variant }|.
        RETURN.
      ENDIF.
    ENDIF.

    " Override with provided params
    LOOP AT it_params INTO DATA(ls_param).
      READ TABLE lt_rsparams WITH KEY selname = ls_param-selname
                                       kind = ls_param-kind
                             ASSIGNING FIELD-SYMBOL(<fs_param>).
      IF sy-subrc = 0.
        <fs_param>-low = ls_param-low.
        <fs_param>-high = ls_param-high.
        <fs_param>-sign = ls_param-sign.
        <fs_param>-option = ls_param-option.
      ELSE.
        APPEND ls_param TO lt_rsparams.
      ENDIF.
    ENDLOOP.

    " Submit report and capture list output
    DATA lt_list TYPE TABLE OF abaplist.

    TRY.
        SUBMIT (iv_report)
          WITH SELECTION-TABLE lt_rsparams
          EXPORTING LIST TO MEMORY
          AND RETURN.
      CATCH cx_root INTO DATA(lx_submit).
        rv_ = |Error submitting report: { lx_submit->get_text( ) }|.
        RETURN.
    ENDTRY.

    " Get list output from memory
    CALL FUNCTION 'LIST_FROM_MEMORY'
      TABLES
        listobject = lt_list
      EXCEPTIONS
        not_found  = 1
        OTHERS     = 2.

    IF sy-subrc = 0 AND lt_list IS NOT INITIAL.
      " Convert list to text
      DATA lt_text TYPE TABLE OF char255.
      CALL FUNCTION 'LIST_TO_ASCI'
        TABLES
          listasci           = lt_text
          listobject         = lt_list
        EXCEPTIONS
          empty_list         = 1
          list_index_invalid = 2
          OTHERS             = 3.

      IF sy-subrc = 0.
        DATA(lv_count) = lines( lt_text ).
        IF lv_count > iv_max.
          lv_count = iv_max.
        ENDIF.

        rv_ = |Report { iv_report } output ({ lv_count } lines):\n\n|.
        DATA lv_idx TYPE i.
        LOOP AT lt_text INTO DATA(lv_line).
          lv_idx = lv_idx + 1.
          IF lv_idx > iv_max.
            rv_ = rv_ && |\n... (output truncated at { iv_max } lines)|.
            EXIT.
          ENDIF.
          rv_ = rv_ && lv_line && |\n|.
        ENDLOOP.
      ELSE.
        rv_ = |Report { iv_report } executed but output conversion failed|.
      ENDIF.
    ELSE.
      rv_ = |Report { iv_report } executed but produced no list output. | &&
            |This may happen if the report uses ALV Grid (GUI) or has no output.|.
    ENDIF.

    " Clear memory
    CALL FUNCTION 'LIST_FREE_MEMORY'.
  ENDMETHOD.

  METHOD format_alv_result.
    " Format table data for output
    FIELD-SYMBOLS <lt_data> TYPE STANDARD TABLE.
    FIELD-SYMBOLS <ls_row> TYPE any.

    ASSIGN ir_data->* TO <lt_data>.
    CHECK sy-subrc = 0.

    DATA(lv_count) = lines( <lt_data> ).
    rv_ = |Found { lv_count } row(s)|.
    IF lv_count >= iv_max.
      rv_ = rv_ && | (limited to { iv_max })|.
    ENDIF.
    rv_ = rv_ && |:\n\n|.

    READ TABLE <lt_data> INDEX 1 ASSIGNING <ls_row>.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    DATA(lo_struct) = CAST cl_abap_structdescr(
      cl_abap_typedescr=>describe_by_data( <ls_row> ) ).

    " Build header
    DATA lv_header TYPE string.
    LOOP AT lo_struct->components INTO DATA(ls_comp).
      lv_header = lv_header && ls_comp-name && ` | `.
    ENDLOOP.
    rv_ = rv_ && lv_header && |\n|.

    " Build rows
    LOOP AT <lt_data> ASSIGNING <ls_row>.
      IF sy-tabix > iv_max.
        rv_ = rv_ && |\n... (output truncated)|.
        EXIT.
      ENDIF.

      DATA lv_row TYPE string.
      CLEAR lv_row.
      LOOP AT lo_struct->components INTO ls_comp.
        ASSIGN COMPONENT ls_comp-name OF STRUCTURE <ls_row> TO FIELD-SYMBOL(<fs_val>).
        IF sy-subrc = 0.
          DATA lv_val TYPE string.
          TRY.
              lv_val = <fs_val>.
            CATCH cx_root.
              lv_val = '?'.
          ENDTRY.
          lv_row = lv_row && lv_val && ` | `.
        ENDIF.
      ENDLOOP.
      rv_ = rv_ && lv_row && |\n|.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
