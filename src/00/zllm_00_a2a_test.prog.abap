*&---------------------------------------------------------------------*
*& Report ZLLM_00_A2A_TEST
*& A2A Protocol Test Report - Tests local handler and remote clients
*&---------------------------------------------------------------------*
REPORT zllm_00_a2a_test.

TABLES: sscrfields.

*----------------------------------------------------------------------*
* Selection Screen
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS:
    p_local  RADIOBUTTON GROUP mode DEFAULT 'X',
    p_remote RADIOBUTTON GROUP mode.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS:
    p_url    TYPE string LOWER CASE DEFAULT 'http://localhost:8080/sap/bc/zllm_a2a',
    p_user   TYPE string LOWER CASE,
    p_pass   TYPE string LOWER CASE.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE TEXT-003.
  PARAMETERS:
    p_card   RADIOBUTTON GROUP test DEFAULT 'X',
    p_create RADIOBUTTON GROUP test,
    p_get    RADIOBUTTON GROUP test,
    p_send   RADIOBUTTON GROUP test,
    p_cancel RADIOBUTTON GROUP test.
SELECTION-SCREEN END OF BLOCK b3.

SELECTION-SCREEN BEGIN OF BLOCK b4 WITH FRAME TITLE TEXT-004.
  PARAMETERS:
    p_msg    TYPE string LOWER CASE DEFAULT 'Analyze package $ZLLM_00 and summarize the classes',
    p_taskid TYPE string LOWER CASE.
SELECTION-SCREEN END OF BLOCK b4.

*----------------------------------------------------------------------*
* Class Definition
*----------------------------------------------------------------------*
CLASS lcl_test DEFINITION.
  PUBLIC SECTION.
    CLASS-METHODS run.
  PRIVATE SECTION.
    CLASS-METHODS test_local_card.
    CLASS-METHODS test_local_create.
    CLASS-METHODS test_local_get.
    CLASS-METHODS test_remote_card.
    CLASS-METHODS test_remote_create.
    CLASS-METHODS test_remote_get.
    CLASS-METHODS test_remote_send.
    CLASS-METHODS test_remote_cancel.
    CLASS-METHODS out IMPORTING iv_text TYPE clike.
    CLASS-METHODS out_json IMPORTING iv_json TYPE string.
ENDCLASS.

*----------------------------------------------------------------------*
* Class Implementation
*----------------------------------------------------------------------*
CLASS lcl_test IMPLEMENTATION.

  METHOD run.
    out( |=== A2A Protocol Test ===| ).
    out( |Mode: { COND #( WHEN p_local = 'X' THEN 'Local' ELSE 'Remote' ) }| ).
    out( '' ).

    IF p_local = 'X'.
      " Local tests using handler directly
      CASE abap_true.
        WHEN p_card.   test_local_card( ).
        WHEN p_create. test_local_create( ).
        WHEN p_get.    test_local_get( ).
        WHEN OTHERS.
          out( 'Send/Cancel only available in remote mode' ).
      ENDCASE.
    ELSE.
      " Remote tests using HTTP client
      CASE abap_true.
        WHEN p_card.   test_remote_card( ).
        WHEN p_create. test_remote_create( ).
        WHEN p_get.    test_remote_get( ).
        WHEN p_send.   test_remote_send( ).
        WHEN p_cancel. test_remote_cancel( ).
      ENDCASE.
    ENDIF.
  ENDMETHOD.


  METHOD test_local_card.
    out( '--- Get Agent Card (Local) ---' ).
    DATA(lo_card) = NEW zcl_llm_00_a2a_agent_card( ).
    DATA(lv_json) = lo_card->to_json( ).
    out_json( lv_json ).
  ENDMETHOD.


  METHOD test_local_create.
    out( '--- Create Task (Local) ---' ).
    out( |Message: { p_msg }| ).
    out( '' ).

    " Need LLM configured for local test
    out( 'Note: Local create requires LLM configuration.' ).
    out( 'Use remote mode to test full flow.' ).
    out( '' ).

    " Show what would be sent
    DATA: ls_msg TYPE zif_llm_00_a2a=>ts_message.
    ls_msg-role = 'user'.
    APPEND VALUE #( type = 'text' content = p_msg ) TO ls_msg-parts.

    DATA(lv_json) = zcl_llm_00_json=>to_json( ls_msg ).
    out( 'Request message:' ).
    out_json( lv_json ).
  ENDMETHOD.


  METHOD test_local_get.
    out( '--- Get Task (Local) ---' ).

    IF p_taskid IS INITIAL.
      out( 'Error: Task ID required' ).
      RETURN.
    ENDIF.

    out( |Task ID: { p_taskid }| ).

    TRY.
        DATA(lo_mgr) = NEW zcl_llm_00_a2a_task_mgr( ).
        DATA(ls_task) = lo_mgr->get_task( p_taskid ).
        DATA(lv_json) = zcl_llm_00_json=>to_json( ls_task ).
        out_json( lv_json ).
      CATCH cx_root INTO DATA(lx).
        out( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD test_remote_card.
    out( '--- Get Agent Card (Remote) ---' ).
    out( |URL: { p_url }| ).
    out( '' ).

    TRY.
        DATA(lo_client) = zcl_llm_00_a2a_client=>new(
          VALUE #(
            base_url = p_url
            username = p_user
            password = p_pass
            timeout  = 30 ) ).

        DATA(ls_card) = lo_client->get_agent_card( ).
        DATA(lv_json) = zcl_llm_00_json=>to_json( ls_card ).
        out( |Status: { lo_client->get_last_status( ) }| ).
        out( '' ).
        out_json( lv_json ).

      CATCH cx_root INTO DATA(lx).
        out( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD test_remote_create.
    out( '--- Create Task (Remote) ---' ).
    out( |URL: { p_url }| ).
    out( |Message: { p_msg }| ).
    out( '' ).

    TRY.
        DATA(lo_client) = zcl_llm_00_a2a_client=>new(
          VALUE #(
            base_url = p_url
            username = p_user
            password = p_pass
            timeout  = 300 ) ).

        DATA(ls_task) = lo_client->create_task( p_msg ).
        DATA(lv_json) = zcl_llm_00_json=>to_json( ls_task ).

        out( |Status: { lo_client->get_last_status( ) }| ).
        out( |Task ID: { ls_task-id }| ).
        out( |State: { ls_task-status-state }| ).
        out( '' ).
        out_json( lv_json ).

      CATCH cx_root INTO DATA(lx).
        out( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD test_remote_get.
    out( '--- Get Task (Remote) ---' ).

    IF p_taskid IS INITIAL.
      out( 'Error: Task ID required' ).
      RETURN.
    ENDIF.

    out( |URL: { p_url }| ).
    out( |Task ID: { p_taskid }| ).
    out( '' ).

    TRY.
        DATA(lo_client) = zcl_llm_00_a2a_client=>new(
          VALUE #(
            base_url = p_url
            username = p_user
            password = p_pass
            timeout  = 30 ) ).

        DATA(ls_task) = lo_client->get_task( p_taskid ).
        DATA(lv_json) = zcl_llm_00_json=>to_json( ls_task ).

        out( |Status: { lo_client->get_last_status( ) }| ).
        out( |State: { ls_task-status-state }| ).
        out( '' ).
        out_json( lv_json ).

      CATCH cx_root INTO DATA(lx).
        out( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD test_remote_send.
    out( '--- Send Message (Remote) ---' ).

    IF p_taskid IS INITIAL.
      out( 'Error: Task ID required' ).
      RETURN.
    ENDIF.

    out( |URL: { p_url }| ).
    out( |Task ID: { p_taskid }| ).
    out( |Message: { p_msg }| ).
    out( '' ).

    TRY.
        DATA(lo_client) = zcl_llm_00_a2a_client=>new(
          VALUE #(
            base_url = p_url
            username = p_user
            password = p_pass
            timeout  = 300 ) ).

        DATA(ls_task) = lo_client->send_message(
          iv_task_id = p_taskid
          iv_message = p_msg ).
        DATA(lv_json) = zcl_llm_00_json=>to_json( ls_task ).

        out( |Status: { lo_client->get_last_status( ) }| ).
        out( |State: { ls_task-status-state }| ).
        out( '' ).
        out_json( lv_json ).

      CATCH cx_root INTO DATA(lx).
        out( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD test_remote_cancel.
    out( '--- Cancel Task (Remote) ---' ).

    IF p_taskid IS INITIAL.
      out( 'Error: Task ID required' ).
      RETURN.
    ENDIF.

    out( |URL: { p_url }| ).
    out( |Task ID: { p_taskid }| ).
    out( '' ).

    TRY.
        DATA(lo_client) = zcl_llm_00_a2a_client=>new(
          VALUE #(
            base_url = p_url
            username = p_user
            password = p_pass
            timeout  = 30 ) ).

        DATA(ls_task) = lo_client->cancel_task( p_taskid ).
        DATA(lv_json) = zcl_llm_00_json=>to_json( ls_task ).

        out( |Status: { lo_client->get_last_status( ) }| ).
        out( |State: { ls_task-status-state }| ).
        out( '' ).
        out_json( lv_json ).

      CATCH cx_root INTO DATA(lx).
        out( |Error: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD out.
    WRITE: / iv_text.
  ENDMETHOD.


  METHOD out_json.
    " Pretty print JSON with line breaks
    DATA(lv_json) = iv_json.

    " Simple formatting - split on commas and braces
    DATA: lt_lines TYPE string_table,
          lv_indent TYPE i VALUE 0,
          lv_line TYPE string.

    " Add newlines after { and , and before }
    REPLACE ALL OCCURRENCES OF '{' IN lv_json WITH |{ cl_abap_char_utilities=>cr_lf }\{|.
    REPLACE ALL OCCURRENCES OF '}' IN lv_json WITH |{ cl_abap_char_utilities=>cr_lf }\}|.
    REPLACE ALL OCCURRENCES OF ',' IN lv_json WITH |,{ cl_abap_char_utilities=>cr_lf }|.

    SPLIT lv_json AT cl_abap_char_utilities=>cr_lf INTO TABLE lt_lines.

    LOOP AT lt_lines INTO lv_line.
      CONDENSE lv_line.
      IF lv_line IS INITIAL.
        CONTINUE.
      ENDIF.

      IF lv_line CS '}'.
        lv_indent = lv_indent - 2.
        IF lv_indent < 0.
          lv_indent = 0.
        ENDIF.
      ENDIF.

      DATA(lv_spaces) = repeat( val = ` ` occ = lv_indent ).
      WRITE: / lv_spaces, lv_line.

      IF lv_line CS '{'.
        lv_indent = lv_indent + 2.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

*----------------------------------------------------------------------*
* Main
*----------------------------------------------------------------------*
START-OF-SELECTION.
  lcl_test=>run( ).
