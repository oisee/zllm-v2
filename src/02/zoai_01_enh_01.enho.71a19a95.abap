"Name: \TY:CL_ABAP_PARSER\ME:CALCULATE_INSERTION_RESULT\SE:BEGIN\EI
ENHANCEMENT 0 ZOAI_01_ENH_01.
 zcl_llm_00_yaac_parser_enh=>calculate_insertion_result(
   EXPORTING
     kind           = kind            " Namespace of Completion Entity
     identifier     = identifier      " Name of Completion Entry
     pattern        = pattern         " Pattern insertion?
     settings       = settings        " User Settings: Pattern Format
     dialog_allowed = dialog_allowed  " GUI User Dialog allowed?
   IMPORTING
     compl_text     = compl_text " Insertion Text
     beg_xpos       = beg_xpos   " Begin of Insertion Range (Column)
     success        = success    " Text filled?
 ).
 IF success IS NOT INITIAL.
   RETURN.
 ENDIF.

ENDENHANCEMENT.
