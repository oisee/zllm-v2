class ZCL_LLM_00_PAT_BAK definition
  public
  final
  create private .

public section.

  interfaces ZIF_LLM_00_PAT .

  methods CONSTRUCTOR
    importing
      !IV_ type STRING
      !IV_PREFIX type STRING default '{'
      !IV_POSTFIX type STRING default '}'
      !IV_NAME type STRING optional
      !IO_FILE type ref to ZIF_LLM_00_FILE optional
    preferred parameter IV_ .
  class-methods NEW
    importing
      !IV_ type STRING
      !IV_PREFIX type STRING default '{'
      !IV_POSTFIX type STRING default '}'
      !IV_NAME type STRING default 'default'
    preferred parameter IV_
    returning
      value(RO_) type ref to ZIF_LLM_00_PAT .
  class-methods NEW_FROM_FILE
    importing
      !IO_ type ref to ZIF_LLM_00_FILE
      !IV_PREFIX type STRING default '{'
      !IV_POSTFIX type STRING default '}'
      !IV_NAME type STRING optional
    preferred parameter IO_
    returning
      value(RO_) type ref to ZIF_LLM_00_PAT .
  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA: mv_        TYPE string,
          mv_prefix  TYPE string,
          mv_postfix TYPE string,
          mv_name    TYPE string.
    DATA: mo_file    TYPE REF TO zif_llm_00_file.
ENDCLASS.



CLASS ZCL_LLM_00_PAT_BAK IMPLEMENTATION.


  METHOD constructor.
    mv_        = iv_.
    mv_prefix  = iv_prefix.
    mv_postfix = iv_postfix.
    IF io_file IS BOUND.
      mo_file    = io_file.
      mv_        = io_file->get_string( ).
      mv_name    = mo_file->get_name( ).
    ELSE.
      mo_file    = zcl_llm_00_file_mock=>new(
        iv_content = iv_
        iv_path    = iv_name
      ).
    ENDIF.
    IF iv_name IS NOT INITIAL.
      mv_name = iv_name.
    ENDIF.
  ENDMETHOD.


  METHOD new.

    ro_ = NEW zcl_llm_00_pat_bak(
      iv_        = iv_
      iv_prefix  = iv_prefix
      iv_postfix = iv_postfix
      iv_name    = iv_name
    ).

  ENDMETHOD.


  METHOD new_from_file.

    ro_ = NEW zcl_llm_00_pat_bak(
      iv_        = io_->get_string( )
      iv_prefix  = iv_prefix
      iv_postfix = iv_postfix
      iv_name    = iv_name
    ).

  ENDMETHOD.


  METHOD zif_llm_00_pat~apply.
    rv_ = mv_.
* Apply variables to SUBJ
    FIELD-SYMBOLS: <fs_s> TYPE any.
    FIELD-SYMBOLS: <fs_f> TYPE any.

    IF ir_ IS NOT BOUND.
      RETURN.
    ENDIF.
    ASSIGN ir_->* TO <fs_s>.
    IF <fs_s> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    DATA: lo_td TYPE REF TO cl_abap_typedescr.
    lo_td ?= cl_abap_typedescr=>describe_by_data( <fs_s> ).
    IF lo_td->kind = cl_abap_typedescr=>kind_elem AND
      ( lo_td->type_kind = cl_abap_typedescr=>typekind_char OR
        lo_td->type_kind = cl_abap_typedescr=>typekind_clike OR
        lo_td->type_kind = cl_abap_typedescr=>typekind_csequence OR
        lo_td->type_kind = cl_abap_typedescr=>typekind_string ).

      REPLACE ALL OCCURRENCES OF |{ mv_prefix }{ to_upper( 'IN' ) }{ mv_postfix }| IN rv_ WITH <fs_s>.
      RETURN.
    ENDIF.

    DATA: lo_sd TYPE REF TO cl_abap_structdescr.

    lo_sd ?= cl_abap_structdescr=>describe_by_data( <fs_s> ).
    LOOP AT lo_sd->components REFERENCE INTO DATA(lr_field).
      IF lr_field->type_kind = 'l'.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT lr_field->name OF STRUCTURE <fs_s> TO <fs_f>.
      IF <fs_f> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.

      REPLACE ALL OCCURRENCES OF |{ mv_prefix }{ to_upper( lr_field->name ) }{ mv_postfix }| IN rv_ WITH <fs_f>.
      "REPLACE ALL OCCURRENCES OF |{ mv_prefix }{ to_lower( lr_field->name ) }{ mv_postfix }| IN rv_ WITH <fs_f>.
    ENDLOOP.

  ENDMETHOD.


  METHOD zif_llm_00_pat~get_name.
    rv_ = mv_name.
  ENDMETHOD.
ENDCLASS.
