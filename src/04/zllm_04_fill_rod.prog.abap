*&---------------------------------------------------------------------*
*& Report ZLLM_04_XRAY_CALL_FORM
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zllm_04_fill_rod.


START-OF-SELECTION.

  PERFORM go.

  RETURN.


FORM go.

  DATA: lt_ TYPE STANDARD TABLE OF zllm_04_rod WITH DEFAULT KEY.
  DO 15 TIMES.
    APPEND VALUE #(
      id = zcl_llm=>guid( )
    ) TO lt_.
  ENDDO.

  MODIFY zllm_04_rod FROM TABLE lt_.

ENDFORM.
