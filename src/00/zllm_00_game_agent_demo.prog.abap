*&---------------------------------------------------------------------*
*& Report ZLLM_00_GAME_AGENT_DEMO
*& AI Agent plays Z-Machine text adventure games
*&
*& Connects LLM agent to Z-Machine emulator for autonomous gameplay
*&---------------------------------------------------------------------*
REPORT zllm_00_game_agent_demo.

*----------------------------------------------------------------------*
* Selection Screen
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_bin    TYPE string LOWER CASE,
              p_env    TYPE string DEFAULT 'DEFAULT.ENV' LOWER CASE.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_game   TYPE wwwdatatab-objid AS LISTBOX VISIBLE LENGTH 50.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE TEXT-003.
  PARAMETERS: p_maxmov TYPE i DEFAULT 50,
              p_showat TYPE i DEFAULT 10,
              p_goal   TYPE string LOWER CASE DEFAULT 'Explore the game world and try to complete the adventure'.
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
      text = |{ ls_game-id } - { ls_game-description } ({ ls_game-version })|
    ) TO lt_values.
  ENDLOOP.
  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING id = 'P_GAME' values = lt_values.
  IF lines( lt_values ) > 0.
    p_game = lt_values[ 1 ]-key.
  ENDIF.

*----------------------------------------------------------------------*
START-OF-SELECTION.
  PERFORM run_game_agent.

*----------------------------------------------------------------------*
FORM run_game_agent.
  DATA lo_llm      TYPE REF TO zif_llm_00_llm_lazy.
  DATA lo_zmachine TYPE REF TO zcl_ork_00_zmachine.
  DATA lo_registry TYPE REF TO zcl_llm_00_tool_registry.
  DATA lo_executor TYPE REF TO zcl_llm_00_executor.
  DATA lo_trace    TYPE REF TO zif_llm_00_trace.
  DATA lo_game_tool TYPE REF TO zcl_llm_00_agent_t_game.
  DATA lv_story    TYPE xstring.
  DATA lv_success  TYPE string.

  cl_demo_output=>begin_section( 'Z-Machine Game Agent' ).

  " Load game
  IF p_game IS INITIAL.
    cl_demo_output=>write( 'Error: No game selected' ).
    cl_demo_output=>display( ).
    RETURN.
  ENDIF.

  cl_demo_output=>write( |Loading game: { p_game }| ).
  DATA(lo_game_loader) = NEW zcl_ork_00_game_loader_smw0( ).
  lv_story = lo_game_loader->zif_ork_00_game_loader~load( CONV #( p_game ) ).

  IF lv_story IS INITIAL.
    cl_demo_output=>write( 'Error: Failed to load game file' ).
    cl_demo_output=>display( ).
    RETURN.
  ENDIF.
  cl_demo_output=>write( |Game size: { xstrlen( lv_story ) } bytes| ).

  " Initialize Z-Machine
  TRY.
      lo_zmachine = NEW zcl_ork_00_zmachine( lv_story ).
    CATCH cx_root INTO DATA(lx_init).
      cl_demo_output=>write( |Error initializing Z-Machine: { lx_init->get_text( ) }| ).
      cl_demo_output=>display( ).
      RETURN.
  ENDTRY.

  " Create LLM
  TRY.
      DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = p_bin iv_name = p_env ).
      lo_llm = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
    CATCH cx_root INTO DATA(lx_llm).
      cl_demo_output=>write( |Error creating LLM: { lx_llm->get_text( ) }| ).
      cl_demo_output=>display( ).
      RETURN.
  ENDTRY.

  " Create trace
  lo_trace = zcl_llm_00_trace=>new( iv_level = 2 iv_console = abap_true ).

  " Create game tool and set Z-Machine
  lo_game_tool = NEW zcl_llm_00_agent_t_game( ).
  lo_game_tool->set_zmachine( lo_zmachine ).

  " Create signal tool
  DATA(lo_signal_tool) = NEW zcl_llm_00_agent_t_signal( ).

  " Create registry with game and signal tools
  lo_registry = zcl_llm_00_tool_registry=>new( ).
  lo_registry->register( lo_game_tool ).
  lo_registry->register( lo_signal_tool ).

  " Show initial game output
  DATA(lv_intro) = lo_game_tool->get_output( ).
  cl_demo_output=>begin_section( 'Game Start' ).
  cl_demo_output=>write( lv_intro ).

  " Build system prompt for game exploration
  DATA lv_system_prompt TYPE string.
  PERFORM build_system_prompt USING lv_intro p_goal CHANGING lv_system_prompt.

  " Create executor
  lo_executor = zcl_llm_00_executor=>new(
    io_llm      = lo_llm
    io_registry = lo_registry
    io_trace    = lo_trace
  ).

  cl_demo_output=>begin_section( 'Agent Playing...' ).
  cl_demo_output=>write( |Goal: { p_goal }| ).
  cl_demo_output=>write( |Max moves: { p_maxmov }| ).
  cl_demo_output=>line( ).

  " Run agent
  DATA(ls_result) = lo_executor->run(
    iv_prompt         = lv_system_prompt
    iv_max_iterations = p_maxmov
  ).

  " Show final results
  cl_demo_output=>begin_section( 'Game Session Complete' ).
  IF ls_result-success = abap_true.
    lv_success = 'Yes'.
  ELSE.
    lv_success = 'No'.
  ENDIF.
  cl_demo_output=>write( |Success: { lv_success }| ).
  cl_demo_output=>write( |Iterations: { ls_result-iterations }| ).
  cl_demo_output=>write( |Game Moves: { lo_game_tool->get_move_count( ) }| ).

  IF ls_result-error IS NOT INITIAL.
    cl_demo_output=>write( |Error: { ls_result-error }| ).
  ENDIF.

  " Show signals if any
  DATA(lt_signals) = lo_signal_tool->get_signals( ).
  IF lt_signals IS NOT INITIAL.
    cl_demo_output=>begin_section( |Agent Signals ({ lines( lt_signals ) })| ).
    LOOP AT lt_signals INTO DATA(ls_sig).
      cl_demo_output=>write( |[{ ls_sig-signal }] { ls_sig-message }| ).
    ENDLOOP.
  ENDIF.

  " Show agent's final thoughts
  cl_demo_output=>begin_section( 'Agent Summary' ).
  DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( ls_result-answer ).
  cl_demo_output=>write_html( lv_html ).

  " Show game transcript
  cl_demo_output=>begin_section( 'Game Transcript' ).
  DATA(lv_transcript) = lo_game_tool->get_transcript_text( ).
  IF lv_transcript IS NOT INITIAL.
    cl_demo_output=>write( lv_transcript ).
  ELSE.
    cl_demo_output=>write( '(No moves made)' ).
  ENDIF.

  cl_demo_output=>display( ).
ENDFORM.

*----------------------------------------------------------------------*
FORM build_system_prompt
  USING iv_intro TYPE string
        iv_goal  TYPE string
  CHANGING rv_prompt TYPE string.

  DATA lv_nl TYPE string.
  lv_nl = cl_abap_char_utilities=>newline.

  rv_prompt =
    |You are an AI playing a classic text adventure game.| && lv_nl && lv_nl &&
    |## Your Goal| && lv_nl &&
    |{ iv_goal }| && lv_nl && lv_nl &&
    |## Your Tools| && lv_nl &&
    |1. game - Send commands to the game (look, go north, take lamp, etc.)| && lv_nl &&
    |2. signal - Communicate with the user (DONE, STUCK, BORED, NOTE)| && lv_nl && lv_nl &&
    |## How to Play| && lv_nl &&
    |Use the game tool to send commands. Common commands:| && lv_nl &&
    |- Movement: north, south, east, west, up, down| && lv_nl &&
    |- Look around: look, examine object| && lv_nl &&
    |- Interact: take, drop, open, close, read| && lv_nl &&
    |- Inventory: inventory| && lv_nl && lv_nl &&
    |## Game Introduction| && lv_nl &&
    |{ iv_intro }| && lv_nl && lv_nl &&
    |Begin exploring! Use look to see your surroundings.|.

ENDFORM.
