*&---------------------------------------------------------------------*
*& Class ZCL_LLM_00_AGENT_T_SIGNAL
*& Tool for agent to signal states: done, stuck, bored, exit
*& Enables graceful termination and human communication
*&---------------------------------------------------------------------*
CLASS zcl_llm_00_agent_t_signal DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PUBLIC SECTION.
    " Signal types
    CONSTANTS:
      c_signal_done   TYPE string VALUE 'DONE',
      c_signal_stuck  TYPE string VALUE 'STUCK',
      c_signal_bored  TYPE string VALUE 'BORED',
      c_signal_exit   TYPE string VALUE 'EXIT',
      c_signal_help   TYPE string VALUE 'HELP',
      c_signal_note   TYPE string VALUE 'NOTE'.

    TYPES: BEGIN OF ts_signal,
             signal    TYPE string,
             message   TYPE string,
             timestamp TYPE timestampl,
           END OF ts_signal.
    TYPES tt_signals TYPE STANDARD TABLE OF ts_signal WITH EMPTY KEY.

    "! Check if exit was signaled
    METHODS is_exit_signaled
      RETURNING VALUE(rv_) TYPE abap_bool.

    "! Get the last signal
    METHODS get_last_signal
      RETURNING VALUE(rs_) TYPE ts_signal.

    "! Get all signals
    METHODS get_signals
      RETURNING VALUE(rt_) TYPE tt_signals.

    "! Clear signals
    METHODS clear.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    DATA mt_signals TYPE tt_signals.
    DATA mv_exit_signaled TYPE abap_bool.

ENDCLASS.

CLASS zcl_llm_00_agent_t_signal IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'signal'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Signal your current state or request to the user. Use this to communicate! ' &&
          'Signals: ' &&
          'DONE = goal achieved, ready to stop; ' &&
          'STUCK = cannot progress, need help; ' &&
          'BORED = explored enough, want to stop; ' &&
          'EXIT = quit immediately; ' &&
          'HELP = request user guidance; ' &&
          'NOTE = share an interesting observation.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'signal'
               iv_desc = 'Signal type: DONE, STUCK, BORED, EXIT, HELP, or NOTE' ).
    add_param( iv_name = 'message'
               iv_desc = 'Your message to the user explaining why (required)'
               iv_required = abap_true ).
  ENDMETHOD.

  METHOD execute.
    DATA ls_signal TYPE ts_signal.
    DATA lv_signal TYPE string.
    DATA lv_message TYPE string.

    lv_signal = to_upper( get_arg( 'signal' ) ).
    lv_message = get_arg( 'message' ).

    IF lv_message IS INITIAL.
      fail( 'Please provide a message explaining your signal.' ).
      RETURN.
    ENDIF.

    " Validate signal type
    CASE lv_signal.
      WHEN c_signal_done OR c_signal_stuck OR c_signal_bored OR
           c_signal_exit OR c_signal_help OR c_signal_note.
        " Valid
      WHEN OTHERS.
        lv_signal = c_signal_note. " Default to NOTE
    ENDCASE.

    " Record signal
    GET TIME STAMP FIELD ls_signal-timestamp.
    ls_signal-signal = lv_signal.
    ls_signal-message = lv_message.
    APPEND ls_signal TO mt_signals.

    " Check for exit signals
    IF lv_signal = c_signal_done OR
       lv_signal = c_signal_stuck OR
       lv_signal = c_signal_bored OR
       lv_signal = c_signal_exit.
      mv_exit_signaled = abap_true.
    ENDIF.

    " Build response based on signal type
    CASE lv_signal.
      WHEN c_signal_done.
        rv_ = |[SIGNAL: DONE] { lv_message }| &&
              cl_abap_char_utilities=>newline &&
              |Great job! The session will end after this turn.|.
      WHEN c_signal_stuck.
        rv_ = |[SIGNAL: STUCK] { lv_message }| &&
              cl_abap_char_utilities=>newline &&
              |Understood. The user will see your request for help.|.
      WHEN c_signal_bored.
        rv_ = |[SIGNAL: BORED] { lv_message }| &&
              cl_abap_char_utilities=>newline &&
              |Fair enough! Time to wrap up.|.
      WHEN c_signal_exit.
        rv_ = |[SIGNAL: EXIT] { lv_message }| &&
              cl_abap_char_utilities=>newline &&
              |Exiting immediately.|.
      WHEN c_signal_help.
        rv_ = |[SIGNAL: HELP] { lv_message }| &&
              cl_abap_char_utilities=>newline &&
              |Your request for guidance has been noted.|.
      WHEN c_signal_note.
        rv_ = |[SIGNAL: NOTE] { lv_message }| &&
              cl_abap_char_utilities=>newline &&
              |Interesting observation recorded!|.
    ENDCASE.
  ENDMETHOD.

  METHOD is_exit_signaled.
    rv_ = mv_exit_signaled.
  ENDMETHOD.

  METHOD get_last_signal.
    IF mt_signals IS NOT INITIAL.
      rs_ = mt_signals[ lines( mt_signals ) ].
    ENDIF.
  ENDMETHOD.

  METHOD get_signals.
    rt_ = mt_signals.
  ENDMETHOD.

  METHOD clear.
    CLEAR: mt_signals, mv_exit_signaled.
  ENDMETHOD.

ENDCLASS.
