REPORT zllm_00abap_docu_example_frame.

***********************************************************************
* Textual ABAP example from ABAP Keyword Documentation                *
***********************************************************************

TYPES: BEGIN OF struc,
         hex_value TYPE xstring,
         bin       TYPE string,
       END OF struc.

DATA: hex1   TYPE xstring VALUE `001B`,
      hex2   TYPE xstring VALUE `1C00`,
      hex3   TYPE xstring VALUE `811D`,
      output TYPE string,
      itab   TYPE TABLE OF struc.

FINAL(len) = xstrlen( hex2 ) * 8.
itab = VALUE #( ( hex_value = hex1 )
                ( hex_value = hex2 )
                ( hex_value = hex3 ) ).

LOOP AT itab ASSIGNING FIELD-SYMBOL(<fs>).
  WHILE sy-index <= len.
    GET BIT sy-index OF itab[ sy-tabix ]-hex_value INTO FINAL(res).
    WRITE: / sy-index, res.
    output &&= res.
  ENDWHILE.
  WRITE: /.
  itab[ sy-tabix ]-bin = output.
  CLEAR output.
ENDLOOP.

cl_demo_output=>display( itab ).
