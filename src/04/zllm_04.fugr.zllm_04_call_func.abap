FUNCTION zllm_04_call_func.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     REFERENCE(IS_) TYPE  TADIR OPTIONAL
*"  EXPORTING
*"     REFERENCE(ES_) TYPE  TADIR
*"  TABLES
*"      IT STRUCTURE  TADIR OPTIONAL
*"  CHANGING
*"     REFERENCE(CS_) TYPE  TADIR OPTIONAL
*"----------------------------------------------------------------------
  CALL FUNCTION 'ZLLM_04_CALL_FUNC'.

  CALL FUNCTION 'ZLLM_04_CALL_TOP_FORM'.

ENDFUNCTION.
