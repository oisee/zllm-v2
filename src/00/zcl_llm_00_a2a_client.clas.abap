CLASS zcl_llm_00_a2a_client DEFINITION
  PUBLIC
  CREATE PRIVATE.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_connection,
        base_url TYPE string,
        username TYPE string,
        password TYPE string,
        timeout  TYPE i,
      END OF ty_connection.

    "! Create client instance
    CLASS-METHODS new
      IMPORTING is_connection    TYPE ty_connection
      RETURNING VALUE(ro_client) TYPE REF TO zcl_llm_00_a2a_client.

    "! Get agent card from remote A2A server
    METHODS get_agent_card
      RETURNING VALUE(rs_card) TYPE zif_llm_00_a2a=>ts_agent_card
      RAISING   cx_static_check.

    "! Create a new task on remote agent
    METHODS create_task
      IMPORTING iv_message     TYPE string
                iv_session_id  TYPE string OPTIONAL
      RETURNING VALUE(rs_task) TYPE zif_llm_00_a2a=>ts_task
      RAISING   cx_static_check.

    "! Get task status
    METHODS get_task
      IMPORTING iv_task_id     TYPE string
      RETURNING VALUE(rs_task) TYPE zif_llm_00_a2a=>ts_task
      RAISING   cx_static_check.

    "! Send message to existing task
    METHODS send_message
      IMPORTING iv_task_id     TYPE string
                iv_message     TYPE string
      RETURNING VALUE(rs_task) TYPE zif_llm_00_a2a=>ts_task
      RAISING   cx_static_check.

    "! Cancel a task
    METHODS cancel_task
      IMPORTING iv_task_id     TYPE string
      RETURNING VALUE(rs_task) TYPE zif_llm_00_a2a=>ts_task
      RAISING   cx_static_check.

    "! Generic JSON-RPC call
    METHODS rpc_call
      IMPORTING iv_method        TYPE string
                iv_params        TYPE string OPTIONAL
      RETURNING VALUE(rv_result) TYPE string
      RAISING   cx_static_check.

    "! Get last HTTP status code
    METHODS get_last_status
      RETURNING VALUE(rv_status) TYPE i.

    "! Get last error message
    METHODS get_last_error
      RETURNING VALUE(rv_error) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.
    TYPES:
      " JSON-friendly task structure for parsing
      BEGIN OF ty_task_json,
        id         TYPE string,
        session_id TYPE string,
        BEGIN OF status,
          state     TYPE string,
          message   TYPE string,
          timestamp TYPE string,
        END OF status,
        artifacts TYPE zif_llm_00_a2a=>tt_artifacts,
        messages  TYPE zif_llm_00_a2a=>tt_messages,
        metadata  TYPE string,
      END OF ty_task_json.

    DATA ms_connection TYPE ty_connection.
    DATA mv_last_status TYPE i.
    DATA mv_last_error TYPE string.

    METHODS http_get
      IMPORTING iv_path            TYPE string
      RETURNING VALUE(rv_response) TYPE string
      RAISING   cx_static_check.

    METHODS http_post
      IMPORTING iv_path            TYPE string
                iv_body            TYPE string
      RETURNING VALUE(rv_response) TYPE string
      RAISING   cx_static_check.

    METHODS convert_task
      IMPORTING is_json        TYPE ty_task_json
      RETURNING VALUE(rs_task) TYPE zif_llm_00_a2a=>ts_task.

ENDCLASS.


CLASS zcl_llm_00_a2a_client IMPLEMENTATION.

  METHOD new.
    ro_client = NEW #( ).
    ro_client->ms_connection = is_connection.
    IF ro_client->ms_connection-timeout <= 0.
      ro_client->ms_connection-timeout = 60.
    ENDIF.
  ENDMETHOD.


  METHOD http_get.
    DATA: lo_client TYPE REF TO if_http_client.

    CLEAR: mv_last_status, mv_last_error.

    cl_http_client=>create_by_url(
      EXPORTING
        url    = ms_connection-base_url && iv_path
      IMPORTING
        client = lo_client
      EXCEPTIONS
        OTHERS = 1 ).
    IF sy-subrc <> 0.
      mv_last_error = 'Failed to create HTTP client'.
      RAISE EXCEPTION TYPE cx_uuid_error.
    ENDIF.

    lo_client->propertytype_logon_popup = lo_client->co_disabled.
    lo_client->request->set_header_field(
      name  = 'Accept'
      value = 'application/json' ).

    IF ms_connection-username IS NOT INITIAL.
      lo_client->authenticate(
        username = ms_connection-username
        password = ms_connection-password ).
    ENDIF.

    lo_client->send( EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      lo_client->close( ).
      mv_last_error = 'HTTP send failed'.
      RAISE EXCEPTION TYPE cx_uuid_error.
    ENDIF.

    lo_client->receive( EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      lo_client->close( ).
      mv_last_error = 'HTTP receive failed'.
      RAISE EXCEPTION TYPE cx_uuid_error.
    ENDIF.

    lo_client->response->get_status( IMPORTING code = mv_last_status ).
    rv_response = lo_client->response->get_cdata( ).
    lo_client->close( ).

    IF mv_last_status >= 400.
      mv_last_error = rv_response.
      RAISE EXCEPTION TYPE cx_uuid_error.
    ENDIF.
  ENDMETHOD.


  METHOD http_post.
    DATA: lo_client TYPE REF TO if_http_client.

    CLEAR: mv_last_status, mv_last_error.

    cl_http_client=>create_by_url(
      EXPORTING
        url    = ms_connection-base_url && iv_path
      IMPORTING
        client = lo_client
      EXCEPTIONS
        OTHERS = 1 ).
    IF sy-subrc <> 0.
      mv_last_error = 'Failed to create HTTP client'.
      RAISE EXCEPTION TYPE cx_uuid_error.
    ENDIF.

    lo_client->propertytype_logon_popup = lo_client->co_disabled.
    lo_client->request->set_method( if_http_request=>co_request_method_post ).
    lo_client->request->set_header_field(
      name  = 'Content-Type'
      value = 'application/json' ).
    lo_client->request->set_header_field(
      name  = 'Accept'
      value = 'application/json' ).
    lo_client->request->set_cdata( iv_body ).

    IF ms_connection-username IS NOT INITIAL.
      lo_client->authenticate(
        username = ms_connection-username
        password = ms_connection-password ).
    ENDIF.

    lo_client->send( EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      lo_client->close( ).
      mv_last_error = 'HTTP send failed'.
      RAISE EXCEPTION TYPE cx_uuid_error.
    ENDIF.

    lo_client->receive( EXCEPTIONS OTHERS = 1 ).
    IF sy-subrc <> 0.
      lo_client->close( ).
      mv_last_error = 'HTTP receive failed'.
      RAISE EXCEPTION TYPE cx_uuid_error.
    ENDIF.

    lo_client->response->get_status( IMPORTING code = mv_last_status ).
    rv_response = lo_client->response->get_cdata( ).
    lo_client->close( ).

    IF mv_last_status >= 400.
      mv_last_error = rv_response.
      RAISE EXCEPTION TYPE cx_uuid_error.
    ENDIF.
  ENDMETHOD.


  METHOD get_agent_card.
    DATA(lv_response) = http_get( '/agent.json' ).
    zcl_llm_00_json=>from_json(
      EXPORTING json = lv_response
      CHANGING  data = rs_card ).
  ENDMETHOD.


  METHOD create_task.
    DATA: lv_body TYPE string,
          ls_json TYPE ty_task_json.

    lv_body = '{"message":{"role":"user","parts":[{"type":"text","content":"'.
    lv_body = lv_body && escape( val = iv_message format = cl_abap_format=>e_json_string ).
    lv_body = lv_body && '"}]}}'.

    IF iv_session_id IS NOT INITIAL.
      lv_body = '{"sessionId":"' && iv_session_id && '","message":{"role":"user","parts":[{"type":"text","content":"'.
      lv_body = lv_body && escape( val = iv_message format = cl_abap_format=>e_json_string ).
      lv_body = lv_body && '"}]}}'.
    ENDIF.

    DATA(lv_response) = http_post( iv_path = '/tasks' iv_body = lv_body ).
    zcl_llm_00_json=>from_json(
      EXPORTING json = lv_response
      CHANGING  data = ls_json ).
    rs_task = convert_task( ls_json ).
  ENDMETHOD.


  METHOD get_task.
    DATA: ls_json TYPE ty_task_json.

    DATA(lv_response) = http_get( '/tasks/' && iv_task_id ).
    zcl_llm_00_json=>from_json(
      EXPORTING json = lv_response
      CHANGING  data = ls_json ).
    rs_task = convert_task( ls_json ).
  ENDMETHOD.


  METHOD send_message.
    DATA: lv_body TYPE string,
          ls_json TYPE ty_task_json.

    lv_body = '{"message":{"role":"user","parts":[{"type":"text","content":"'.
    lv_body = lv_body && escape( val = iv_message format = cl_abap_format=>e_json_string ).
    lv_body = lv_body && '"}]}}'.

    DATA(lv_response) = http_post(
      iv_path = '/tasks/' && iv_task_id && '/send'
      iv_body = lv_body ).
    zcl_llm_00_json=>from_json(
      EXPORTING json = lv_response
      CHANGING  data = ls_json ).
    rs_task = convert_task( ls_json ).
  ENDMETHOD.


  METHOD cancel_task.
    DATA: ls_json TYPE ty_task_json.

    DATA(lv_response) = http_post(
      iv_path = '/tasks/' && iv_task_id && '/cancel'
      iv_body = '{}' ).
    zcl_llm_00_json=>from_json(
      EXPORTING json = lv_response
      CHANGING  data = ls_json ).
    rs_task = convert_task( ls_json ).
  ENDMETHOD.


  METHOD rpc_call.
    DATA: lv_body TYPE string,
          lv_id   TYPE string.

    lv_id = |{ sy-uzeit }{ sy-datum }|.

    lv_body = '{"jsonrpc":"2.0","method":"'.
    lv_body = lv_body && iv_method.
    lv_body = lv_body && '","id":"' && lv_id && '"'.
    IF iv_params IS NOT INITIAL.
      lv_body = lv_body && ',"params":' && iv_params.
    ENDIF.
    lv_body = lv_body && '}'.

    rv_result = http_post( iv_path = '/rpc' iv_body = lv_body ).
  ENDMETHOD.


  METHOD convert_task.
    rs_task-id = is_json-id.
    rs_task-session_id = is_json-session_id.
    rs_task-status-state = is_json-status-state.
    rs_task-status-message = is_json-status-message.
    rs_task-artifacts = is_json-artifacts.
    rs_task-messages = is_json-messages.
    rs_task-metadata = is_json-metadata.

    " Convert ISO timestamp to TIMESTAMPL
    IF is_json-status-timestamp IS NOT INITIAL.
      DATA(lv_ts) = is_json-status-timestamp.
      REPLACE ALL OCCURRENCES OF REGEX '[^0-9]' IN lv_ts WITH ''.
      IF strlen( lv_ts ) >= 14.
        rs_task-status-timestamp = lv_ts(14).
      ENDIF.
    ENDIF.
  ENDMETHOD.


  METHOD get_last_status.
    rv_status = mv_last_status.
  ENDMETHOD.


  METHOD get_last_error.
    rv_error = mv_last_error.
  ENDMETHOD.

ENDCLASS.
