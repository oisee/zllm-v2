*&---------------------------------------------------------------------*
*& Report ZLLM_04_XRAY_CALL_FORM
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zllm_04_xray_call_form.

INCLUDE zllm_04_xray_call_top.

START-OF-SELECTION.

  PERFORM go(zllm_04_xray_form).
*  SUBMIT zllm_04_xray_form AND RETURN.

  PERFORM to_form(lzllm_04f01).

  DATA(lo_) = zcl_blog=>new(
*                object         = object
*                subobject      = subobject
*                desc           = desc
*                context        = context
*                auto_save      = auto_save
*                second_db_conn = abap_true
*                auto_callback  = abap_true
              ).

  DATA(lo_converter) = lo_->get_converter( ).
  DATA(lo_analyser)  = lo_->get_analyser( ).

  CALL TRANSACTION 'ZLLM_04_TS_FORM'.
