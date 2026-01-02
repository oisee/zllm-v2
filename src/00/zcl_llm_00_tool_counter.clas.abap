CLASS zcl_llm_00_tool_counter DEFINITION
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
    " STATE = instance variable
    DATA mv_count TYPE i VALUE 0.

ENDCLASS.



CLASS zcl_llm_00_tool_counter IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'counter'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'A simple counter. Actions: increment, decrement, get, reset, add, subtract'.
  ENDMETHOD.

  METHOD define_params.
    add_param(
      iv_name = 'action'
      iv_desc = 'Action to perform: increment, decrement, get, reset, add, subtract'
    ).
    add_param(
      iv_name     = 'value'
      iv_type     = 'integer'
      iv_desc     = 'Value to add or subtract (for add/subtract actions)'
      iv_required = abap_false
    ).
  ENDMETHOD.

  METHOD execute.
    DATA(lv_action) = to_lower( get_arg( 'action' ) ).

    CASE lv_action.
      WHEN 'increment'.
        mv_count = mv_count + 1.

      WHEN 'decrement'.
        mv_count = mv_count - 1.

      WHEN 'add'.
        DATA(lv_val) = get_arg_int( 'value' ).
        mv_count = mv_count + lv_val.

      WHEN 'subtract'.
        lv_val = get_arg_int( 'value' ).
        mv_count = mv_count - lv_val.

      WHEN 'reset'.
        mv_count = 0.

      WHEN 'get'.
        " Just return current value

      WHEN OTHERS.
        fail( |Unknown action: { lv_action }. Use: increment, decrement, get, reset, add, subtract| ).
        RETURN.
    ENDCASE.

    rv_ = |Counter value: { mv_count }|.
  ENDMETHOD.

ENDCLASS.
