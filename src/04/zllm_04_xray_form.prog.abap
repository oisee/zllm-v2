*&---------------------------------------------------------------------*
*& Report ZLLM_04_XRAY_CALL_FORM
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zllm_04_xray_form.


START-OF-SELECTION.

  PERFORM go.

  RETURN.


FORM go.

  WRITE :/ |Hello from { sy-repid }, called from { sy-callr } |.

ENDFORM.
