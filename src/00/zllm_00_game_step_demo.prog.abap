*&---------------------------------------------------------------------*
*& Report ZLLM_00_GAME_STEP_DEMO
*& Interactive step-by-step AI Game Agent
*& Watch the AI play turn by turn with manual control
*&---------------------------------------------------------------------*
REPORT zllm_00_game_step_demo.

*----------------------------------------------------------------------*
* Selection Screen
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_bin  TYPE string LOWER CASE,
              p_env  TYPE string DEFAULT 'DEFAULT.env' LOWER CASE.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_game TYPE wwwdatatab-objid AS LISTBOX VISIBLE LENGTH 50.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE TEXT-003.
  PARAMETERS: p_goal TYPE string LOWER CASE DEFAULT 'Explore the game world'.
SELECTION-SCREEN END OF BLOCK b3.

*----------------------------------------------------------------------*
INITIALIZATION.
  p_bin = |$ZRAY_{ sy-uname }|.

  " Populate game dropdown
  DATA(lo_loader) = NEW zcl_ork_00_game_loader_smw0( '*.Z*' ).
  DATA(lt_games) = lo_loader->zif_ork_00_game_loader~list_games( ).
  DATA lt_values TYPE vrm_values.
  LOOP AT lt_games INTO DATA(ls_game).
    APPEND VALUE #(
      key = ls_game-id
      text = |{ ls_game-id } - { ls_game-description }|
    ) TO lt_values.
  ENDLOOP.
  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING id = 'P_GAME' values = lt_values.
  IF lines( lt_values ) > 0.
    p_game = lt_values[ 1 ]-key.
  ENDIF.

*----------------------------------------------------------------------*
START-OF-SELECTION.
  PERFORM main.

*----------------------------------------------------------------------*
FORM main.
  DATA lo_llm       TYPE REF TO zif_llm_00_llm_lazy.
  DATA lo_zmachine  TYPE REF TO zcl_ork_00_zmachine.
  DATA lo_registry  TYPE REF TO zcl_llm_00_tool_registry.
  DATA lo_executor  TYPE REF TO zcl_llm_00_executor.
  DATA lo_trace     TYPE REF TO zif_llm_00_trace.
  DATA lo_game_tool TYPE REF TO zcl_llm_00_agent_t_game.
  DATA lo_signal    TYPE REF TO zcl_llm_00_agent_t_signal.
  DATA lv_story     TYPE xstring.

  " Load game
  IF p_game IS INITIAL.
    cl_demo_output=>write( 'Error: No game selected' ).
    cl_demo_output=>display( ).
    RETURN.
  ENDIF.

  DATA(lo_game_loader) = NEW zcl_ork_00_game_loader_smw0( ).
  lv_story = lo_game_loader->zif_ork_00_game_loader~load( CONV #( p_game ) ).

  IF lv_story IS INITIAL.
    cl_demo_output=>write( 'Error: Failed to load game file' ).
    cl_demo_output=>display( ).
    RETURN.
  ENDIF.

  " Initialize Z-Machine
  TRY.
      lo_zmachine = NEW zcl_ork_00_zmachine( lv_story ).
    CATCH cx_root INTO DATA(lx_init).
      cl_demo_output=>write( |Error: { lx_init->get_text( ) }| ).
      cl_demo_output=>display( ).
      RETURN.
  ENDTRY.

  " Create LLM
  TRY.
      DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = p_bin iv_name = p_env ).
      lo_llm = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
    CATCH cx_root INTO DATA(lx_llm).
      cl_demo_output=>write( |Error: { lx_llm->get_text( ) }| ).
      cl_demo_output=>display( ).
      RETURN.
  ENDTRY.

  " Create trace (quiet mode)
  lo_trace = zcl_llm_00_trace=>new( iv_level = 1 iv_console = abap_false ).

  " Create tools
  lo_game_tool = NEW zcl_llm_00_agent_t_game( ).
  lo_game_tool->set_zmachine( lo_zmachine ).
  lo_signal = NEW zcl_llm_00_agent_t_signal( ).

  " Create registry
  lo_registry = zcl_llm_00_tool_registry=>new( ).
  lo_registry->register( lo_game_tool ).
  lo_registry->register( lo_signal ).

  " Show intro
  DATA(lv_intro) = lo_game_tool->get_output( ).
  cl_demo_output=>begin_section( |ZLLM Game Agent - { p_game }| ).
  cl_demo_output=>write_text( |Goal: { p_goal }| ).
  cl_demo_output=>write_text( '' ).
  cl_demo_output=>write_text( '═══ Game Introduction ═══' ).
  cl_demo_output=>write_text( lv_intro ).
  cl_demo_output=>display( ).

  " Build system prompt
  DATA lv_prompt TYPE string.
  PERFORM build_prompt USING lv_intro p_goal CHANGING lv_prompt.

  " Interactive loop
  DATA lv_choice     TYPE c LENGTH 1.
  DATA lv_continue   TYPE abap_bool VALUE abap_true.
  DATA lv_total_iter TYPE i VALUE 0.
  DATA lv_batch_size TYPE i.

  WHILE lv_continue = abap_true AND lo_signal->is_exit_signaled( ) = abap_false.
    " Show menu via popup
    CALL FUNCTION 'POPUP_TO_GET_ONE_VALUE'
      EXPORTING
        textline1   = |Turns: { lv_total_iter } │ Game moves: { lo_game_tool->get_move_count( ) }|
        textline2   = '1=1 turn, 5=5 turns, A=Auto(50), Q=Quit'
        titel       = 'ZLLM Game Agent - Step Control'
        valuelength = 1
      IMPORTING
        value1      = lv_choice.

    IF sy-subrc <> 0 OR lv_choice CA 'Qq'.
      lv_continue = abap_false.
      CONTINUE.
    ENDIF.

    CASE lv_choice.
      WHEN '1'. lv_batch_size = 1.
      WHEN '5'. lv_batch_size = 5.
      WHEN 'A' OR 'a'. lv_batch_size = 50.
      WHEN OTHERS. lv_batch_size = 1.
    ENDCASE.

    " Create fresh executor for this batch
    lo_executor = zcl_llm_00_executor=>new(
      io_llm      = lo_llm
      io_registry = lo_registry
      io_trace    = lo_trace
    ).

    " Run batch
    DATA(ls_result) = lo_executor->run(
      iv_prompt         = lv_prompt
      iv_max_iterations = lv_batch_size
    ).

    lv_total_iter = lv_total_iter + ls_result-iterations.

    " Display current state
    cl_demo_output=>begin_section( |Turn { lv_total_iter } │ Moves: { lo_game_tool->get_move_count( ) }| ).

    " Show recent transcript
    DATA(lt_transcript) = lo_game_tool->get_transcript( ).
    DATA(lv_start) = lines( lt_transcript ) - 3.
    IF lv_start < 1. lv_start = 1. ENDIF.
    LOOP AT lt_transcript INTO DATA(ls_trans) FROM lv_start.
      cl_demo_output=>write_text( |> { ls_trans-command }| ).
      cl_demo_output=>write_text( ls_trans-response ).
      cl_demo_output=>write_text( '' ).
    ENDLOOP.

    " Show signals if any
    DATA(lt_signals) = lo_signal->get_signals( ).
    IF lt_signals IS NOT INITIAL.
      cl_demo_output=>write_text( '═══ Agent Signals ═══' ).
      LOOP AT lt_signals INTO DATA(ls_sig).
        cl_demo_output=>write_text( |[{ ls_sig-signal }] { ls_sig-message }| ).
      ENDLOOP.
    ENDIF.

    " Check for game over
    IF lo_game_tool->is_running( ) = abap_false.
      cl_demo_output=>write_text( '*** GAME ENDED ***' ).
      lv_continue = abap_false.
    ENDIF.

    IF lo_signal->is_exit_signaled( ) = abap_true.
      cl_demo_output=>write_text( '*** AGENT SIGNALED EXIT ***' ).
      lv_continue = abap_false.
    ENDIF.

    cl_demo_output=>display( ).
  ENDWHILE.

  " Final summary
  cl_demo_output=>begin_section( 'Session Complete' ).
  cl_demo_output=>write_text( |Total turns: { lv_total_iter }| ).
  cl_demo_output=>write_text( |Game moves: { lo_game_tool->get_move_count( ) }| ).

  " Full transcript
  cl_demo_output=>write_text( '' ).
  cl_demo_output=>write_text( '═══ Full Transcript ═══' ).
  cl_demo_output=>write_text( lo_game_tool->get_transcript_text( ) ).

  cl_demo_output=>display( ).
ENDFORM.

*----------------------------------------------------------------------*
FORM build_prompt
  USING iv_intro TYPE string
        iv_goal  TYPE string
  CHANGING rv_prompt TYPE string.

  DATA(lv_nl) = cl_abap_char_utilities=>newline.

  rv_prompt =
    |You are an AI playing a text adventure game.| && lv_nl && lv_nl &&
    |Goal: { iv_goal }| && lv_nl && lv_nl &&
    |Tools:| && lv_nl &&
    |- game(command): Send command to game| && lv_nl &&
    |- signal(signal, message): DONE/STUCK/BORED/NOTE| && lv_nl && lv_nl &&
    |Commands: look, north/south/east/west, take, drop, examine, inventory| && lv_nl && lv_nl &&
    |Game intro:| && lv_nl &&
    |{ iv_intro }| && lv_nl && lv_nl &&
    |Send ONE command per turn. Explore carefully!|.
ENDFORM.
