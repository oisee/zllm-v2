CLASS zcl_llm_00_tool_notepad DEFINITION
  PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom
  CREATE PUBLIC.

  PUBLIC SECTION.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    " STATE = instance variables
    TYPES: BEGIN OF ts_note,
             key   TYPE string,
             value TYPE string,
           END OF ts_note.
    DATA mt_notes TYPE STANDARD TABLE OF ts_note WITH KEY key.

ENDCLASS.



CLASS zcl_llm_00_tool_notepad IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'notepad'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Store and retrieve notes by key. Actions: set, get, delete, list, clear'.
  ENDMETHOD.

  METHOD define_params.
    add_param(
      iv_name = 'action'
      iv_desc = 'Action: set (store note), get (retrieve note), delete, list (all keys), clear (all notes)'
    ).
    add_param(
      iv_name     = 'key'
      iv_desc     = 'Note key/name (required for set, get, delete)'
      iv_required = abap_false
    ).
    add_param(
      iv_name     = 'value'
      iv_desc     = 'Note content (required for set action)'
      iv_required = abap_false
    ).
  ENDMETHOD.

  METHOD execute.
    DATA(lv_action) = to_lower( get_arg( 'action' ) ).
    DATA(lv_key)    = get_arg( 'key' ).
    DATA(lv_value)  = get_arg( 'value' ).

    CASE lv_action.
      WHEN 'set'.
        IF lv_key IS INITIAL.
          fail( 'Key is required for set action' ).
          RETURN.
        ENDIF.
        " Update or insert
        READ TABLE mt_notes ASSIGNING FIELD-SYMBOL(<fs_note>) WITH KEY key = lv_key.
        IF sy-subrc = 0.
          <fs_note>-value = lv_value.
          rv_ = |Note "{ lv_key }" updated|.
        ELSE.
          APPEND VALUE #( key = lv_key value = lv_value ) TO mt_notes.
          rv_ = |Note "{ lv_key }" saved|.
        ENDIF.

      WHEN 'get'.
        IF lv_key IS INITIAL.
          fail( 'Key is required for get action' ).
          RETURN.
        ENDIF.
        READ TABLE mt_notes INTO DATA(ls_note) WITH KEY key = lv_key.
        IF sy-subrc = 0.
          rv_ = ls_note-value.
        ELSE.
          rv_ = |Note "{ lv_key }" not found|.
        ENDIF.

      WHEN 'delete'.
        IF lv_key IS INITIAL.
          fail( 'Key is required for delete action' ).
          RETURN.
        ENDIF.
        DELETE mt_notes WHERE key = lv_key.
        IF sy-subrc = 0.
          rv_ = |Note "{ lv_key }" deleted|.
        ELSE.
          rv_ = |Note "{ lv_key }" not found|.
        ENDIF.

      WHEN 'list'.
        IF mt_notes IS INITIAL.
          rv_ = 'No notes stored'.
        ELSE.
          DATA lt_keys TYPE string_table.
          LOOP AT mt_notes INTO ls_note.
            APPEND ls_note-key TO lt_keys.
          ENDLOOP.
          rv_ = |Notes: { concat_lines_of( table = lt_keys sep = `, ` ) }|.
        ENDIF.

      WHEN 'clear'.
        DATA(lv_count) = lines( mt_notes ).
        CLEAR mt_notes.
        rv_ = |Cleared { lv_count } notes|.

      WHEN OTHERS.
        fail( |Unknown action: { lv_action }. Use: set, get, delete, list, clear| ).
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
