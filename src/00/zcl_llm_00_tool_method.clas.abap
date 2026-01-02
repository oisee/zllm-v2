CLASS zcl_llm_00_tool_method DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_tool.
    ALIASES get_name FOR zif_llm_00_tool~get_name.
    ALIASES get_description FOR zif_llm_00_tool~get_description.
    ALIASES get_definition FOR zif_llm_00_tool~get_definition.
    ALIASES get_json_schema FOR zif_llm_00_tool~get_json_schema.
    ALIASES invoke FOR zif_llm_00_tool~invoke.
    ALIASES set_trace FOR zif_llm_00_tool~set_trace.

    CLASS-METHODS new
      IMPORTING iv_class   TYPE seoclsname
                iv_method  TYPE seocpdname
                iv_desc    TYPE string OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_method
      RAISING   zcx_s.

    METHODS constructor
      IMPORTING iv_class  TYPE seoclsname
                iv_method TYPE seocpdname
                iv_desc   TYPE string OPTIONAL
      RAISING   zcx_s.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ts_method_param,
        name      TYPE string,
        type_name TYPE string,
        kind      TYPE abap_parmkind,
        optional  TYPE abap_bool,
      END OF ts_method_param,
      tt_method_params TYPE STANDARD TABLE OF ts_method_param WITH EMPTY KEY.

    DATA mv_class       TYPE seoclsname.
    DATA mv_method      TYPE seocpdname.
    DATA mv_tool_name   TYPE string.
    DATA mv_description TYPE string.
    DATA mt_params      TYPE tt_method_params.
    DATA mo_trace       TYPE REF TO zif_llm_00_trace.

    METHODS read_method_metadata RAISING zcx_s.
    METHODS build_tool_params RETURNING VALUE(rt_) TYPE zif_llm_00_tool~tt_tool_params.
    METHODS abap_type_to_json_type IMPORTING iv_type TYPE string RETURNING VALUE(rv_) TYPE string.
    METHODS sanitize_name IMPORTING iv_ TYPE clike RETURNING VALUE(rv_) TYPE string.

ENDCLASS.


CLASS zcl_llm_00_tool_method IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #( iv_class = iv_class iv_method = iv_method iv_desc = iv_desc ).
  ENDMETHOD.

  METHOD constructor.
    mv_class  = iv_class.
    mv_method = iv_method.
    mv_tool_name = sanitize_name( |{ iv_class }_{ iv_method }| ).
    mv_description = iv_desc.
    read_method_metadata( ).
  ENDMETHOD.

  METHOD sanitize_name.
    rv_ = iv_.
    REPLACE ALL OCCURRENCES OF '/' IN rv_ WITH '_'.
    REPLACE ALL OCCURRENCES OF '=' IN rv_ WITH '_'.
    SHIFT rv_ LEFT DELETING LEADING '_'.
    SHIFT rv_ RIGHT DELETING TRAILING '_'.
    CONDENSE rv_.
    IF strlen( rv_ ) > 128.
      rv_ = rv_(128).
    ENDIF.
  ENDMETHOD.

  METHOD read_method_metadata.
    DATA lo_class TYPE REF TO cl_abap_classdescr.

    TRY.
        DATA(lo_type) = cl_abap_typedescr=>describe_by_name( mv_class ).
        IF lo_type->kind <> cl_abap_typedescr=>kind_class.
          zcx_s=>raise( |{ mv_class } is not a class| ).
        ENDIF.
        lo_class ?= lo_type.

        READ TABLE lo_class->methods INTO DATA(ls_method) WITH KEY name = mv_method.
        IF sy-subrc <> 0.
          zcx_s=>raise( |Method { mv_method } not found in class { mv_class }| ).
        ENDIF.

        IF ls_method-is_class IS INITIAL.
          zcx_s=>raise( |Method { mv_method } is not static| ).
        ENDIF.

        IF mv_description IS INITIAL.
          mv_description = |{ mv_class }=>{ mv_method }|.
        ENDIF.

        " Get method parameters from the method descriptor
        LOOP AT ls_method-parameters INTO DATA(ls_param).
          DATA lv_type_name TYPE string.
          TRY.
              DATA(lo_param_type) = lo_class->get_method_parameter_type(
                p_method_name    = mv_method
                p_parameter_name = ls_param-name ).
              lv_type_name = lo_param_type->absolute_name.
              REPLACE '\TYPE=' IN lv_type_name WITH ''.
            CATCH cx_root.
              lv_type_name = 'STRING'.
          ENDTRY.

          APPEND VALUE ts_method_param(
            name      = ls_param-name
            type_name = lv_type_name
            kind      = ls_param-parm_kind
            optional  = ls_param-is_optional
          ) TO mt_params.
        ENDLOOP.

      CATCH cx_root INTO DATA(lx_err).
        zcx_s=>raise( |Failed to read method metadata: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_name.
    rv_ = mv_tool_name.
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_description.
    rv_ = mv_description.
  ENDMETHOD.

  METHOD zif_llm_00_tool~get_definition.
    rs_-name        = mv_tool_name.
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
    DATA lt_ptab  TYPE abap_parmbind_tab.

    GET TIME STAMP FIELD lv_start.
    rs_-call_id = iv_call_id.

    IF mo_trace IS BOUND.
      mo_trace->tool_call(
        iv_tool_name = |{ mv_class }=>{ mv_method }|
        iv_arguments = iv_arguments
        iv_call_id   = iv_call_id ).
    ENDIF.

    TRY.
        DATA lr_args TYPE REF TO data.
        lr_args = zcl_llm_00_json=>js_to_dref( iv_arguments ).
        ASSIGN lr_args->* TO FIELD-SYMBOL(<fs_args>).

        LOOP AT mt_params INTO DATA(ls_param).
          DATA lr_data TYPE REF TO data.

          TRY.
              IF ls_param-type_name IS NOT INITIAL.
                CREATE DATA lr_data TYPE (ls_param-type_name).
              ELSE.
                CREATE DATA lr_data TYPE string.
              ENDIF.
            CATCH cx_sy_create_data_error.
              CREATE DATA lr_data TYPE string.
          ENDTRY.

          ASSIGN lr_data->* TO FIELD-SYMBOL(<fs_val>).

          IF ls_param-kind = cl_abap_objectdescr=>importing.
            ASSIGN COMPONENT to_upper( ls_param-name ) OF STRUCTURE <fs_args> TO FIELD-SYMBOL(<fs_json_val>).
            IF sy-subrc = 0 AND <fs_json_val> IS ASSIGNED.
              DATA(lo_ptype) = cl_abap_typedescr=>describe_by_data( <fs_json_val> ).
              IF lo_ptype->type_kind = cl_abap_typedescr=>typekind_dref.
                ASSIGN <fs_json_val>->* TO FIELD-SYMBOL(<fs_deref>).
                IF sy-subrc = 0.
                  <fs_val> = <fs_deref>.
                ENDIF.
              ELSE.
                <fs_val> = <fs_json_val>.
              ENDIF.
            ENDIF.
          ENDIF.

          DATA lv_kind TYPE abap_parmkind.
          CASE ls_param-kind.
            WHEN cl_abap_objectdescr=>importing. lv_kind = cl_abap_objectdescr=>exporting.
            WHEN cl_abap_objectdescr=>exporting. lv_kind = cl_abap_objectdescr=>importing.
            WHEN cl_abap_objectdescr=>changing.  lv_kind = cl_abap_objectdescr=>changing.
            WHEN cl_abap_objectdescr=>returning. lv_kind = cl_abap_objectdescr=>receiving.
            WHEN OTHERS. CONTINUE.
          ENDCASE.

          INSERT VALUE abap_parmbind(
            name  = ls_param-name
            kind  = lv_kind
            value = lr_data
          ) INTO TABLE lt_ptab.
        ENDLOOP.

        CALL METHOD (mv_class)=>(mv_method) PARAMETER-TABLE lt_ptab.

        DATA lt_result TYPE string_table.
        LOOP AT lt_ptab INTO DATA(ls_ptab)
          WHERE kind = cl_abap_objectdescr=>importing
             OR kind = cl_abap_objectdescr=>receiving.
          ASSIGN ls_ptab-value->* TO FIELD-SYMBOL(<fs_res>).
          APPEND '"' && ls_ptab-name && '":' && zcl_llm_00_json=>to_json( <fs_res> ) TO lt_result.
        ENDLOOP.

        rs_-success = abap_true.
        IF lt_result IS NOT INITIAL.
          rs_-output = '{' && concat_lines_of( table = lt_result sep = ',' ) && '}'.
        ELSE.
          rs_-output = '{"status":"completed"}'.
        ENDIF.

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
    LOOP AT mt_params INTO DATA(ls_param) WHERE kind = cl_abap_objectdescr=>importing.
      APPEND VALUE zif_llm_00_tool~ts_tool_param(
        name        = to_lower( ls_param-name )
        type        = abap_type_to_json_type( ls_param-type_name )
        description = ls_param-name
        required    = xsdbool( ls_param-optional = abap_false )
      ) TO rt_.
    ENDLOOP.
  ENDMETHOD.

  METHOD abap_type_to_json_type.
    DATA lo_type TYPE REF TO cl_abap_typedescr.
    DATA lo_elem TYPE REF TO cl_abap_elemdescr.

    rv_ = 'string'.

    IF iv_type IS INITIAL.
      RETURN.
    ENDIF.

    TRY.
        cl_abap_typedescr=>describe_by_name(
          EXPORTING p_name      = iv_type
          RECEIVING p_descr_ref = lo_type
          EXCEPTIONS type_not_found = 1 OTHERS = 2 ).

        IF sy-subrc <> 0.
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
        rv_ = 'string'.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
