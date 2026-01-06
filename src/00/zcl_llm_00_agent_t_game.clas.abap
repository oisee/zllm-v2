*&---------------------------------------------------------------------*
*& Class ZCL_LLM_00_AGENT_T_GAME
*& Tool for interacting with Z-Machine text adventure games
*& Allows AI agent to play interactive fiction
*&---------------------------------------------------------------------*
CLASS zcl_llm_00_agent_t_game DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES: BEGIN OF ts_transcript_entry,
             move     TYPE i,
             command  TYPE string,
             response TYPE string,
             location TYPE string,
           END OF ts_transcript_entry.
    TYPES tt_transcript TYPE STANDARD TABLE OF ts_transcript_entry WITH EMPTY KEY.

    TYPES: BEGIN OF ts_connection,
             direction   TYPE string,
             destination TYPE string,
           END OF ts_connection.
    TYPES tt_connections TYPE STANDARD TABLE OF ts_connection WITH EMPTY KEY.

    TYPES: BEGIN OF ts_location,
             name        TYPE string,
             description TYPE string,
             items       TYPE string_table,
             connections TYPE tt_connections,
             visit_count TYPE i,
             first_visit TYPE i,
           END OF ts_location.
    TYPES tt_locations TYPE STANDARD TABLE OF ts_location WITH KEY name.

    "! Set the Z-Machine instance for the game (runs initial output)
    METHODS set_zmachine
      IMPORTING io_zmachine TYPE REF TO zcl_ork_00_zmachine.

    "! Attach to an already-initialized Z-Machine (no run, no intro capture)
    METHODS attach_zmachine
      IMPORTING io_zmachine TYPE REF TO zcl_ork_00_zmachine.

    "! Get the current game output (clears buffer)
    METHODS get_output
      RETURNING VALUE(rv_) TYPE string.

    "! Check if game is still running
    METHODS is_running
      RETURNING VALUE(rv_) TYPE abap_bool.

    "! Get move count
    METHODS get_move_count
      RETURNING VALUE(rv_) TYPE i.

    "! Get full transcript
    METHODS get_transcript
      RETURNING VALUE(rt_) TYPE tt_transcript.

    "! Get transcript as text
    METHODS get_transcript_text
      RETURNING VALUE(rv_) TYPE string.

    "! Get formatted context for AI prompt with compression
    METHODS get_context_for_prompt
      IMPORTING iv_recent_moves TYPE i DEFAULT 10
                iv_max_chars    TYPE i DEFAULT 0
      RETURNING VALUE(rv_)      TYPE string.

    "! Set/get intro text (initial game output)
    METHODS set_intro IMPORTING iv_ TYPE string.
    METHODS get_intro RETURNING VALUE(rv_) TYPE string.

    "! Compress old moves into summary, keep recent N
    METHODS compress_history IMPORTING iv_keep_recent TYPE i DEFAULT 5.

    "! Get the compressed summary
    METHODS get_compressed_summary RETURNING VALUE(rv_) TYPE string.

    "! Get current location name
    METHODS get_current_location RETURNING VALUE(rv_) TYPE string.

    "! Get all discovered locations (map)
    METHODS get_map RETURNING VALUE(rt_) TYPE tt_locations.

    "! Get map as ASCII text
    METHODS get_map_text RETURNING VALUE(rv_) TYPE string.

    "! Export full session as markdown
    METHODS export_markdown RETURNING VALUE(rv_) TYPE string.

    "! Export full session as JSON
    METHODS export_json RETURNING VALUE(rv_) TYPE string.

    "! Log a move from external source (for player tracking)
    METHODS log_move
      IMPORTING iv_command  TYPE string
                iv_response TYPE string.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    DATA mo_zmachine TYPE REF TO zcl_ork_00_zmachine.
    DATA mv_output_buffer TYPE string.
    DATA mv_move_count TYPE i.
    DATA mv_game_ended TYPE abap_bool.
    DATA mt_transcript TYPE tt_transcript.
    DATA mv_intro TYPE string.
    DATA mv_compressed_summary TYPE string.
    DATA mv_current_location TYPE string.
    DATA mt_locations TYPE tt_locations.
    DATA mv_last_direction TYPE string.
    DATA mv_last_command TYPE string.
    DATA mv_repeat_count TYPE i.
    CONSTANTS c_max_repeats TYPE i VALUE 2.

    METHODS strip_prompt
      CHANGING cv_output TYPE string.

    METHODS parse_location
      IMPORTING iv_response TYPE string
      RETURNING VALUE(rv_)  TYPE string.

    METHODS update_map
      IMPORTING iv_command  TYPE string
                iv_response TYPE string.

    METHODS is_direction
      IMPORTING iv_command    TYPE string
      RETURNING VALUE(rv_dir) TYPE string.

ENDCLASS.

CLASS zcl_llm_00_agent_t_game IMPLEMENTATION.

  METHOD set_zmachine.
    mo_zmachine = io_zmachine.
    mv_move_count = 0.
    mv_game_ended = abap_false.
    CLEAR: mv_output_buffer, mt_transcript, mv_intro, mv_compressed_summary,
           mv_current_location, mt_locations, mv_last_direction,
           mv_last_command, mv_repeat_count.

    " Run initial game output (intro text)
    IF mo_zmachine IS BOUND.
      mo_zmachine->run( ).
      DATA(ls_status) = mo_zmachine->get_status( ).
      mv_output_buffer = ls_status-output.
      strip_prompt( CHANGING cv_output = mv_output_buffer ).
      mv_intro = mv_output_buffer.

      " Parse initial location
      mv_current_location = parse_location( mv_output_buffer ).
      IF mv_current_location IS NOT INITIAL.
        APPEND VALUE ts_location(
          name        = mv_current_location
          description = mv_output_buffer
          visit_count = 1
          first_visit = 0
        ) TO mt_locations.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD attach_zmachine.
    mo_zmachine = io_zmachine.
    mv_move_count = 0.
    mv_game_ended = abap_false.
    CLEAR: mv_output_buffer, mt_transcript, mv_compressed_summary,
           mv_current_location, mt_locations, mv_last_direction,
           mv_last_command, mv_repeat_count.

    IF mo_zmachine IS BOUND.
      DATA(ls_status) = mo_zmachine->get_status( ).
      mv_game_ended = xsdbool( ls_status-running = abap_false ).
    ENDIF.
  ENDMETHOD.

  METHOD get_output.
    rv_ = mv_output_buffer.
    CLEAR mv_output_buffer.
  ENDMETHOD.

  METHOD is_running.
    IF mo_zmachine IS NOT BOUND.
      rv_ = abap_false.
      RETURN.
    ENDIF.
    rv_ = xsdbool( mv_game_ended = abap_false ).
  ENDMETHOD.

  METHOD get_move_count.
    rv_ = mv_move_count.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'game'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Send a command to the text adventure game. ' &&
          'The game responds to natural language commands like: ' &&
          'north, south, east, west, look, examine <object>, take <object>, ' &&
          'open <object>, inventory, etc. ' &&
          'Explore the world, solve puzzles, and try to complete the adventure!'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'command'
               iv_desc = 'The command to send to the game. Examples: look, go north, take lamp, examine mailbox, inventory, help, quit' ).
  ENDMETHOD.

  METHOD execute.
    DATA lv_command TYPE string.

    IF mo_zmachine IS NOT BOUND.
      fail( 'No game loaded. Z-Machine not initialized.' ).
      RETURN.
    ENDIF.

    IF mv_game_ended = abap_true.
      rv_ = '[GAME OVER] The game has ended. No more commands accepted.'.
      RETURN.
    ENDIF.

    lv_command = get_arg( 'command' ).
    IF lv_command IS INITIAL.
      fail( 'Please provide a command to send to the game.' ).
      RETURN.
    ENDIF.

    DATA(lv_cmd_upper) = to_upper( lv_command ).
    IF lv_cmd_upper = 'QUIT' OR lv_cmd_upper = 'Q'.
      mv_game_ended = abap_true.
      rv_ = '[You have quit the game.]'.
      RETURN.
    ENDIF.

    mv_move_count = mv_move_count + 1.

    mo_zmachine->provide_input( lv_command ).
    mo_zmachine->run( ).

    DATA(ls_status) = mo_zmachine->get_status( ).
    DATA(lv_output) = ls_status-output.
    strip_prompt( CHANGING cv_output = lv_output ).

    " Loop detection - check for empty/repeated responses (not command)
    DATA(lv_cmd_lower) = to_lower( lv_command ).
    IF lv_output IS INITIAL OR strlen( lv_output ) < 5.
      " Empty or very short response
      IF lv_cmd_lower = mv_last_command.
        mv_repeat_count = mv_repeat_count + 1.
        IF mv_repeat_count > c_max_repeats.
          lv_output = |[NO RESPONSE] Command "{ lv_command }" gave no output { mv_repeat_count } times. | &&
                      |Try something different: look, inventory, go <direction>, or examine <object>.|.
        ENDIF.
      ELSE.
        mv_last_command = lv_cmd_lower.
        mv_repeat_count = 1.
      ENDIF.
    ELSE.
      " Got valid response - reset counter
      mv_last_command = lv_cmd_lower.
      mv_repeat_count = 0.
    ENDIF.

    IF ls_status-running = abap_false.
      mv_game_ended = abap_true.
      lv_output = lv_output && cl_abap_char_utilities=>newline && '[GAME OVER]'.
    ENDIF.

    mv_output_buffer = lv_output.

    " Update map tracking
    update_map( iv_command = lv_command iv_response = lv_output ).

    APPEND VALUE #(
      move     = mv_move_count
      command  = lv_command
      response = lv_output
      location = mv_current_location
    ) TO mt_transcript.

    rv_ = |[Move { mv_move_count }]| && cl_abap_char_utilities=>newline && lv_output.
  ENDMETHOD.

  METHOD log_move.
    " Log a move from external source (player mode)
    mv_move_count = mv_move_count + 1.
    update_map( iv_command = iv_command iv_response = iv_response ).

    APPEND VALUE #(
      move     = mv_move_count
      command  = iv_command
      response = iv_response
      location = mv_current_location
    ) TO mt_transcript.
  ENDMETHOD.

  METHOD is_direction.
    DATA(lv_cmd) = to_lower( iv_command ).

    " Check for direction commands
    IF lv_cmd = 'n' OR lv_cmd = 'north' OR lv_cmd CS 'go north'.
      rv_dir = 'north'.
    ELSEIF lv_cmd = 's' OR lv_cmd = 'south' OR lv_cmd CS 'go south'.
      rv_dir = 'south'.
    ELSEIF lv_cmd = 'e' OR lv_cmd = 'east' OR lv_cmd CS 'go east'.
      rv_dir = 'east'.
    ELSEIF lv_cmd = 'w' OR lv_cmd = 'west' OR lv_cmd CS 'go west'.
      rv_dir = 'west'.
    ELSEIF lv_cmd = 'u' OR lv_cmd = 'up' OR lv_cmd CS 'go up'.
      rv_dir = 'up'.
    ELSEIF lv_cmd = 'd' OR lv_cmd = 'down' OR lv_cmd CS 'go down'.
      rv_dir = 'down'.
    ELSEIF lv_cmd = 'ne' OR lv_cmd = 'northeast'.
      rv_dir = 'northeast'.
    ELSEIF lv_cmd = 'nw' OR lv_cmd = 'northwest'.
      rv_dir = 'northwest'.
    ELSEIF lv_cmd = 'se' OR lv_cmd = 'southeast'.
      rv_dir = 'southeast'.
    ELSEIF lv_cmd = 'sw' OR lv_cmd = 'southwest'.
      rv_dir = 'southwest'.
    ELSEIF lv_cmd CS 'enter' OR lv_cmd CS 'exit'.
      rv_dir = 'in/out'.
    ENDIF.
  ENDMETHOD.

  METHOD parse_location.
    " Extract room name (usually first non-empty line)
    DATA lt_lines TYPE string_table.
    SPLIT iv_response AT cl_abap_char_utilities=>newline INTO TABLE lt_lines.

    LOOP AT lt_lines INTO DATA(lv_line).
      " Skip empty lines
      IF lv_line IS INITIAL.
        CONTINUE.
      ENDIF.
      " Skip lines that look like descriptions (lowercase start or long)
      DATA(lv_first_char) = lv_line+0(1).
      IF lv_first_char >= 'a' AND lv_first_char <= 'z'.
        CONTINUE.
      ENDIF.
      " Room names are typically short, capitalized titles
      IF strlen( lv_line ) < 50 AND lv_line NA '.!?'.
        rv_ = lv_line.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD update_map.
    DATA(lv_resp_lower) = to_lower( iv_response ).
    DATA(lv_direction) = is_direction( iv_command ).

    " Check if movement was blocked
    DATA(lv_blocked) = xsdbool(
      lv_resp_lower CS 'can''t go' OR
      lv_resp_lower CS 'cannot go' OR
      lv_resp_lower CS 'you can''t' OR
      lv_resp_lower CS 'no exit' OR
      lv_resp_lower CS 'there is no' OR
      lv_resp_lower CS 'wall' OR
      lv_resp_lower CS 'closed'
    ).

    " Parse new location
    DATA(lv_new_location) = parse_location( iv_response ).

    " If we moved successfully
    IF lv_direction IS NOT INITIAL AND lv_blocked = abap_false AND lv_new_location IS NOT INITIAL.
      " Add connection from previous location
      IF mv_current_location IS NOT INITIAL.
        READ TABLE mt_locations WITH KEY name = mv_current_location REFERENCE INTO DATA(lr_from).
        IF sy-subrc = 0.
          IF NOT line_exists( lr_from->connections[ direction = lv_direction ] ).
            APPEND VALUE #( direction = lv_direction destination = lv_new_location ) TO lr_from->connections.
          ENDIF.
        ENDIF.
      ENDIF.

      " Update current location
      mv_current_location = lv_new_location.

      " Add or update location
      READ TABLE mt_locations WITH KEY name = lv_new_location REFERENCE INTO DATA(lr_loc).
      IF sy-subrc = 0.
        lr_loc->visit_count = lr_loc->visit_count + 1.
      ELSE.
        APPEND VALUE ts_location(
          name        = lv_new_location
          description = iv_response
          visit_count = 1
          first_visit = mv_move_count
        ) TO mt_locations.
      ENDIF.

    ELSEIF lv_new_location IS NOT INITIAL AND lv_new_location <> mv_current_location.
      " Location changed without explicit direction (teleport, etc.)
      mv_current_location = lv_new_location.
      READ TABLE mt_locations WITH KEY name = lv_new_location REFERENCE INTO lr_loc.
      IF sy-subrc = 0.
        lr_loc->visit_count = lr_loc->visit_count + 1.
      ELSE.
        APPEND VALUE ts_location(
          name        = lv_new_location
          description = iv_response
          visit_count = 1
          first_visit = mv_move_count
        ) TO mt_locations.
      ENDIF.
    ENDIF.

    " Track items taken
    DATA(lv_cmd_lower) = to_lower( iv_command ).
    IF ( lv_cmd_lower CS 'take' OR lv_cmd_lower CS 'get' ) AND
       ( lv_resp_lower CS 'taken' OR lv_resp_lower CS 'ok' ).
      " Item was taken - could track inventory here
    ENDIF.
  ENDMETHOD.

  METHOD get_current_location.
    rv_ = mv_current_location.
  ENDMETHOD.

  METHOD get_map.
    rt_ = mt_locations.
  ENDMETHOD.

  METHOD get_map_text.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.

    rv_ = |=== EXPLORED LOCATIONS ({ lines( mt_locations ) }) ===| && lv_nl && lv_nl.

    LOOP AT mt_locations INTO DATA(ls_loc).
      rv_ = rv_ && |[{ ls_loc-name }]|.
      IF ls_loc-name = mv_current_location.
        rv_ = rv_ && | <- YOU ARE HERE|.
      ENDIF.
      rv_ = rv_ && lv_nl.

      rv_ = rv_ && |  Visits: { ls_loc-visit_count }|.
      IF ls_loc-first_visit > 0.
        rv_ = rv_ && | (first: move { ls_loc-first_visit })|.
      ENDIF.
      rv_ = rv_ && lv_nl.

      IF ls_loc-connections IS NOT INITIAL.
        rv_ = rv_ && '  Exits: '.
        LOOP AT ls_loc-connections INTO DATA(ls_conn).
          IF sy-tabix > 1. rv_ = rv_ && ', '. ENDIF.
          rv_ = rv_ && |{ ls_conn-direction } -> { ls_conn-destination }|.
        ENDLOOP.
        rv_ = rv_ && lv_nl.
      ENDIF.

      rv_ = rv_ && lv_nl.
    ENDLOOP.
  ENDMETHOD.

  METHOD export_markdown.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.

    " Header
    rv_ = |# Game Session Transcript| && lv_nl && lv_nl.
    rv_ = rv_ && |**Moves:** { mv_move_count }| && lv_nl.
    rv_ = rv_ && |**Locations Discovered:** { lines( mt_locations ) }| && lv_nl.
    IF mv_current_location IS NOT INITIAL.
      rv_ = rv_ && |**Final Location:** { mv_current_location }| && lv_nl.
    ENDIF.
    rv_ = rv_ && lv_nl.

    " Map
    rv_ = rv_ && |## Map| && lv_nl && lv_nl.
    rv_ = rv_ && |```| && lv_nl.
    rv_ = rv_ && get_map_text( ).
    rv_ = rv_ && |```| && lv_nl && lv_nl.

    " Transcript
    rv_ = rv_ && |## Transcript| && lv_nl && lv_nl.

    IF mv_intro IS NOT INITIAL.
      rv_ = rv_ && |### Game Start| && lv_nl && lv_nl.
      rv_ = rv_ && |```| && lv_nl && mv_intro && lv_nl && |```| && lv_nl && lv_nl.
    ENDIF.

    LOOP AT mt_transcript INTO DATA(ls_entry).
      rv_ = rv_ && |### Move { ls_entry-move }|.
      IF ls_entry-location IS NOT INITIAL.
        rv_ = rv_ && | ({ ls_entry-location })|.
      ENDIF.
      rv_ = rv_ && lv_nl && lv_nl.

      rv_ = rv_ && |**>** `{ ls_entry-command }`| && lv_nl && lv_nl.
      rv_ = rv_ && |```| && lv_nl && ls_entry-response && lv_nl && |```| && lv_nl && lv_nl.
    ENDLOOP.
  ENDMETHOD.

  METHOD export_json.
    DATA: BEGIN OF ls_export,
            move_count       TYPE i,
            locations_count  TYPE i,
            current_location TYPE string,
            intro            TYPE string,
            transcript       TYPE tt_transcript,
            locations        TYPE tt_locations,
          END OF ls_export.

    ls_export-move_count = mv_move_count.
    ls_export-locations_count = lines( mt_locations ).
    ls_export-current_location = mv_current_location.
    ls_export-intro = mv_intro.
    ls_export-transcript = mt_transcript.
    ls_export-locations = mt_locations.

    rv_ = /ui2/cl_json=>serialize( data = ls_export pretty_name = /ui2/cl_json=>pretty_mode-low_case ).
  ENDMETHOD.

  METHOD get_transcript.
    rt_ = mt_transcript.
  ENDMETHOD.

  METHOD get_transcript_text.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    LOOP AT mt_transcript INTO DATA(ls_entry).
      rv_ = rv_ && |> { ls_entry-command }| && lv_nl.
      rv_ = rv_ && ls_entry-response && lv_nl && lv_nl.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_intro.
    mv_intro = iv_.
  ENDMETHOD.

  METHOD get_intro.
    rv_ = mv_intro.
  ENDMETHOD.

  METHOD get_compressed_summary.
    rv_ = mv_compressed_summary.
  ENDMETHOD.

  METHOD compress_history.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_total) = lines( mt_transcript ).

    IF lv_total <= iv_keep_recent.
      RETURN.
    ENDIF.

    DATA(lv_compress_until) = lv_total - iv_keep_recent.
    DATA lv_summary TYPE string.
    DATA lt_locations TYPE string_table.
    DATA lt_actions TYPE string_table.

    LOOP AT mt_transcript INTO DATA(ls_entry) TO lv_compress_until.
      " Track locations visited
      IF ls_entry-location IS NOT INITIAL.
        IF NOT line_exists( lt_locations[ table_line = ls_entry-location ] ).
          APPEND ls_entry-location TO lt_locations.
        ENDIF.
      ENDIF.

      DATA(lv_resp_lower) = to_lower( ls_entry-response ).
      DATA(lv_cmd_lower) = to_lower( ls_entry-command ).

      " Track items taken
      IF lv_cmd_lower CS 'take' OR lv_cmd_lower CS 'get'.
        IF lv_resp_lower CS 'taken' OR lv_resp_lower CS 'ok'.
          APPEND |Took: { ls_entry-command }| TO lt_actions.
        ENDIF.
      ENDIF.

      " Track significant actions
      IF lv_cmd_lower CS 'open' AND ( lv_resp_lower CS 'open' OR lv_resp_lower CS 'reveal' ).
        APPEND |Opened something (move { ls_entry-move })| TO lt_actions.
      ENDIF.
    ENDLOOP.

    " Build summary
    IF lt_locations IS NOT INITIAL.
      lv_summary = 'Visited: '.
      LOOP AT lt_locations INTO DATA(lv_loc2).
        IF sy-tabix > 1. lv_summary = lv_summary && ', '. ENDIF.
        lv_summary = lv_summary && lv_loc2.
      ENDLOOP.
    ENDIF.
    IF lt_actions IS NOT INITIAL.
      IF lv_summary IS NOT INITIAL.
        lv_summary = lv_summary && lv_nl.
      ENDIF.
      lv_summary = lv_summary && 'Actions: '.
      LOOP AT lt_actions INTO DATA(lv_act).
        IF sy-tabix > 1. lv_summary = lv_summary && '; '. ENDIF.
        lv_summary = lv_summary && lv_act.
      ENDLOOP.
    ENDIF.

    IF lv_summary IS INITIAL.
      lv_summary = |Explored for { lv_compress_until } moves.|.
    ENDIF.

    mv_compressed_summary = lv_summary.
    DELETE mt_transcript TO lv_compress_until.
  ENDMETHOD.

  METHOD get_context_for_prompt.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_total) = lines( mt_transcript ).

    " Start with intro
    IF mv_intro IS NOT INITIAL.
      rv_ = |=== GAME START ===| && lv_nl && mv_intro && lv_nl && lv_nl.
    ENDIF.

    " Add compressed summary
    IF mv_compressed_summary IS NOT INITIAL.
      rv_ = rv_ && |=== EARLIER (compressed) ===| && lv_nl.
      rv_ = rv_ && mv_compressed_summary && lv_nl && lv_nl.
    ENDIF.

    " Determine recent vs old
    DATA(lv_recent_start) = 1.
    IF lv_total > iv_recent_moves AND iv_recent_moves > 0.
      lv_recent_start = lv_total - iv_recent_moves + 1.

      DATA(lv_old_count) = lv_recent_start - 1.
      IF lv_old_count > 0 AND mv_compressed_summary IS INITIAL.
        rv_ = rv_ && |=== EARLIER ({ lv_old_count } moves) ===| && lv_nl.
        LOOP AT mt_transcript INTO DATA(ls_old) TO lv_old_count.
          rv_ = rv_ && |{ ls_old-move }. { ls_old-command }| && lv_nl.
        ENDLOOP.
        rv_ = rv_ && lv_nl.
      ENDIF.
    ENDIF.

    " Show recent moves in detail
    IF lv_total > 0.
      rv_ = rv_ && |=== RECENT MOVES ===| && lv_nl.
      LOOP AT mt_transcript INTO DATA(ls_entry) FROM lv_recent_start.
        rv_ = rv_ && |--- Move { ls_entry-move } ---| && lv_nl.
        rv_ = rv_ && |> { ls_entry-command }| && lv_nl.
        rv_ = rv_ && ls_entry-response && lv_nl && lv_nl.
      ENDLOOP.
    ENDIF.

    " Apply max_chars limit
    IF iv_max_chars > 0 AND strlen( rv_ ) > iv_max_chars.
      rv_ = rv_+0(iv_max_chars) && lv_nl && |[...truncated...]|.
    ENDIF.
  ENDMETHOD.

  METHOD strip_prompt.
    DATA lt_lines TYPE string_table.

    IF cv_output IS INITIAL.
      RETURN.
    ENDIF.

    SPLIT cv_output AT cl_abap_char_utilities=>newline INTO TABLE lt_lines.

    WHILE lines( lt_lines ) > 0.
      DATA(lv_last_idx) = lines( lt_lines ).
      DATA(lv_last) = lt_lines[ lv_last_idx ].
      IF lv_last = '>' OR lv_last IS INITIAL.
        DELETE lt_lines INDEX lv_last_idx.
      ELSE.
        EXIT.
      ENDIF.
    ENDWHILE.

    CLEAR cv_output.
    LOOP AT lt_lines INTO DATA(lv_line).
      IF sy-tabix > 1.
        cv_output = cv_output && cl_abap_char_utilities=>newline.
      ENDIF.
      cv_output = cv_output && lv_line.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
