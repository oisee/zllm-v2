CLASS zcl_llm_00_tool_fm DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_tool.
    ALIASES get_name FOR zif_llm_00_tool~get_name.
    ALIASES get_description FOR zif_llm_00_tool~get_description.
    ALIASES get_definition FOR zif_llm_00_tool~get_definition.
    ALIASES get_json_schema FOR zif_llm_00_tool~get_json_schema.
    ALIASES invoke FOR zif_llm_00_tool~invoke.
    ALIASES set_trace FOR zif_llm_00_tool~set_trace.

    CLASS-METHODS new
      IMPORTING iv_fm      TYPE tfdir-funcname
                iv_desc    TYPE string OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_fm
      RAISING   zcx_s.

    METHODS constructor
      IMPORTING iv_fm   TYPE tfdir-funcname
                iv_desc TYPE string OPTIONAL
      RAISING   zcx_s.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ts_fm_param,
        parameter TYPE string,
        dbfield   TYPE string,
        optional  TYPE abap_bool,
      END OF ts_fm_param,
      tt_fm_params TYPE STANDARD TABLE OF ts_fm_param WITH EMPTY KEY.

    DATA mv_fm          TYPE tfdir-funcname.  " Original FM name (for CALL FUNCTION)
    DATA mv_tool_name   TYPE string.          " Sanitized name (for LLM API)
    DATA mv_description TYPE string.
    DATA mt_import      TYPE tt_fm_params.
    DATA mt_export      TYPE tt_fm_params.
    DATA mt_tables      TYPE tt_fm_params.    " TABLES parameters (for BAPIs)
    DATA mo_trace       TYPE REF TO zif_llm_00_trace.

    METHODS read_fm_metadata RAISING zcx_s.
    METHODS build_tool_params RETURNING VALUE(rt_) TYPE zif_llm_00_tool~tt_tool_params.
    METHODS abap_type_to_json_type IMPORTING iv_dbfield TYPE string RETURNING VALUE(rv_) TYPE string.
    METHODS sanitize_name IMPORTING iv_ TYPE clike RETURNING VALUE(rv_) TYPE string.

ENDCLASS.


CLASS zcl_llm_00_tool_fm IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #( iv_fm = iv_fm iv_desc = iv_desc ).
  ENDMETHOD.

  METHOD constructor.
    mv_fm = iv_fm.
    mv_tool_name = sanitize_name( iv_fm ).
    mv_description = iv_desc.
    read_fm_metadata( ).
  ENDMETHOD.

  METHOD sanitize_name.
    " Claude API requires: ^[a-zA-Z0-9_-]{1,128}$
    " Replace / with _ for namespaced FMs like /SDF/CCMS_GET_TIME_INFO
    rv_ = iv_.
    REPLACE ALL OCCURRENCES OF '/' IN rv_ WITH '_'.
    " Remove leading/trailing underscores
    SHIFT rv_ LEFT DELETING LEADING '_'.
    SHIFT rv_ RIGHT DELETING TRAILING '_'.
    CONDENSE rv_.
  ENDMETHOD.

  METHOD read_fm_metadata.
    DATA: lt_imp  TYPE TABLE OF rsimp,
          lt_exp  TYPE TABLE OF rsexp,
          lt_chg  TYPE TABLE OF rscha,
          lt_tbl  TYPE TABLE OF rstbl,
          lt_exc  TYPE TABLE OF rsexc,
          lt_doc  TYPE TABLE OF rsfdo,
          lt_src  TYPE TABLE OF rssource,
          lv_short_text TYPE tftit-stext.

    TRY.
        CALL FUNCTION 'RPY_FUNCTIONMODULE_READ_NEW'
          EXPORTING
            functionname       = mv_fm
          IMPORTING
            short_text         = lv_short_text
          TABLES
            import_parameter   = lt_imp
            export_parameter   = lt_exp
            changing_parameter = lt_chg
            tables_parameter   = lt_tbl
            exception_list     = lt_exc
            documentation      = lt_doc
            source             = lt_src
          EXCEPTIONS
            error_message      = 1
            function_not_found = 2
            invalid_name       = 3
            OTHERS             = 4.
      CATCH cx_root INTO DATA(lx_rpy).
        zcx_s=>raise( |FM metadata read failed: { lx_rpy->get_text( ) }| ).
    ENDTRY.

    IF sy-subrc <> 0.
      DATA(lv_msg) = |Function module { mv_fm } not found|.
      zcx_s=>raise( lv_msg ).
    ENDIF.

    IF mv_description IS INITIAL.
      mv_description = lv_short_text.
    ENDIF.

    LOOP AT lt_imp INTO DATA(ls_imp).
      APPEND VALUE ts_fm_param(
        parameter = ls_imp-parameter
        dbfield   = ls_imp-dbfield
        optional  = xsdbool( ls_imp-optional = 'X' )
      ) TO mt_import.
    ENDLOOP.

    LOOP AT lt_exp INTO DATA(ls_exp).
      DATA(lv_type) = COND string(
        WHEN ls_exp-dbfield IS NOT INITIAL THEN ls_exp-dbfield
        WHEN ls_exp-typ IS NOT INITIAL THEN ls_exp-typ
        ELSE 'STRING' ).
      APPEND VALUE ts_fm_param(
        parameter = ls_exp-parameter
        dbfield   = lv_type
      ) TO mt_export.
    ENDLOOP.

    " Store TABLES parameters (important for BAPIs)
    LOOP AT lt_tbl INTO DATA(ls_tbl).
      DATA(lv_tbl_type) = COND string(
        WHEN ls_tbl-dbstruct IS NOT INITIAL THEN ls_tbl-dbstruct
        WHEN ls_tbl-typ IS NOT INITIAL THEN ls_tbl-typ
        ELSE '' ).
      APPEND VALUE ts_fm_param(
        parameter = ls_tbl-parameter
        dbfield   = lv_tbl_type
      ) TO mt_tables.
    ENDLOOP.
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_name.
    " Return sanitized name for LLM API
    rv_ = mv_tool_name.
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_description.
    rv_ = mv_description.
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_definition.
    rs_-name        = mv_tool_name.  " Use sanitized name
    rs_-description = mv_description.
    rs_-parameters  = build_tool_params( ).
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_json_schema.
    DATA(ls_def) = zif_llm_00_tool~get_definition( ).
    rv_ = zcl_llm_00_json=>to_json( ls_def ).
  ENDMETHOD.

  METHOD zif_llm_00_tool~invoke.
    DATA lv_start TYPE timestampl.
    DATA lv_end   TYPE timestampl.
    DATA lt_ptab  TYPE abap_func_parmbind_tab.
    DATA lt_etab  TYPE abap_func_excpbind_tab.

    GET TIME STAMP FIELD lv_start.
    rs_-call_id = iv_call_id.

    IF mo_trace IS BOUND.
      mo_trace->tool_call( iv_tool_name = CONV string( mv_fm )
                           iv_arguments = iv_arguments
                           iv_call_id   = iv_call_id ).
    ENDIF.

    TRY.
        " Parse JSON arguments into a generic structure
        DATA lr_args TYPE REF TO data.
        lr_args = zcl_llm_00_json=>js_to_dref( iv_arguments ).
        ASSIGN lr_args->* TO FIELD-SYMBOL(<fs_args>).

        " Build parameter table from parsed JSON
        LOOP AT mt_import INTO DATA(ls_imp).
          DATA lr_data TYPE REF TO data.
          TRY.
              " Try to create data with specified type, fall back to string
              IF ls_imp-dbfield IS NOT INITIAL.
                CREATE DATA lr_data TYPE (ls_imp-dbfield).
              ELSE.
                CREATE DATA lr_data TYPE string.
              ENDIF.
              ASSIGN lr_data->* TO FIELD-SYMBOL(<fs_val>).

              " Try to get value from parsed JSON (may be reference or direct value)
              ASSIGN COMPONENT to_upper( ls_imp-parameter ) OF STRUCTURE <fs_args> TO FIELD-SYMBOL(<fs_json_val>).
              IF sy-subrc = 0 AND <fs_json_val> IS ASSIGNED.
                " Check if it's a data reference and dereference it
                DATA(lo_type) = cl_abap_typedescr=>describe_by_data( <fs_json_val> ).
                IF lo_type->type_kind = cl_abap_typedescr=>typekind_dref.
                  " It's a reference - dereference it
                  ASSIGN <fs_json_val>->* TO FIELD-SYMBOL(<fs_deref>).
                  IF sy-subrc = 0.
                    <fs_val> = <fs_deref>.
                  ENDIF.
                ELSE.
                  " Direct value
                  <fs_val> = <fs_json_val>.
                ENDIF.
                INSERT VALUE abap_func_parmbind(
                  name  = ls_imp-parameter
                  kind  = abap_func_exporting
                  value = lr_data
                ) INTO TABLE lt_ptab.
              ENDIF.
            CATCH cx_sy_create_data_error.
              " Type not found - try with string type
              TRY.
                  CREATE DATA lr_data TYPE string.
                  ASSIGN lr_data->* TO <fs_val>.
                  ASSIGN COMPONENT to_upper( ls_imp-parameter ) OF STRUCTURE <fs_args> TO <fs_json_val>.
                  IF sy-subrc = 0 AND <fs_json_val> IS ASSIGNED.
                    lo_type = cl_abap_typedescr=>describe_by_data( <fs_json_val> ).
                    IF lo_type->type_kind = cl_abap_typedescr=>typekind_dref.
                      ASSIGN <fs_json_val>->* TO <fs_deref>.
                      IF sy-subrc = 0.
                        <fs_val> = <fs_deref>.
                      ENDIF.
                    ELSE.
                      <fs_val> = <fs_json_val>.
                    ENDIF.
                    INSERT VALUE abap_func_parmbind(
                      name  = ls_imp-parameter
                      kind  = abap_func_exporting
                      value = lr_data
                    ) INTO TABLE lt_ptab.
                  ENDIF.
                CATCH cx_root.
                  CONTINUE.
              ENDTRY.
            CATCH cx_root.
              CONTINUE.
          ENDTRY.
        ENDLOOP.

        " Add export parameters
        LOOP AT mt_export INTO DATA(ls_exp).
          DATA lr_result TYPE REF TO data.
          TRY.
              IF ls_exp-dbfield IS NOT INITIAL.
                CREATE DATA lr_result TYPE (ls_exp-dbfield).
              ELSE.
                CREATE DATA lr_result TYPE string.
              ENDIF.
              INSERT VALUE abap_func_parmbind(
                name  = ls_exp-parameter
                kind  = abap_func_importing
                value = lr_result
              ) INTO TABLE lt_ptab.
            CATCH cx_sy_create_data_error.
              " Type not found - use string
              TRY.
                  CREATE DATA lr_result TYPE string.
                  INSERT VALUE abap_func_parmbind(
                    name  = ls_exp-parameter
                    kind  = abap_func_importing
                    value = lr_result
                  ) INTO TABLE lt_ptab.
                CATCH cx_root.
                  CONTINUE.
              ENDTRY.
            CATCH cx_root.
              CONTINUE.
          ENDTRY.
        ENDLOOP.

        " Add TABLES parameters (required for BAPIs)
        LOOP AT mt_tables INTO DATA(ls_tbl).
          DATA lr_table TYPE REF TO data.
          TRY.
              IF ls_tbl-dbfield IS NOT INITIAL.
                CREATE DATA lr_table TYPE STANDARD TABLE OF (ls_tbl-dbfield).
              ELSE.
                " Fallback to generic string table
                CREATE DATA lr_table TYPE string_table.
              ENDIF.
              INSERT VALUE abap_func_parmbind(
                name  = ls_tbl-parameter
                kind  = abap_func_tables
                value = lr_table
              ) INTO TABLE lt_ptab.
            CATCH cx_sy_create_data_error.
              " Type not found - use string table
              TRY.
                  CREATE DATA lr_table TYPE string_table.
                  INSERT VALUE abap_func_parmbind(
                    name  = ls_tbl-parameter
                    kind  = abap_func_tables
                    value = lr_table
                  ) INTO TABLE lt_ptab.
                CATCH cx_root.
                  CONTINUE.
              ENDTRY.
            CATCH cx_root.
              CONTINUE.
          ENDTRY.
        ENDLOOP.

        " Execute FM using original name
        INSERT VALUE abap_func_excpbind( name = 'OTHERS' value = 99 ) INTO TABLE lt_etab.

        CALL FUNCTION mv_fm
          PARAMETER-TABLE lt_ptab
          EXCEPTION-TABLE lt_etab.

        IF sy-subrc <> 0.
          DATA(lv_err) = |FM { mv_fm } returned sy-subrc { sy-subrc }|.
          zcx_s=>raise( lv_err ).
        ENDIF.

        " Build result JSON from export params and tables
        DATA lt_result TYPE string_table.
        LOOP AT lt_ptab INTO DATA(ls_ptab) WHERE kind = abap_func_importing.
          ASSIGN ls_ptab-value->* TO FIELD-SYMBOL(<fs_res>).
          APPEND '"' && ls_ptab-name && '":' && zcl_llm_00_json=>to_json( <fs_res> ) TO lt_result.
        ENDLOOP.

        " Add TABLES results (for BAPIs)
        LOOP AT lt_ptab INTO ls_ptab WHERE kind = abap_func_tables.
          ASSIGN ls_ptab-value->* TO <fs_res>.
          APPEND '"' && ls_ptab-name && '":' && zcl_llm_00_json=>to_json( <fs_res> ) TO lt_result.
        ENDLOOP.

        rs_-success = abap_true.
        rs_-output  = '{' && concat_lines_of( table = lt_result sep = ',' ) && '}'.

      CATCH cx_root INTO DATA(lx_error).
        rs_-success = abap_false.
        rs_-error   = lx_error->get_text( ).
    ENDTRY.

    GET TIME STAMP FIELD lv_end.
    rs_-duration = cl_abap_tstmp=>subtract( tstmp1 = lv_end tstmp2 = lv_start ) * 1000.

    IF mo_trace IS BOUND.
      mo_trace->tool_result(
        iv_call_id  = iv_call_id
        iv_success  = rs_-success
        iv_result   = COND #( WHEN rs_-success = abap_true THEN rs_-output ELSE rs_-error )
        iv_duration = rs_-duration ).
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_tool~set_trace.
    mo_trace = io_.
  ENDMETHOD.

  METHOD build_tool_params.
    LOOP AT mt_import INTO DATA(ls_imp).
      APPEND VALUE zif_llm_00_tool~ts_tool_param(
        name        = to_lower( ls_imp-parameter )
        type        = abap_type_to_json_type( ls_imp-dbfield )
        description = ls_imp-parameter
        required    = xsdbool( ls_imp-optional = abap_false )
      ) TO rt_.
    ENDLOOP.
  ENDMETHOD.

  METHOD abap_type_to_json_type.
    " Map ABAP types to JSON schema types
    " Handle cases where type cannot be resolved
    DATA lo_elem TYPE REF TO cl_abap_elemdescr.
    DATA lo_type TYPE REF TO cl_abap_typedescr.

    " Default fallback
    rv_ = 'string'.

    " Skip if no type name provided
    IF iv_dbfield IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        " Use describe_by_name with explicit exception handling
        cl_abap_typedescr=>describe_by_name(
          EXPORTING
            p_name         = iv_dbfield
          RECEIVING
            p_descr_ref    = lo_type
          EXCEPTIONS
            type_not_found = 1
            OTHERS         = 2 ).

        IF sy-subrc <> 0.
          " Type not found - use default string
          RETURN.
        ENDIF.

        IF lo_type->kind = cl_abap_typedescr=>kind_elem.
          lo_elem ?= lo_type.
          CASE lo_elem->type_kind.
            WHEN cl_abap_typedescr=>typekind_int OR
                 cl_abap_typedescr=>typekind_int1 OR
                 cl_abap_typedescr=>typekind_int2.
              rv_ = 'integer'.
            WHEN cl_abap_typedescr=>typekind_packed OR
                 cl_abap_typedescr=>typekind_float.
              rv_ = 'number'.
            WHEN OTHERS.
              rv_ = 'string'.
          ENDCASE.
        ELSEIF lo_type->kind = cl_abap_typedescr=>kind_struct OR
               lo_type->kind = cl_abap_typedescr=>kind_table.
          rv_ = 'object'.
        ENDIF.

      CATCH cx_root.
        " Any other error - use default string
        rv_ = 'string'.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
