CLASS zcl_llm_00_tool_registry DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES tt_tools TYPE STANDARD TABLE OF REF TO zif_llm_00_tool WITH EMPTY KEY.
    TYPES ts_tool_result TYPE zif_llm_00_tool=>ts_tool_result.
    TYPES ts_tool_call   TYPE zif_llm_00_tool=>ts_tool_call.

    CLASS-METHODS new
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    METHODS register
      IMPORTING io_        TYPE REF TO zif_llm_00_tool
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    METHODS register_fm
      IMPORTING iv_fm      TYPE tfdir-funcname
                iv_desc    TYPE string OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    METHODS register_method
      IMPORTING iv_class   TYPE seoclsname
                iv_method  TYPE seocpdname
                iv_desc    TYPE string OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    METHODS get_tool
      IMPORTING iv_name    TYPE string
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_tool.

    METHODS get_tools
      RETURNING VALUE(rt_) TYPE tt_tools.

    METHODS get_tool_names
      RETURNING VALUE(rt_) TYPE string_table.

    METHODS get_tools_json
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_tools_json_claude
      RETURNING VALUE(rv_) TYPE string.

    METHODS get_tools_json_openai
      RETURNING VALUE(rv_) TYPE string.

    METHODS invoke
      IMPORTING iv_name      TYPE string
                iv_arguments TYPE string
                iv_call_id   TYPE string OPTIONAL
      RETURNING VALUE(rs_)   TYPE ts_tool_result.

    METHODS invoke_call
      IMPORTING is_call    TYPE ts_tool_call
      RETURNING VALUE(rs_) TYPE ts_tool_result.

    METHODS set_trace
      IMPORTING io_ TYPE REF TO zif_llm_00_trace.

    METHODS count
      RETURNING VALUE(rv_) TYPE i.

  PRIVATE SECTION.
    DATA mt_tools TYPE HASHED TABLE OF REF TO zif_llm_00_tool WITH UNIQUE KEY table_line.
    DATA mo_trace TYPE REF TO zif_llm_00_trace.

ENDCLASS.


CLASS zcl_llm_00_tool_registry IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #( ).
  ENDMETHOD.

  METHOD register.
    IF io_ IS BOUND.
      IF mo_trace IS BOUND.
        io_->set_trace( mo_trace ).
      ENDIF.
      INSERT io_ INTO TABLE mt_tools.
    ENDIF.
    ro_ = me.
  ENDMETHOD.

  METHOD register_fm.
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_fm=>new( iv_fm = iv_fm iv_desc = iv_desc ).
        register( lo_tool ).
      CATCH cx_root.
    ENDTRY.
    ro_ = me.
  ENDMETHOD.

  METHOD register_method.
    TRY.
        DATA(lo_tool) = zcl_llm_00_tool_method=>new( iv_class = iv_class iv_method = iv_method iv_desc = iv_desc ).
        register( lo_tool ).
      CATCH cx_root.
    ENDTRY.
    ro_ = me.
  ENDMETHOD.

  METHOD get_tool.
    DATA(lv_name_upper) = to_upper( iv_name ).
    LOOP AT mt_tools INTO DATA(lo_tool).
      IF to_upper( lo_tool->get_name( ) ) = lv_name_upper.
        ro_ = lo_tool.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_tools.
    LOOP AT mt_tools INTO DATA(lo_tool).
      APPEND lo_tool TO rt_.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_tool_names.
    LOOP AT mt_tools INTO DATA(lo_tool).
      APPEND lo_tool->get_name( ) TO rt_.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_tools_json.
    DATA lt_defs TYPE STANDARD TABLE OF zif_llm_00_tool=>ts_tool_def WITH EMPTY KEY.
    LOOP AT mt_tools INTO DATA(lo_tool).
      APPEND lo_tool->get_definition( ) TO lt_defs.
    ENDLOOP.
    rv_ = zcl_llm_00_json=>to_json( lt_defs ).
  ENDMETHOD.

  METHOD get_tools_json_claude.
    DATA lt_tools TYPE string_table.
    LOOP AT mt_tools INTO DATA(lo_tool).
      DATA(ls_def) = lo_tool->get_definition( ).
      DATA lt_props TYPE string_table.
      DATA lt_req   TYPE string_table.
      CLEAR: lt_props, lt_req.

      LOOP AT ls_def-parameters INTO DATA(ls_param).
        " Escape description properly for JSON
        DATA(lv_param_desc) = zcl_llm_00_json=>to_json( ls_param-description ).
        APPEND `"` && ls_param-name && `":{"type":"` && ls_param-type && `","description":` && lv_param_desc && `}` TO lt_props.
        IF ls_param-required = abap_true.
          APPEND `"` && ls_param-name && `"` TO lt_req.
        ENDIF.
      ENDLOOP.

      DATA(lv_props) = concat_lines_of( table = lt_props sep = `,` ).
      DATA(lv_req)   = concat_lines_of( table = lt_req sep = `,` ).

      " Escape tool description properly for JSON
      DATA(lv_tool_desc) = zcl_llm_00_json=>to_json( ls_def-description ).
      DATA(lv_tool) = `{"name":"` && ls_def-name && `","description":` && lv_tool_desc &&
                      `,"input_schema":{"type":"object","properties":{` && lv_props && `},"required":[` && lv_req && `]}}`.
      APPEND lv_tool TO lt_tools.
    ENDLOOP.
    rv_ = `[` && concat_lines_of( table = lt_tools sep = `,` ) && `]`.
  ENDMETHOD.

  METHOD get_tools_json_openai.
    DATA lt_tools TYPE string_table.
    LOOP AT mt_tools INTO DATA(lo_tool).
      DATA(ls_def) = lo_tool->get_definition( ).
      DATA lt_props TYPE string_table.
      DATA lt_req   TYPE string_table.
      CLEAR: lt_props, lt_req.

      LOOP AT ls_def-parameters INTO DATA(ls_param).
        " Escape description properly for JSON
        DATA(lv_param_desc) = zcl_llm_00_json=>to_json( ls_param-description ).
        APPEND `"` && ls_param-name && `":{"type":"` && ls_param-type && `","description":` && lv_param_desc && `}` TO lt_props.
        IF ls_param-required = abap_true.
          APPEND `"` && ls_param-name && `"` TO lt_req.
        ENDIF.
      ENDLOOP.

      DATA(lv_props) = concat_lines_of( table = lt_props sep = `,` ).
      DATA(lv_req)   = concat_lines_of( table = lt_req sep = `,` ).

      " Escape tool description properly for JSON
      DATA(lv_tool_desc) = zcl_llm_00_json=>to_json( ls_def-description ).
      DATA(lv_tool) = `{"type":"function","function":{"name":"` && ls_def-name && `","description":` && lv_tool_desc &&
                      `,"parameters":{"type":"object","properties":{` && lv_props && `},"required":[` && lv_req && `]}}}`.
      APPEND lv_tool TO lt_tools.
    ENDLOOP.
    rv_ = `[` && concat_lines_of( table = lt_tools sep = `,` ) && `]`.
  ENDMETHOD.

  METHOD invoke.
    DATA(lo_tool) = get_tool( iv_name ).
    IF lo_tool IS NOT BOUND.
      rs_-call_id = iv_call_id.
      rs_-success = abap_false.
      rs_-error   = `Tool not found: ` && iv_name.
      RETURN.
    ENDIF.
    rs_ = lo_tool->invoke( iv_arguments = iv_arguments iv_call_id = iv_call_id ).
  ENDMETHOD.

  METHOD invoke_call.
    rs_ = invoke( iv_name = is_call-name iv_arguments = is_call-arguments iv_call_id = is_call-id ).
  ENDMETHOD.

  METHOD set_trace.
    mo_trace = io_.
    LOOP AT mt_tools INTO DATA(lo_tool).
      lo_tool->set_trace( io_ ).
    ENDLOOP.
  ENDMETHOD.

  METHOD count.
    rv_ = lines( mt_tools ).
  ENDMETHOD.

ENDCLASS.
