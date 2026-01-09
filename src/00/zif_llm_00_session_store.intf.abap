INTERFACE zif_llm_00_session_store PUBLIC.

  TYPES: BEGIN OF ts_session_meta,
           session_id     TYPE string,
           uname          TYPE syuname,
           question       TYPE string,
           status         TYPE string,
           packages       TYPE string,
           tool_calls     TYPE i,
           findings_cnt   TYPE i,
           artifacts_cnt  TYPE i,
           hyper_runs_cnt TYPE i,
           created_at     TYPE timestampl,
           updated_at     TYPE timestampl,
         END OF ts_session_meta.
  TYPES tt_session_meta TYPE STANDARD TABLE OF ts_session_meta WITH KEY session_id.

  TYPES: BEGIN OF ts_filter,
           uname     TYPE syuname,
           status    TYPE string,
           package   TYPE string,
           date_from TYPE datum,
           date_to   TYPE datum,
           question  TYPE string,
         END OF ts_filter.

  " Session CRUD
  METHODS save
    IMPORTING io_session TYPE REF TO zif_llm_00_session.

  METHODS load
    IMPORTING iv_session_id TYPE string
    RETURNING VALUE(ro_)    TYPE REF TO zif_llm_00_session.

  METHODS delete
    IMPORTING iv_session_id TYPE string.

  METHODS exists
    IMPORTING iv_session_id TYPE string
    RETURNING VALUE(rv_)    TYPE abap_bool.

  " Fast listing (uses metadata)
  METHODS list
    IMPORTING is_filter  TYPE ts_filter OPTIONAL
              iv_max     TYPE i DEFAULT 100
              iv_offset  TYPE i DEFAULT 0
    RETURNING VALUE(rt_) TYPE tt_session_meta.

  METHODS count
    IMPORTING is_filter  TYPE ts_filter OPTIONAL
    RETURNING VALUE(rv_) TYPE i.

  " Cleanup
  METHODS cleanup_old
    IMPORTING iv_days_old   TYPE i DEFAULT 90
    RETURNING VALUE(rv_cnt) TYPE i.

ENDINTERFACE.
