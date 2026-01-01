INTERFACE zif_llm_00_yaac_ae
  PUBLIC .

  TYPES:
*    BEGIN OF ts_ctx_type,
*      type TYPE string,
*      case TYPE string,
*    END OF ts_ctx_type .

    BEGIN OF ts_ctx_type_i,
      include            TYPE progname,
      object             TYPE trobjtype,
      obj_name           TYPE trobj_name,
      enclosing_obj_name TYPE trobj_name,
      enclosing_object   TYPE trobjtype,
    END OF ts_ctx_type_i .
  TYPES:
    BEGIN OF ts_ctx_type,
      m TYPE ts_ctx_type_i,
      i TYPE ts_ctx_type_i,
    END OF ts_ctx_type .
  TYPES:
    BEGIN OF t_user_settings,
      keywords_lower_case   TYPE abap_bool,
      identifier_lower_case TYPE abap_bool,
      func_default_actparam TYPE abap_bool,
      func_without_others   TYPE abap_bool,
      meth_default_actparam TYPE abap_bool,
      meth_without_others   TYPE abap_bool,
      meth_with_try         TYPE abap_bool,
      meth_func_call        TYPE abap_bool,
      with_descr            TYPE abap_bool,
      line_size             TYPE i,
    END   OF t_user_settings .
  TYPES:
    completion_results TYPE STANDARD TABLE OF scc_completion WITH DEFAULT KEY .
  TYPES:
    BEGIN OF ts_completion_value,
      kind       TYPE scc_kind,
      identifier TYPE scc_identifier,
      valuetext  TYPE scc_valueliteral,
    END   OF ts_completion_value .
  TYPES:
    tt_completion_value TYPE SORTED TABLE OF ts_completion_value
                                WITH UNIQUE KEY kind identifier .
  TYPES:
    BEGIN OF ts_ctx,
      ypos                TYPE i,
      xpos                TYPE i,
      beg_ypos            TYPE i,
      beg_xpos            TYPE i,
      sourceline          TYPE string,
      includename         TYPE syrepid,
      mainprogname        TYPE syrepid,
      real_ypos           TYPE i,
      real_xpos           TYPE i,
      real_beg_xpos       TYPE i,
      dialog_allowed      TYPE sap_bool,
      with_f4search_items TYPE sap_bool,
      incl_source         TYPE sourcetable,
      compl_result        TYPE completion_results,
      compl_values        TYPE tt_completion_value,
    END OF ts_ctx .
  TYPES:
    BEGIN OF ts_cursor,
      index            TYPE i,
      offset           TYPE i,
      new_index        TYPE i,
      new_offset       TYPE i,
      field_command(1),
      field_linecom(1),
      field_usercom(1),
      state(1),           " Status
      in_line(1),         " Status Cursor in Line or Linecom
      in_field(1),        " Status Cursor in Command Line
      else(1),            " Status Cursor elsewhere
      field(30),
      popup(30),
      step             TYPE i,
      line             TYPE swbse_max_line,
      keyword(73),
      keyword_pos      TYPE i,
      keyword_len      TYPE i,
    END OF ts_cursor .
  TYPES ty_keyword TYPE tse05-keyword .
  TYPES tt_buffer TYPE rswsourcet .
  TYPES tr_buffer TYPE REF TO rswsourcet .

*    ER_SRC TYPE rswsourcet
*    ES_CUR TYPE zcl_oai_01_provider=>ts_cursor
*    ES_KEY TYPE smodi_log_key
*    EV_1   TYPE trdir-name
*    EV_2   TYPE trdir-name
*    EV_3   TYPE pgmid
*    EV_4   TYPE trobjtype
*    EV_5   TYPE trobj_name
  METHODS completion
    IMPORTING
      VALUE(ypos)          TYPE i
      VALUE(xpos)          TYPE i
      VALUE(beg_ypos)      TYPE i
      VALUE(beg_xpos)      TYPE i
      !sourceline          TYPE string
      !includename         TYPE syrepid
      !mainprogname        TYPE syrepid OPTIONAL
      !real_ypos           TYPE i DEFAULT -1
      !real_xpos           TYPE i DEFAULT -1
      !real_beg_xpos       TYPE i DEFAULT -1
      !dialog_allowed      TYPE abap_bool DEFAULT abap_false
      !with_f4search_items TYPE abap_bool DEFAULT abap_true
    CHANGING
      !incl_source         TYPE sourcetable OPTIONAL
      !compl_result        TYPE completion_results OPTIONAL
      !compl_values        TYPE tt_completion_value OPTIONAL
    EXCEPTIONS
      skip .
  METHODS quickinfo
    IMPORTING
      VALUE(kind)       TYPE i
      VALUE(identifier) TYPE string
    EXPORTING
      !help_text        TYPE string
      !success          TYPE abap_bool .
  METHODS insertion
    IMPORTING
      VALUE(kind)       TYPE i
      VALUE(identifier) TYPE string
      VALUE(pattern)    TYPE abap_bool DEFAULT abap_false
      !settings         TYPE t_user_settings
      !dialog_allowed   TYPE abap_bool DEFAULT abap_false
    EXPORTING
      !compl_text       TYPE rswsourcet
      VALUE(beg_xpos)   TYPE i
      VALUE(success)    TYPE abap_bool .
ENDINTERFACE.
