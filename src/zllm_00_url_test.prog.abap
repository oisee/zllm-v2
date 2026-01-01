*&---------------------------------------------------------------------*
*& Report ZLLM_00_URL_TEST
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZLLM_00_URL_TEST.

PARAMETERS: p_url TYPE string DEFAULT `https://imqt.openai.azure.com/openai/deployments/gpt-4o/chat/completions?api-version=2025-01-01-preview` LOWER CASE.

DATA: lo_http_client TYPE REF TO if_http_client,
      lv_response    TYPE string,
      lv_status      TYPE i,
      lv_reason      TYPE string.

START-OF-SELECTION.

  " Create HTTP client for the given URL
  CALL METHOD cl_http_client=>create_by_url
    EXPORTING
      url                = p_url
    IMPORTING
      client             = lo_http_client
    EXCEPTIONS
      argument_not_found = 1
      plugin_not_active  = 2
      internal_error     = 3
      others             = 4.

  IF sy-subrc <> 0.
    WRITE: / 'Error creating HTTP client:', sy-subrc.
    EXIT.
  ENDIF.

  " Send the request
  CALL METHOD lo_http_client->send
    EXCEPTIONS
      http_communication_failure = 1
      http_invalid_state         = 2
      http_processing_failed     = 3
      others                     = 4.

  IF sy-subrc <> 0.
    WRITE: / 'Error sending request:', sy-subrc.
    EXIT.
  ENDIF.

  " Receive the response
  CALL METHOD lo_http_client->receive
    EXCEPTIONS
      http_communication_failure = 1
      http_invalid_state         = 2
      http_processing_failed     = 3
      others                     = 4.

  IF sy-subrc <> 0.
    WRITE: / 'Error receiving response:', sy-subrc.
    EXIT.
  ENDIF.

*  " Get status and reason
*  lv_status = lo_http_client->response->get_status( ).
*  lv_reason = lo_http_client->response->get_reason( ).
*
*  " Get the response body
*  lv_response = lo_http_client->response->get_cdata( ).
*
*  " Output results
*  WRITE: / 'Status:', lv_status, lv_reason.
*  SKIP.
*  WRITE: / 'Response:'.
*  SKIP.
*  WRITE: lv_response.
*
*  " Close the HTTP client
*  CALL METHOD lo_http_client->close.
