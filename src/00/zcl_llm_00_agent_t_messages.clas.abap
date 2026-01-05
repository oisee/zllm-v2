CLASS zcl_llm_00_agent_t_messages DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params REDEFINITION.
    METHODS execute REDEFINITION.

  PRIVATE SECTION.
    TYPES: BEGIN OF ts_message,
             sprsl TYPE spras,
             arbgb TYPE arbgb,
             msgnr TYPE msgnr,
             text  TYPE natxt,
           END OF ts_message.
    TYPES tt_messages TYPE STANDARD TABLE OF ts_message WITH EMPTY KEY.

ENDCLASS.

CLASS zcl_llm_00_agent_t_messages IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_messages'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Get message texts from a message class (SE91). ' &&
          'Returns message numbers and texts. Useful for understanding ' &&
          'error messages, tax messages (TXUS, VTX), and system behavior.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'message_class' iv_desc = 'Message class ID (e.g., TXUS, VTX, 00)' ).
    add_param( iv_name = 'pattern' iv_desc = 'Filter messages by text pattern (optional)' iv_required = abap_false ).
    add_param( iv_name = 'language' iv_desc = 'Language key (default: EN)' iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lt_messages TYPE tt_messages.

    " Get parameters
    DATA(lv_msgclass) = to_upper( get_arg( 'message_class' ) ).
    DATA(lv_pattern) = to_upper( get_arg( 'pattern' ) ).
    DATA(lv_language) = get_arg( 'language' ).

    IF lv_language IS INITIAL.
      lv_language = 'E'.
    ELSE.
      lv_language = to_upper( lv_language ).
    ENDIF.

    IF lv_msgclass IS INITIAL.
      fail( 'Parameter message_class is required' ).
      RETURN.
    ENDIF.

    " Query T100 table
    IF lv_pattern IS INITIAL.
      SELECT sprsl, arbgb, msgnr, text
        FROM t100
        WHERE sprsl = @lv_language
          AND arbgb = @lv_msgclass
        ORDER BY msgnr
        INTO TABLE @lt_messages.
    ELSE.
      DATA(lv_like) = '%' && lv_pattern && '%'.
      SELECT sprsl, arbgb, msgnr, text
        FROM t100
        WHERE sprsl = @lv_language
          AND arbgb = @lv_msgclass
          AND text LIKE @lv_like
        ORDER BY msgnr
        INTO TABLE @lt_messages.
    ENDIF.

    IF lt_messages IS INITIAL.
      rv_ = |No messages found in class { lv_msgclass } (language: { lv_language })|.
      IF lv_pattern IS NOT INITIAL.
        rv_ = rv_ && | with pattern "{ lv_pattern }"|.
      ENDIF.
      RETURN.
    ENDIF.

    " Format output
    rv_ = |Message Class: { lv_msgclass }\n|.
    rv_ = rv_ && |Language: { lv_language }\n|.
    rv_ = rv_ && |Messages: { lines( lt_messages ) }\n\n|.

    rv_ = rv_ && |MsgNr Text\n|.
    rv_ = rv_ && |----- { repeat( val = '-' occ = 70 ) }\n|.

    LOOP AT lt_messages INTO DATA(ls_msg).
      rv_ = rv_ && |{ ls_msg-msgnr } { ls_msg-text }\n|.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
