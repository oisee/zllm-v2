"Name: \TY:CL_ABAP_PARSER\ME:CALCULATE_COMPLETION_RESULTS\SE:END\EI
ENHANCEMENT 0 ZOAI_01_ENH_01.
 DATA: ct_compl_result TYPE zcl_llm_00_yaac_parser_enh=>completion_results,
       ct_compl_values TYPE zcl_llm_00_yaac_parser_enh=>tt_completion_value.

 ct_compl_result = compl_result.
 ct_compl_values = compl_values.

 CALL METHOD zcl_llm_00_yaac_parser_enh=>calculate_completion_results
   EXPORTING
     ypos                = ypos
     xpos                = xpos
     beg_ypos            = beg_ypos
     beg_xpos            = beg_xpos
     sourceline          = sourceline
     includename         = includename
     mainprogname        = mainprogname
     real_ypos           = real_ypos
     real_xpos           = real_xpos
     real_beg_xpos       = real_beg_xpos
     dialog_allowed      = dialog_allowed
     with_f4search_items = with_f4search_items
   CHANGING
     compl_result        = ct_compl_result
     compl_values        = ct_compl_values
     incl_source         = incl_source
   EXCEPTIONS
     skip                = 1
     OTHERS              = 2.
 IF sy-subrc NE 0.
   RETURN.
 ENDIF.
 compl_result = ct_compl_result.
 compl_values = ct_compl_values.

ENDENHANCEMENT.
