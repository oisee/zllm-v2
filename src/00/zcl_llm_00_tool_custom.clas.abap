CLASS zcl_llm_00_tool_custom DEFINITION
  PUBLIC ABSTRACT CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_tool.

  PROTECTED SECTION.
    " === User implements these (simple!) ===
    METHODS get_name
      ABSTRACT
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_description
      ABSTRACT
      RETURNING VALUE(rv_) TYPE string.

    METHODS define_params
      ABSTRACT.

    METHODS execute
      ABSTRACT
      RETURNING VALUE(rv_) TYPE string.

    " === Helpers provided by base class ===

    " Parameter definition
    METHODS add_param
      IMPORTING iv_name     TYPE string
                iv_type     TYPE string DEFAULT 'string'
                iv_desc     TYPE string OPTIONAL
                iv_required TYPE abap_bool DEFAULT abap_true
                iv_enum     TYPE string OPTIONAL.

    " Argument access
    METHODS get_arg
      IMPORTING iv_name    TYPE string
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_arg_int
      IMPORTING iv_name    TYPE string
      RETURNING VALUE(rv_) TYPE i.

    METHODS get_arg_bool
      IMPORTING iv_name    TYPE string
      RETURNING VALUE(rv_) TYPE abap_bool.

    METHODS get_arg_number
      IMPORTING iv_name    TYPE string
      RETURNING VALUE(rv_) TYPE decfloat34.

    METHODS has_arg
      IMPORTING iv_name    TYPE string
      RETURNING VALUE(rv_) TYPE abap_bool.

    " Error helpers
    METHODS fail
      IMPORTING iv_msg TYPE string.

    METHODS ok
      IMPORTING iv_msg TYPE string OPTIONAL.

  PRIVATE SECTION.
    DATA mt_params      TYPE zif_llm_00_tool=>tt_tool_params.
    DATA mo_args        TYPE REF TO data.
    DATA mo_trace       TYPE REF TO zif_llm_00_trace.
    DATA mv_error       TYPE string.
    DATA mv_has_error   TYPE abap_bool.
    DATA mv_initialized TYPE abap_bool.

    METHODS ensure_initialized.

    CLASS-METHODS escape_json
      IMPORTING iv_        TYPE string
      RETURNING VALUE(rv_) TYPE string.

ENDCLASS.



CLASS zcl_llm_00_tool_custom IMPLEMENTATION.

  METHOD escape_json.
    " Simple JSON string escaping
    rv_ = iv_.
    REPLACE ALL OCCURRENCES OF '\' IN rv_ WITH '\\'.
    REPLACE ALL OCCURRENCES OF '"' IN rv_ WITH '\"'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>cr_lf IN rv_ WITH '\n'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN rv_ WITH '\n'.
    REPLACE ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN rv_ WITH '\t'.
  ENDMETHOD.

  METHOD ensure_initialized.
    IF mv_initialized = abap_false.
      CLEAR mt_params.
      define_params( ).
      mv_initialized = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_name.
    rv_ = get_name( ).
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_description.
    rv_ = get_description( ).
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_definition.
    ensure_initialized( ).
    rs_-name        = get_name( ).
    rs_-description = get_description( ).
    rs_-parameters  = mt_params.
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_json_schema.
    ensure_initialized( ).

    " Build properties JSON
    DATA lv_props TYPE string.
    DATA lt_required TYPE string_table.

    LOOP AT mt_params INTO DATA(ls_param).
      IF lv_props IS NOT INITIAL.
        lv_props = lv_props && `,`.
      ENDIF.

      DATA lv_prop TYPE string.
      lv_prop = `"` && ls_param-name && `":{"type":"` && ls_param-type && `"`.

      IF ls_param-description IS NOT INITIAL.
        lv_prop = lv_prop && `,"description":"` &&
                  escape_json( ls_param-description ) && `"`.
      ENDIF.

      IF ls_param-enum IS NOT INITIAL.
        lv_prop = lv_prop && `,"enum":` && ls_param-enum.
      ENDIF.

      lv_prop = lv_prop && `}`.
      lv_props = lv_props && lv_prop.

      IF ls_param-required = abap_true.
        APPEND ls_param-name TO lt_required.
      ENDIF.
    ENDLOOP.

    " Build required array
    DATA lv_required TYPE string.
    LOOP AT lt_required INTO DATA(lv_req).
      IF lv_required IS NOT INITIAL.
        lv_required = lv_required && `,`.
      ENDIF.
      lv_required = lv_required && `"` && lv_req && `"`.
    ENDLOOP.

    rv_ = `{"type":"object","properties":{` && lv_props && `}`.
    IF lv_required IS NOT INITIAL.
      rv_ = rv_ && `,"required":[` && lv_required && `]`.
    ENDIF.
    rv_ = rv_ && `}`.
  ENDMETHOD.

  METHOD zif_llm_00_tool~invoke.
    DATA lv_start TYPE timestampl.
    GET TIME STAMP FIELD lv_start.

    " Reset state
    CLEAR: mv_error, mv_has_error.

    " Trace tool call
    IF mo_trace IS BOUND.
      mo_trace->tool_call(
        iv_tool_name = get_name( )
        iv_arguments = iv_arguments
        iv_call_id   = iv_call_id
      ).
    ENDIF.

    " Parse arguments JSON
    TRY.
        mo_args = zcl_llm_00_json=>js_to_dref( iv_arguments ).
      CATCH cx_root INTO DATA(lx_parse).
        rs_-call_id = iv_call_id.
        rs_-success = abap_false.
        rs_-error   = |JSON parse error: { lx_parse->get_text( ) }|.
        RETURN.
    ENDTRY.

    " Execute user implementation
    TRY.
        DATA(lv_result) = execute( ).

        IF mv_has_error = abap_true.
          rs_-success = abap_false.
          rs_-error   = mv_error.
        ELSE.
          rs_-success = abap_true.
          rs_-output  = lv_result.
        ENDIF.

      CATCH cx_root INTO DATA(lx_exec).
        rs_-success = abap_false.
        rs_-error   = lx_exec->get_text( ).
    ENDTRY.

    rs_-call_id = iv_call_id.

    " Calculate duration
    DATA lv_end TYPE timestampl.
    GET TIME STAMP FIELD lv_end.
    rs_-duration = cl_abap_tstmp=>subtract(
      tstmp1 = lv_end
      tstmp2 = lv_start
    ) * 1000.

    " Trace result
    IF mo_trace IS BOUND.
      mo_trace->tool_result(
        iv_call_id  = iv_call_id
        iv_success  = rs_-success
        iv_result   = COND #( WHEN rs_-success = abap_true THEN rs_-output ELSE rs_-error )
        iv_duration = rs_-duration
      ).
    ENDIF.
  ENDMETHOD.

  METHOD zif_llm_00_tool~set_trace.
    mo_trace = io_.
  ENDMETHOD.

  METHOD add_param.
    APPEND VALUE #(
      name        = iv_name
      type        = iv_type
      description = iv_desc
      required    = iv_required
      enum        = iv_enum
    ) TO mt_params.
  ENDMETHOD.

  METHOD get_arg.
    CHECK mo_args IS BOUND.

    ASSIGN mo_args->* TO FIELD-SYMBOL(<fs_args>).
    CHECK sy-subrc = 0.

    ASSIGN COMPONENT iv_name OF STRUCTURE <fs_args> TO FIELD-SYMBOL(<fs_val>).
    IF sy-subrc = 0.
      " Handle reference types (from JSON parser)
      DATA(lo_type) = cl_abap_typedescr=>describe_by_data( <fs_val> ).

      IF lo_type->type_kind = cl_abap_typedescr=>typekind_dref.
        " Dereference and check inner type
        ASSIGN <fs_val>->* TO FIELD-SYMBOL(<fs_deref>).
        IF sy-subrc = 0.
          DATA(lo_inner) = cl_abap_typedescr=>describe_by_data( <fs_deref> ).
          IF lo_inner->type_kind = cl_abap_typedescr=>typekind_table.
            " Table/array - serialize back to JSON
            rv_ = zcl_llm_00_json=>to_json( <fs_deref> ).
          ELSEIF lo_inner->type_kind = cl_abap_typedescr=>typekind_struct1 OR
                 lo_inner->type_kind = cl_abap_typedescr=>typekind_struct2.
            " Nested object - serialize to JSON
            rv_ = zcl_llm_00_json=>to_json( <fs_deref> ).
          ELSE.
            " Scalar value
            rv_ = <fs_deref>.
          ENDIF.
        ENDIF.
      ELSEIF lo_type->type_kind = cl_abap_typedescr=>typekind_table.
        " Direct table - serialize to JSON
        rv_ = zcl_llm_00_json=>to_json( <fs_val> ).
      ELSEIF lo_type->type_kind = cl_abap_typedescr=>typekind_struct1 OR
             lo_type->type_kind = cl_abap_typedescr=>typekind_struct2.
        " Direct structure - serialize to JSON
        rv_ = zcl_llm_00_json=>to_json( <fs_val> ).
      ELSE.
        " Scalar value
        rv_ = <fs_val>.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD get_arg_int.
    DATA(lv_str) = get_arg( iv_name ).
    IF lv_str IS NOT INITIAL.
      rv_ = lv_str.
    ENDIF.
  ENDMETHOD.

  METHOD get_arg_bool.
    DATA(lv_str) = to_lower( get_arg( iv_name ) ).
    rv_ = xsdbool( lv_str = 'true' OR lv_str = '1' OR lv_str = 'x' ).
  ENDMETHOD.

  METHOD get_arg_number.
    DATA(lv_str) = get_arg( iv_name ).
    IF lv_str IS NOT INITIAL.
      rv_ = lv_str.
    ENDIF.
  ENDMETHOD.

  METHOD has_arg.
    CHECK mo_args IS BOUND.

    ASSIGN mo_args->* TO FIELD-SYMBOL(<fs_args>).
    CHECK sy-subrc = 0.

    ASSIGN COMPONENT iv_name OF STRUCTURE <fs_args> TO FIELD-SYMBOL(<fs_val>).
    rv_ = xsdbool( sy-subrc = 0 AND <fs_val> IS NOT INITIAL ).
  ENDMETHOD.

  METHOD fail.
    mv_error     = iv_msg.
    mv_has_error = abap_true.
  ENDMETHOD.

  METHOD ok.
    mv_has_error = abap_false.
    CLEAR mv_error.
  ENDMETHOD.

ENDCLASS.
