"Name: \TY:CL_ABAP_PARSER\ME:CALCULATE_QUICKINFO_RESULT\SE:BEGIN\EI
ENHANCEMENT 0 ZOAI_01_ENH_01.
  zcl_llm_00_yaac_parser_enh=>calculate_quickinfo_result(
    EXPORTING
      kind       = kind       " Namespace of Completion Entity
      identifier = identifier " Name of Completion Entry
    IMPORTING
      help_text  = help_text  " Quick Info Text
      success    = success    " Text filled?
  ).
  IF success = abap_true.
    RETURN.
  ENDIF.
ENDENHANCEMENT.
