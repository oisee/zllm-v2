FUNCTION zllm_04_call_local_form.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"----------------------------------------------------------------------

  PERFORM local_form.

ENDFUNCTION.

FORM local_form.

  CALL FUNCTION 'ZLLM_04_CALL_TOP_FORM'.

ENDFORM.
