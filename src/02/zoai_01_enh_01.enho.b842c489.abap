"Name: \TY:CL_ABAP_PARSER\ME:GET_NORMED_SOURCE\SE:BEGIN\EI
ENHANCEMENT 0 ZOAI_01_ENH_01.
 IF zcl_llm_00_yaac_parser_enh=>is_normed_source_active( ).
   zcl_llm_00_yaac_parser_enh=>get_normed_source(
     EXPORTING
       mainsource          = mainsource    " Sourcecode of main program
       statement           = statement     " Statement being completed
       beg_ypos            = beg_ypos      " Begin of current statement: Row
       beg_xpos            = beg_xpos      " Begin of current statement: Column
       compl_ypos          = compl_ypos    " Completion position: Row
       compl_xpos          = compl_xpos    " Completion position: Column
     IMPORTING
       normed_source       = normed_source " Normed and expanded source code as string
       ypos                = ypos          " Adapted completion position: Row
       xpos                = xpos          " Adapted completion position: Column
     CHANGING
       includesource       = includesource " Sourcecode of current include
       m_inclname          = m_inclname    " ABAP Program: Current Master Program
       m_mainprog          = m_mainprog    " ABAP Program: Current Master Program
       m_repl_source       = m_repl_source " Table Type for SYNTAX-CHECK REPLACING
     EXCEPTIONS
       empty_mainprog      = 1             " No Mainprogram specified
       scan_error          = 2             " Error while scanning the source
       invalid_position    = 3             " Position line or column were less than 1
       source_not_included = 4             " The include given is not included by mainprogram
   ).
   IF sy-subrc <> 0.
*    MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
*      WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
     RETURN.
   ENDIF.
   RETURN.
 ENDIF.
ENDENHANCEMENT.
