interface ZIF_COL
  public .


  types:
    string_t TYPE TABLE OF string WITH DEFAULT KEY .

  constants N type ABAP_CHAR1 value CL_ABAP_CHAR_UTILITIES=>NEWLINE ##NO_TEXT.
  constants CR_LF type ABAP_CR_LF value CL_ABAP_CHAR_UTILITIES=>CR_LF ##NO_TEXT.
endinterface.
