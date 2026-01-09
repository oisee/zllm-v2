INTERFACE zif_llm_00_doc_store PUBLIC.

  CONSTANTS:
    c_scope_session TYPE string VALUE 'SESSION',
    c_scope_user    TYPE string VALUE 'USER',
    c_scope_global  TYPE string VALUE 'GLOBAL'.

  CONSTANTS:
    c_type_markdown TYPE string VALUE 'markdown',
    c_type_json     TYPE string VALUE 'json',
    c_type_abap     TYPE string VALUE 'abap',
    c_type_csv      TYPE string VALUE 'csv'.

  TYPES: BEGIN OF ts_document,
           doc_id         TYPE sysuuid_c32,
           scope          TYPE string,
           scope_id       TYPE string,
           name           TYPE string,
           doc_type       TYPE string,
           category       TYPE string,
           description    TYPE string,
           content        TYPE string,
           content_size   TYPE i,
           created_by     TYPE syuname,
           created_at     TYPE timestampl,
           updated_by     TYPE syuname,
           updated_at     TYPE timestampl,
           source_session TYPE string,
           source_doc_id  TYPE sysuuid_c32,
         END OF ts_document.
  TYPES tt_documents TYPE STANDARD TABLE OF ts_document WITH KEY doc_id.

  TYPES: BEGIN OF ts_doc_meta,
           doc_id       TYPE sysuuid_c32,
           scope        TYPE string,
           scope_id     TYPE string,
           name         TYPE string,
           doc_type     TYPE string,
           category     TYPE string,
           content_size TYPE i,
           created_by   TYPE syuname,
           created_at   TYPE timestampl,
         END OF ts_doc_meta.
  TYPES tt_doc_meta TYPE STANDARD TABLE OF ts_doc_meta WITH KEY doc_id.

  TYPES: BEGIN OF ts_filter,
           scope      TYPE string,
           scope_id   TYPE string,
           name       TYPE string,
           doc_type   TYPE string,
           category   TYPE string,
           created_by TYPE syuname,
         END OF ts_filter.

  " Document CRUD
  METHODS save
    IMPORTING is_document  TYPE ts_document
    RETURNING VALUE(rv_id) TYPE sysuuid_c32.

  METHODS load
    IMPORTING iv_doc_id  TYPE sysuuid_c32
    RETURNING VALUE(rs_) TYPE ts_document.

  METHODS delete
    IMPORTING iv_doc_id TYPE sysuuid_c32.

  METHODS exists
    IMPORTING iv_doc_id  TYPE sysuuid_c32
    RETURNING VALUE(rv_) TYPE abap_bool.

  " Listing
  METHODS list
    IMPORTING is_filter  TYPE ts_filter OPTIONAL
              iv_max     TYPE i DEFAULT 100
    RETURNING VALUE(rt_) TYPE tt_doc_meta.

  " Scoped shortcuts
  METHODS list_session_docs
    IMPORTING iv_session_id TYPE string
    RETURNING VALUE(rt_)    TYPE tt_doc_meta.

  METHODS list_user_docs
    IMPORTING iv_uname   TYPE syuname DEFAULT sy-uname
    RETURNING VALUE(rt_) TYPE tt_doc_meta.

  METHODS list_global_docs
    RETURNING VALUE(rt_) TYPE tt_doc_meta.

  " Elevation (scope promotion)
  METHODS elevate
    IMPORTING iv_doc_id       TYPE sysuuid_c32
              iv_new_scope    TYPE string
              iv_new_scope_id TYPE string OPTIONAL
    RETURNING VALUE(rv_new_id) TYPE sysuuid_c32.

  METHODS copy_to_scope
    IMPORTING iv_doc_id       TYPE sysuuid_c32
              iv_new_scope    TYPE string
              iv_new_name     TYPE string OPTIONAL
    RETURNING VALUE(rv_new_id) TYPE sysuuid_c32.

ENDINTERFACE.
