CLASS zcl_llm_00_a2a_handler DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_http_extension.

    " Set LLM config (call once at startup or via SICF handler config)
    CLASS-METHODS set_llm IMPORTING io_llm TYPE REF TO zif_llm_00_llm_lazy.

  PRIVATE SECTION.
    CLASS-DATA go_llm TYPE REF TO zif_llm_00_llm_lazy.
    CLASS-DATA gv_initialized TYPE abap_bool.

    CLASS-METHODS ensure_llm.

    DATA mo_server   TYPE REF TO if_http_server.
    DATA mo_request  TYPE REF TO if_http_request.
    DATA mo_response TYPE REF TO if_http_response.
    DATA mv_method   TYPE string.
    DATA mv_path     TYPE string.

    METHODS initialize IMPORTING io_server TYPE REF TO if_http_server.
    METHODS route_request.
    METHODS handle_agent_card.
    METHODS handle_tasks_create.
    METHODS handle_tasks_get.
    METHODS handle_tasks_list.
    METHODS handle_tasks_cancel.
    METHODS handle_tasks_send.
    METHODS handle_jsonrpc.
    METHODS respond_json IMPORTING iv_json TYPE string iv_status TYPE i DEFAULT 200.
    METHODS respond_error IMPORTING iv_code TYPE i iv_message TYPE string iv_status TYPE i DEFAULT 400.
    METHODS get_request_body RETURNING VALUE(rv_) TYPE string.

ENDCLASS.


CLASS zcl_llm_00_a2a_handler IMPLEMENTATION.

  METHOD set_llm.
    go_llm = io_llm.
    gv_initialized = abap_true.
  ENDMETHOD.

  METHOD ensure_llm.
    " Only try once per session, but allow retry if LLM is not bound
    IF go_llm IS BOUND.
      RETURN.
    ENDIF.

    " Auto-load LLM from default bin
    " Try $ZRAY_<username> first, then $ZLLM_<username>, then $ZLLM
    CONSTANTS lc_env TYPE string VALUE 'DEFAULT.ENV'.
    DATA: lt_bins TYPE string_table,
          lo_file TYPE REF TO zif_llm_00_file.
    APPEND |$ZRAY_{ sy-uname }| TO lt_bins.
    APPEND |$ZLLM_{ sy-uname }| TO lt_bins.
    APPEND '$ZLLM' TO lt_bins.

    LOOP AT lt_bins INTO DATA(lv_bin).
      TRY.
          lo_file = zcl_llm_00_file_bin=>new( iv_bin = lv_bin iv_name = lc_env ).
          IF lo_file->get_xstring( ) IS NOT INITIAL.
            go_llm = zcl_llm_00_llm_lazy=>new_from_file( io_ = lo_file ).
            IF go_llm IS BOUND.
              EXIT.
            ENDIF.
          ENDIF.
        CATCH cx_root.
          CONTINUE.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD if_http_extension~handle_request.
    ensure_llm( ).
    initialize( server ).
    route_request( ).
  ENDMETHOD.

  METHOD initialize.
    mo_server   = io_server.
    mo_request  = io_server->request.
    mo_response = io_server->response.
    mv_method   = mo_request->get_method( ).
    mv_path     = mo_request->get_header_field( '~path_info' ).
  ENDMETHOD.

  METHOD route_request.
    DATA(lv_path) = mv_path.
    SHIFT lv_path LEFT DELETING LEADING '/'.
    SHIFT lv_path RIGHT DELETING TRAILING '/'.
    CONDENSE lv_path.

    CASE lv_path.
      WHEN 'agent.json' OR '.well-known/agent.json'.
        IF mv_method = 'GET'.
          handle_agent_card( ).
        ELSE.
          respond_error( iv_code = 405 iv_message = 'Method not allowed' iv_status = 405 ).
        ENDIF.
      WHEN 'rpc'.
        IF mv_method = 'POST'.
          handle_jsonrpc( ).
        ELSE.
          respond_error( iv_code = 405 iv_message = 'Method not allowed' iv_status = 405 ).
        ENDIF.
      WHEN 'tasks'.
        CASE mv_method.
          WHEN 'GET'.  handle_tasks_list( ).
          WHEN 'POST'. handle_tasks_create( ).
          WHEN OTHERS. respond_error( iv_code = 405 iv_message = 'Method not allowed' iv_status = 405 ).
        ENDCASE.
      WHEN OTHERS.
        IF lv_path CP 'tasks/*'.
          DATA(lv_task_id) = lv_path+6.
          IF lv_task_id CP '*/send' AND mv_method = 'POST'.
            handle_tasks_send( ).
          ELSEIF lv_task_id CP '*/cancel' AND mv_method = 'POST'.
            handle_tasks_cancel( ).
          ELSEIF mv_method = 'GET'.
            handle_tasks_get( ).
          ELSE.
            respond_error( iv_code = 405 iv_message = 'Method not allowed' iv_status = 405 ).
          ENDIF.
        ELSE.
          respond_error( iv_code = 404 iv_message = 'Not found' iv_status = 404 ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD handle_agent_card.
    DATA(lv_host) = mo_request->get_header_field( 'host' ).
    DATA(lv_scheme) = mo_request->get_header_field( '~scheme' ).
    IF lv_scheme IS INITIAL. lv_scheme = 'https'. ENDIF.
    DATA(lv_base_url) = lv_scheme && '://' && lv_host && '/sap/bc/zllm_a2a'.
    respond_json( zcl_llm_00_a2a_agent_card=>to_json( iv_base_url = lv_base_url ) ).
  ENDMETHOD.

  METHOD handle_tasks_create.
    IF go_llm IS NOT BOUND.
      respond_error( iv_code = -32603 iv_message = 'LLM not configured. Upload DEFAULT.ENV to $ZLLM_<user> bin.' iv_status = 500 ).
      RETURN.
    ENDIF.
    DATA(lv_body) = get_request_body( ).

    " Parse A2A message format: { message: { role, parts: [{ type, content }] }, skill_id, session_id }
    TYPES: BEGIN OF ty_part,
             type    TYPE string,
             content TYPE string,
           END OF ty_part,
           tt_parts TYPE STANDARD TABLE OF ty_part WITH EMPTY KEY.
    DATA: BEGIN OF ls_req,
            BEGIN OF message,
              role  TYPE string,
              parts TYPE tt_parts,
            END OF message,
            skill_id   TYPE string,
            session_id TYPE string,
          END OF ls_req.

    TRY.
        zcl_llm_00_json=>from_json( EXPORTING json = lv_body CHANGING data = ls_req ).
      CATCH cx_root.
        respond_error( iv_code = -32602 iv_message = 'Invalid JSON body' ). RETURN.
    ENDTRY.

    " Extract text content from parts
    DATA lv_message TYPE string.
    LOOP AT ls_req-message-parts INTO DATA(ls_part) WHERE type = 'text'.
      IF lv_message IS NOT INITIAL.
        lv_message = lv_message && cl_abap_char_utilities=>newline.
      ENDIF.
      lv_message = lv_message && ls_part-content.
    ENDLOOP.

    IF lv_message IS INITIAL.
      respond_error( iv_code = -32602 iv_message = 'No text content in message' ). RETURN.
    ENDIF.

    DATA(lo_mgr) = NEW zcl_llm_00_a2a_task_mgr( go_llm ).
    TRY.
        DATA(ls_task) = lo_mgr->create_task( VALUE #(
          message    = lv_message
          skill_id   = ls_req-skill_id
          session_id = ls_req-session_id ) ).
        respond_json( zcl_llm_00_json=>to_json( ls_task ) ).
      CATCH cx_root INTO DATA(lx_err).
        respond_error( iv_code = -32603 iv_message = lx_err->get_text( ) iv_status = 500 ).
    ENDTRY.
  ENDMETHOD.

  METHOD handle_tasks_get.
    DATA(lv_path) = mv_path.
    SHIFT lv_path LEFT DELETING LEADING '/'.
    DATA(lv_task_id) = lv_path+6.
    DATA(lo_mgr) = NEW zcl_llm_00_a2a_task_mgr( go_llm ).
    TRY.
        DATA(ls_task) = lo_mgr->get_task( lv_task_id ).
        respond_json( zcl_llm_00_json=>to_json( ls_task ) ).
      CATCH cx_root.
        respond_error( iv_code = -32001 iv_message = 'Task not found' iv_status = 404 ).
    ENDTRY.
  ENDMETHOD.

  METHOD handle_tasks_list.
    DATA(lv_max_str) = mo_request->get_form_field( 'max' ).
    DATA(lv_max) = COND i( WHEN lv_max_str IS NOT INITIAL THEN lv_max_str ELSE 20 ).
    DATA(lo_mgr) = NEW zcl_llm_00_a2a_task_mgr( go_llm ).
    respond_json( zcl_llm_00_json=>to_json( lo_mgr->list_tasks( lv_max ) ) ).
  ENDMETHOD.

  METHOD handle_tasks_cancel.
    DATA(lv_path) = mv_path.
    SHIFT lv_path LEFT DELETING LEADING '/'.
    DATA(lv_task_id) = lv_path+6.
    DATA(lv_len) = strlen( lv_task_id ) - 7.
    lv_task_id = lv_task_id(lv_len).
    DATA(lo_mgr) = NEW zcl_llm_00_a2a_task_mgr( go_llm ).
    TRY.
        lo_mgr->cancel_task( lv_task_id ).
        DATA(ls_task) = lo_mgr->get_task( lv_task_id ).
        respond_json( zcl_llm_00_json=>to_json( ls_task ) ).
      CATCH cx_root.
        respond_error( iv_code = -32001 iv_message = 'Task not found' iv_status = 404 ).
    ENDTRY.
  ENDMETHOD.

  METHOD handle_tasks_send.
    IF go_llm IS NOT BOUND.
      respond_error( iv_code = -32603 iv_message = 'LLM not configured. Upload DEFAULT.ENV to $ZLLM_<user> bin.' iv_status = 500 ).
      RETURN.
    ENDIF.
    DATA(lv_path) = mv_path.
    SHIFT lv_path LEFT DELETING LEADING '/'.
    DATA(lv_task_id) = lv_path+6.
    DATA(lv_len) = strlen( lv_task_id ) - 5.
    lv_task_id = lv_task_id(lv_len).
    DATA(lv_body) = get_request_body( ).

    " Parse A2A message format
    TYPES: BEGIN OF ty_part,
             type    TYPE string,
             content TYPE string,
           END OF ty_part,
           tt_parts TYPE STANDARD TABLE OF ty_part WITH EMPTY KEY.
    DATA: BEGIN OF ls_req,
            BEGIN OF message,
              role  TYPE string,
              parts TYPE tt_parts,
            END OF message,
          END OF ls_req.

    TRY.
        zcl_llm_00_json=>from_json( EXPORTING json = lv_body CHANGING data = ls_req ).
      CATCH cx_root.
        respond_error( iv_code = -32602 iv_message = 'Invalid JSON body' ). RETURN.
    ENDTRY.

    " Extract text content from parts
    DATA lv_message TYPE string.
    LOOP AT ls_req-message-parts INTO DATA(ls_part) WHERE type = 'text'.
      IF lv_message IS NOT INITIAL.
        lv_message = lv_message && cl_abap_char_utilities=>newline.
      ENDIF.
      lv_message = lv_message && ls_part-content.
    ENDLOOP.

    IF lv_message IS INITIAL.
      respond_error( iv_code = -32602 iv_message = 'No text content in message' ). RETURN.
    ENDIF.

    DATA(lo_mgr) = NEW zcl_llm_00_a2a_task_mgr( go_llm ).
    TRY.
        DATA(ls_task) = lo_mgr->send_message( iv_task_id = lv_task_id iv_message = lv_message ).
        respond_json( zcl_llm_00_json=>to_json( ls_task ) ).
      CATCH cx_root INTO DATA(lx_err).
        respond_error( iv_code = -32603 iv_message = lx_err->get_text( ) iv_status = 500 ).
    ENDTRY.
  ENDMETHOD.

  METHOD handle_jsonrpc.
    DATA(lv_body) = get_request_body( ).
    DATA ls_rpc TYPE zif_llm_00_a2a=>ts_jsonrpc_request.
    TRY.
        zcl_llm_00_json=>from_json( EXPORTING json = lv_body CHANGING data = ls_rpc ).
      CATCH cx_root.
        respond_error( iv_code = -32700 iv_message = 'Invalid JSON-RPC request' ). RETURN.
    ENDTRY.
    IF ls_rpc-jsonrpc <> '2.0'.
      respond_error( iv_code = -32600 iv_message = 'Invalid JSON-RPC version' ). RETURN.
    ENDIF.
    DATA ls_resp TYPE zif_llm_00_a2a=>ts_jsonrpc_response.
    ls_resp-jsonrpc = '2.0'.
    ls_resp-id = ls_rpc-id.
    TRY.
        DATA(lo_mgr) = NEW zcl_llm_00_a2a_task_mgr( go_llm ).
        CASE ls_rpc-method.
          WHEN 'tasks/create'.
            DATA: BEGIN OF ls_c, message TYPE string, skill_id TYPE string, session_id TYPE string, END OF ls_c.
            zcl_llm_00_json=>from_json( EXPORTING json = ls_rpc-params CHANGING data = ls_c ).
            DATA(ls_task) = lo_mgr->create_task( VALUE #( message = ls_c-message skill_id = ls_c-skill_id session_id = ls_c-session_id ) ).
            ls_resp-result = zcl_llm_00_json=>to_json( ls_task ).
          WHEN 'tasks/get'.
            DATA: BEGIN OF ls_g, task_id TYPE string, END OF ls_g.
            zcl_llm_00_json=>from_json( EXPORTING json = ls_rpc-params CHANGING data = ls_g ).
            ls_task = lo_mgr->get_task( ls_g-task_id ).
            ls_resp-result = zcl_llm_00_json=>to_json( ls_task ).
          WHEN 'tasks/cancel'.
            DATA: BEGIN OF ls_x, task_id TYPE string, END OF ls_x.
            zcl_llm_00_json=>from_json( EXPORTING json = ls_rpc-params CHANGING data = ls_x ).
            lo_mgr->cancel_task( ls_x-task_id ).
            ls_resp-result = '{"success":true}'.
          WHEN 'tasks/send'.
            DATA: BEGIN OF ls_s, task_id TYPE string, message TYPE string, END OF ls_s.
            zcl_llm_00_json=>from_json( EXPORTING json = ls_rpc-params CHANGING data = ls_s ).
            ls_task = lo_mgr->send_message( iv_task_id = ls_s-task_id iv_message = ls_s-message ).
            ls_resp-result = zcl_llm_00_json=>to_json( ls_task ).
          WHEN 'agent/info'.
            ls_resp-result = zcl_llm_00_a2a_agent_card=>to_json( ).
          WHEN OTHERS.
            ls_resp-error-code = -32601.
            ls_resp-error-message = 'Unknown method'.
        ENDCASE.
      CATCH cx_root INTO DATA(lx_err).
        ls_resp-error-code = -32603.
        ls_resp-error-message = lx_err->get_text( ).
    ENDTRY.
    respond_json( zcl_llm_00_json=>to_json( ls_resp ) ).
  ENDMETHOD.

  METHOD respond_json.
    mo_response->set_status( code = iv_status reason = '' ).
    mo_response->set_content_type( 'application/json' ).
    mo_response->set_cdata( iv_json ).
  ENDMETHOD.

  METHOD respond_error.
    DATA lv_json TYPE string.
    lv_json = '{"error":{"code":' && iv_code && ',"message":"' && iv_message && '"}}'.
    respond_json( iv_json = lv_json iv_status = iv_status ).
  ENDMETHOD.

  METHOD get_request_body.
    rv_ = mo_request->get_cdata( ).
  ENDMETHOD.

ENDCLASS.
