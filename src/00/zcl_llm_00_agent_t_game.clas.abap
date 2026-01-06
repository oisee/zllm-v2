*&---------------------------------------------------------------------*
*& Class ZCL_LLM_00_AGENT_T_GAME
*& Tool for interacting with Z-Machine text adventure games
*& Features: Map tracking, inventory, obstacles, hybrid summarization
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

    TYPES: BEGIN OF ts_map_edge,
             from      TYPE string,
             direction TYPE string,
             to        TYPE string,
           END OF ts_map_edge.
    TYPES tt_map_edges TYPE STANDARD TABLE OF ts_map_edge WITH EMPTY KEY.

    " Structured tracking types
    TYPES: BEGIN OF ts_inventory_item,
             name     TYPE string,
             location TYPE string,
             move     TYPE i,
           END OF ts_inventory_item.
    TYPES tt_inventory TYPE STANDARD TABLE OF ts_inventory_item WITH EMPTY KEY.

    TYPES: BEGIN OF ts_obstacle,
             location      TYPE string,
             description   TYPE string,
             obstacle_type TYPE string,
             move          TYPE i,
           END OF ts_obstacle.
    TYPES tt_obstacles TYPE STANDARD TABLE OF ts_obstacle WITH EMPTY KEY.

    TYPES: BEGIN OF ts_failed_cmd,
             command  TYPE string,
             response TYPE string,
             location TYPE string,
             move     TYPE i,
           END OF ts_failed_cmd.
    TYPES tt_failed_cmds TYPE STANDARD TABLE OF ts_failed_cmd WITH EMPTY KEY.

    METHODS set_zmachine IMPORTING io_zmachine TYPE REF TO zcl_ork_00_zmachine.
    METHODS attach_zmachine IMPORTING io_zmachine TYPE REF TO zcl_ork_00_zmachine.
    METHODS get_output RETURNING VALUE(rv_) TYPE string.
    METHODS is_running RETURNING VALUE(rv_) TYPE abap_bool.
    METHODS get_move_count RETURNING VALUE(rv_) TYPE i.
    METHODS get_transcript RETURNING VALUE(rt_) TYPE tt_transcript.
    METHODS get_transcript_text RETURNING VALUE(rv_) TYPE string.
    METHODS get_context_for_prompt
      IMPORTING iv_recent_moves TYPE i DEFAULT 10
                iv_max_chars    TYPE i DEFAULT 0
      RETURNING VALUE(rv_)      TYPE string.
    METHODS set_intro IMPORTING iv_ TYPE string.
    METHODS get_intro RETURNING VALUE(rv_) TYPE string.
    METHODS compress_history IMPORTING iv_keep_recent TYPE i DEFAULT 5.
    METHODS get_compressed_summary RETURNING VALUE(rv_) TYPE string.
    METHODS get_structured_summary RETURNING VALUE(rv_) TYPE string.
    METHODS get_current_location RETURNING VALUE(rv_) TYPE string.
    METHODS get_map RETURNING VALUE(rt_) TYPE tt_locations.
    METHODS get_map_text RETURNING VALUE(rv_) TYPE string.
    METHODS get_map_edges RETURNING VALUE(rt_) TYPE tt_map_edges.
    METHODS get_inventory RETURNING VALUE(rt_) TYPE tt_inventory.
    METHODS get_obstacles RETURNING VALUE(rt_) TYPE tt_obstacles.
    METHODS get_failed_commands RETURNING VALUE(rt_) TYPE tt_failed_cmds.
    METHODS export_markdown RETURNING VALUE(rv_) TYPE string.
    METHODS export_json RETURNING VALUE(rv_) TYPE string.
    METHODS log_move IMPORTING iv_command TYPE string iv_response TYPE string.
    METHODS set_model_info IMPORTING iv_model_name TYPE string iv_env_file TYPE string.
    METHODS get_visit_trace RETURNING VALUE(rv_) TYPE string.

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
    DATA mv_last_command TYPE string.
    DATA mv_repeat_count TYPE i.
    DATA mv_model_name TYPE string.
    DATA mv_env_file TYPE string.
    DATA mt_inventory TYPE tt_inventory.
    DATA mt_obstacles TYPE tt_obstacles.
    DATA mt_failed_cmds TYPE tt_failed_cmds.
    DATA mt_achievements TYPE string_table.
    CONSTANTS c_max_repeats TYPE i VALUE 2.

    METHODS strip_prompt CHANGING cv_output TYPE string.
    METHODS parse_location IMPORTING iv_response TYPE string RETURNING VALUE(rv_) TYPE string.
    METHODS update_map IMPORTING iv_command TYPE string iv_response TYPE string.
    METHODS is_direction IMPORTING iv_command TYPE string RETURNING VALUE(rv_dir) TYPE string.
    METHODS parse_inventory IMPORTING iv_command TYPE string iv_response TYPE string.
    METHODS parse_obstacles IMPORTING iv_command TYPE string iv_response TYPE string.
    METHODS track_failure IMPORTING iv_command TYPE string iv_response TYPE string.
ENDCLASS.

CLASS zcl_llm_00_agent_t_game IMPLEMENTATION.

  METHOD set_zmachine.
    mo_zmachine = io_zmachine.
    mv_move_count = 0.
    mv_game_ended = abap_false.
    CLEAR: mv_output_buffer, mt_transcript, mv_intro, mv_compressed_summary,
           mv_current_location, mt_locations, mv_last_command, mv_repeat_count,
           mt_inventory, mt_obstacles, mt_failed_cmds, mt_achievements.

    IF mo_zmachine IS BOUND.
      mo_zmachine->run( ).
      DATA(ls_status) = mo_zmachine->get_status( ).
      mv_output_buffer = ls_status-output.
      strip_prompt( CHANGING cv_output = mv_output_buffer ).
      mv_intro = mv_output_buffer.
      mv_current_location = parse_location( mv_output_buffer ).
      IF mv_current_location IS NOT INITIAL.
        APPEND VALUE ts_location(
          name = mv_current_location description = mv_output_buffer
          visit_count = 1 first_visit = 0
        ) TO mt_locations.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD attach_zmachine.
    mo_zmachine = io_zmachine.
    mv_move_count = 0.
    mv_game_ended = abap_false.
    CLEAR: mv_output_buffer, mt_transcript, mv_compressed_summary,
           mv_current_location, mt_locations, mv_last_command, mv_repeat_count,
           mt_inventory, mt_obstacles, mt_failed_cmds, mt_achievements.
    IF mo_zmachine IS BOUND.
      DATA(ls_status) = mo_zmachine->get_status( ).
      mv_game_ended = xsdbool( ls_status-running = abap_false ).
    ENDIF.
  ENDMETHOD.

  METHOD set_model_info.
    mv_model_name = iv_model_name.
    mv_env_file = iv_env_file.
  ENDMETHOD.

  METHOD get_visit_trace.
    DATA lv_prev TYPE string.
    LOOP AT mt_transcript INTO DATA(ls).
      IF ls-location IS NOT INITIAL AND ls-location <> lv_prev.
        IF rv_ IS NOT INITIAL. rv_ = rv_ && ` -> `. ENDIF.
        rv_ = rv_ && ls-location.
        lv_prev = ls-location.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_map_edges.
    LOOP AT mt_locations INTO DATA(ls_loc).
      LOOP AT ls_loc-connections INTO DATA(ls_conn).
        APPEND VALUE ts_map_edge(
          from = ls_loc-name direction = ls_conn-direction to = ls_conn-destination
        ) TO rt_.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_output.
    rv_ = mv_output_buffer. CLEAR mv_output_buffer.
  ENDMETHOD.

  METHOD is_running.
    rv_ = xsdbool( mo_zmachine IS BOUND AND mv_game_ended = abap_false ).
  ENDMETHOD.

  METHOD get_move_count.
    rv_ = mv_move_count.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'game'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Send command to text adventure: north/south/east/west, look, examine, take, open, inventory'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'command' iv_desc = 'Command: look, go north, take lamp, examine X, inventory' ).
  ENDMETHOD.

  METHOD execute.
    IF mo_zmachine IS NOT BOUND. fail( 'No game loaded.' ). RETURN. ENDIF.
    IF mv_game_ended = abap_true. rv_ = '[GAME OVER]'. RETURN. ENDIF.

    DATA(lv_command) = get_arg( 'command' ).
    IF lv_command IS INITIAL. fail( 'Provide a command.' ). RETURN. ENDIF.

    DATA(lv_cmd_upper) = to_upper( lv_command ).
    IF lv_cmd_upper = 'QUIT' OR lv_cmd_upper = 'Q'.
      mv_game_ended = abap_true. rv_ = '[Quit]'. RETURN.
    ENDIF.

    mv_move_count = mv_move_count + 1.
    mo_zmachine->provide_input( lv_command ).
    mo_zmachine->run( ).

    DATA(ls_status) = mo_zmachine->get_status( ).
    DATA(lv_output) = ls_status-output.
    strip_prompt( CHANGING cv_output = lv_output ).

    DATA(lv_cmd_lower) = to_lower( lv_command ).
    IF lv_cmd_lower = mv_last_command.
      mv_repeat_count = mv_repeat_count + 1.
    ELSE.
      mv_last_command = lv_cmd_lower. mv_repeat_count = 1.
    ENDIF.

    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    IF mv_repeat_count > c_max_repeats.
      IF lv_output IS INITIAL OR strlen( lv_output ) < 5.
        lv_output = |[NO RESPONSE] "{ lv_command }" x{ mv_repeat_count }. Try something else.|.
      ELSE.
        lv_output = lv_output && lv_nl && |[REPEATED { mv_repeat_count }x] Try: go <dir>, examine, take.|.
      ENDIF.
    ENDIF.

    IF ls_status-running = abap_false.
      mv_game_ended = abap_true.
      lv_output = lv_output && lv_nl && '[GAME OVER]'.
      APPEND |Game ended at move { mv_move_count }| TO mt_achievements.
    ENDIF.

    mv_output_buffer = lv_output.
    update_map( iv_command = lv_command iv_response = lv_output ).
    parse_inventory( iv_command = lv_command iv_response = lv_output ).
    parse_obstacles( iv_command = lv_command iv_response = lv_output ).
    track_failure( iv_command = lv_command iv_response = lv_output ).

    APPEND VALUE #(
      move = mv_move_count command = lv_command
      response = lv_output location = mv_current_location
    ) TO mt_transcript.

    rv_ = |[Move { mv_move_count }]| && lv_nl && lv_output.
  ENDMETHOD.

  METHOD log_move.
    mv_move_count = mv_move_count + 1.
    update_map( iv_command = iv_command iv_response = iv_response ).
    parse_inventory( iv_command = iv_command iv_response = iv_response ).
    parse_obstacles( iv_command = iv_command iv_response = iv_response ).
    track_failure( iv_command = iv_command iv_response = iv_response ).
    APPEND VALUE #(
      move = mv_move_count command = iv_command
      response = iv_response location = mv_current_location
    ) TO mt_transcript.
  ENDMETHOD.

  METHOD parse_inventory.
    DATA(lv_cmd) = to_lower( iv_command ).
    DATA(lv_resp) = to_lower( iv_response ).

    IF ( lv_cmd CS 'take' OR lv_cmd CS 'get' OR lv_cmd CS 'pick' ) AND
       ( lv_resp CS 'taken' OR lv_resp CS 'ok' OR lv_resp CS 'you have' ).
      DATA(lv_item) = iv_command.
      REPLACE FIRST OCCURRENCE OF REGEX '^(take|get|pick up)\s+' IN lv_item WITH `` IGNORING CASE.
      CONDENSE lv_item.
      IF lv_item IS NOT INITIAL AND NOT line_exists( mt_inventory[ name = lv_item ] ).
        APPEND VALUE ts_inventory_item( name = lv_item location = mv_current_location move = mv_move_count ) TO mt_inventory.
        APPEND |Took { lv_item }| TO mt_achievements.
      ENDIF.
    ENDIF.

    IF lv_cmd CS 'drop' AND ( lv_resp CS 'dropped' OR lv_resp CS 'ok' ).
      DATA(lv_drop) = iv_command.
      REPLACE FIRST OCCURRENCE OF REGEX '^drop\s+' IN lv_drop WITH `` IGNORING CASE.
      DELETE mt_inventory WHERE name = lv_drop.
    ENDIF.
  ENDMETHOD.

  METHOD parse_obstacles.
    DATA(lv_resp) = to_lower( iv_response ).
    DATA(lv_cmd) = to_lower( iv_command ).

    IF lv_resp CS 'locked' OR lv_resp CS 'need a key'.
      IF NOT line_exists( mt_obstacles[ location = mv_current_location obstacle_type = 'locked' ] ).
        APPEND VALUE ts_obstacle(
          location = mv_current_location description = |Locked: { iv_command }|
          obstacle_type = 'locked' move = mv_move_count
        ) TO mt_obstacles.
      ENDIF.
    ENDIF.

    IF lv_resp CS 'troll' OR lv_resp CS 'attacks' OR lv_resp CS 'thief' OR lv_resp CS 'grue'.
      DATA(lv_enemy) = COND string(
        WHEN lv_resp CS 'troll' THEN 'troll'
        WHEN lv_resp CS 'thief' THEN 'thief'
        WHEN lv_resp CS 'grue' THEN 'grue'
        ELSE 'enemy' ).
      IF NOT line_exists( mt_obstacles[ location = mv_current_location obstacle_type = lv_enemy ] ).
        APPEND VALUE ts_obstacle(
          location = mv_current_location description = |Enemy: { lv_enemy }|
          obstacle_type = lv_enemy move = mv_move_count
        ) TO mt_obstacles.
      ENDIF.
    ENDIF.

    IF lv_resp CS 'too dark' OR lv_resp CS 'pitch black'.
      IF NOT line_exists( mt_obstacles[ location = mv_current_location obstacle_type = 'dark' ] ).
        APPEND VALUE ts_obstacle(
          location = mv_current_location description = 'Too dark'
          obstacle_type = 'dark' move = mv_move_count
        ) TO mt_obstacles.
      ENDIF.
    ENDIF.

    IF ( lv_cmd CS 'kill' OR lv_cmd CS 'attack' ) AND
       ( lv_resp CS 'dead' OR lv_resp CS 'defeated' ).
      APPEND |Defeated enemy at { mv_current_location }| TO mt_achievements.
    ENDIF.
    IF ( lv_cmd CS 'unlock' OR lv_cmd CS 'open' ) AND
       ( lv_resp CS 'opens' OR lv_resp CS 'unlocked' OR lv_resp CS 'reveals' ).
      APPEND |Opened at { mv_current_location }| TO mt_achievements.
    ENDIF.
  ENDMETHOD.

  METHOD track_failure.
    DATA(lv_resp) = to_lower( iv_response ).
    IF lv_resp CS 'can''t' OR lv_resp CS 'cannot' OR lv_resp CS 'won''t' OR
       lv_resp CS 'nothing happens' OR lv_resp CS 'don''t see' OR lv_resp CS 'already'.
      DATA(lv_cmd_lower) = to_lower( iv_command ).
      IF NOT line_exists( mt_failed_cmds[ command = lv_cmd_lower location = mv_current_location ] ).
        APPEND VALUE ts_failed_cmd(
          command = lv_cmd_lower response = iv_response
          location = mv_current_location move = mv_move_count
        ) TO mt_failed_cmds.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD get_inventory.
    rt_ = mt_inventory.
  ENDMETHOD.

  METHOD get_obstacles.
    rt_ = mt_obstacles.
  ENDMETHOD.

  METHOD get_failed_commands.
    rt_ = mt_failed_cmds.
  ENDMETHOD.

  METHOD get_structured_summary.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.

    IF mt_inventory IS NOT INITIAL.
      rv_ = |INVENTORY: |.
      LOOP AT mt_inventory INTO DATA(ls_item).
        IF sy-tabix > 1. rv_ = rv_ && ', '. ENDIF.
        rv_ = rv_ && ls_item-name.
      ENDLOOP.
      rv_ = rv_ && lv_nl.
    ENDIF.

    rv_ = rv_ && |EXPLORED: { lines( mt_locations ) } locations|.
    IF mv_current_location IS NOT INITIAL. rv_ = rv_ && | (at { mv_current_location })|. ENDIF.
    rv_ = rv_ && lv_nl.

    IF mt_obstacles IS NOT INITIAL.
      rv_ = rv_ && |OBSTACLES: |.
      LOOP AT mt_obstacles INTO DATA(ls_obs).
        IF sy-tabix > 1. rv_ = rv_ && '; '. ENDIF.
        rv_ = rv_ && |{ ls_obs-obstacle_type }@{ ls_obs-location }|.
      ENDLOOP.
      rv_ = rv_ && lv_nl.
    ENDIF.

    IF mt_achievements IS NOT INITIAL.
      rv_ = rv_ && |DONE: |.
      DATA(lv_cnt) = 0.
      LOOP AT mt_achievements INTO DATA(lv_ach).
        lv_cnt = lv_cnt + 1.
        IF lv_cnt > 5. rv_ = rv_ && |...|. EXIT. ENDIF.
        IF lv_cnt > 1. rv_ = rv_ && '; '. ENDIF.
        rv_ = rv_ && lv_ach.
      ENDLOOP.
      rv_ = rv_ && lv_nl.
    ENDIF.

    IF mt_failed_cmds IS NOT INITIAL.
      rv_ = rv_ && |FAILED: |.
      lv_cnt = 0.
      LOOP AT mt_failed_cmds INTO DATA(ls_fail).
        lv_cnt = lv_cnt + 1.
        IF lv_cnt > 5. rv_ = rv_ && '...'. EXIT. ENDIF.
        IF lv_cnt > 1. rv_ = rv_ && ', '. ENDIF.
        rv_ = rv_ && |"{ ls_fail-command }"|.
      ENDLOOP.
      rv_ = rv_ && lv_nl.
    ENDIF.
  ENDMETHOD.

  METHOD compress_history.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_total) = lines( mt_transcript ).
    IF lv_total <= iv_keep_recent. RETURN. ENDIF.

    DATA(lv_compress_until) = lv_total - iv_keep_recent.

    mv_compressed_summary =
      |[CONTEXT COMPACTED] { lv_compress_until } earlier moves summarized.| && lv_nl &&
      |Refer to STATUS for inventory/achievements. Focus on RECENT MOVES.| && lv_nl && lv_nl &&
      |=== SESSION STATUS ===| && lv_nl && get_structured_summary( ).

    DELETE mt_transcript TO lv_compress_until.
  ENDMETHOD.

  METHOD get_compressed_summary.
    rv_ = mv_compressed_summary.
  ENDMETHOD.

  METHOD is_direction.
    DATA(lv_cmd) = to_lower( iv_command ).
    IF lv_cmd = 'n' OR lv_cmd = 'north' OR lv_cmd CS 'go north'. rv_dir = 'north'.
    ELSEIF lv_cmd = 's' OR lv_cmd = 'south' OR lv_cmd CS 'go south'. rv_dir = 'south'.
    ELSEIF lv_cmd = 'e' OR lv_cmd = 'east' OR lv_cmd CS 'go east'. rv_dir = 'east'.
    ELSEIF lv_cmd = 'w' OR lv_cmd = 'west' OR lv_cmd CS 'go west'. rv_dir = 'west'.
    ELSEIF lv_cmd = 'u' OR lv_cmd = 'up' OR lv_cmd CS 'go up'. rv_dir = 'up'.
    ELSEIF lv_cmd = 'd' OR lv_cmd = 'down' OR lv_cmd CS 'go down'. rv_dir = 'down'.
    ELSEIF lv_cmd = 'ne' OR lv_cmd = 'northeast'. rv_dir = 'northeast'.
    ELSEIF lv_cmd = 'nw' OR lv_cmd = 'northwest'. rv_dir = 'northwest'.
    ELSEIF lv_cmd = 'se' OR lv_cmd = 'southeast'. rv_dir = 'southeast'.
    ELSEIF lv_cmd = 'sw' OR lv_cmd = 'southwest'. rv_dir = 'southwest'.
    ELSEIF lv_cmd CS 'enter' OR lv_cmd CS 'exit'. rv_dir = 'in/out'.
    ENDIF.
  ENDMETHOD.

  METHOD parse_location.
    DATA lt_lines TYPE string_table.
    SPLIT iv_response AT cl_abap_char_utilities=>newline INTO TABLE lt_lines.
    LOOP AT lt_lines INTO DATA(lv_line).
      IF lv_line IS INITIAL. CONTINUE. ENDIF.
      DATA(lv_first) = lv_line+0(1).
      IF lv_first >= 'a' AND lv_first <= 'z'. CONTINUE. ENDIF.
      IF strlen( lv_line ) < 50 AND lv_line NA '.!?'.
        rv_ = lv_line. RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD update_map.
    DATA(lv_resp_lower) = to_lower( iv_response ).
    DATA(lv_direction) = is_direction( iv_command ).
    DATA(lv_blocked) = xsdbool(
      lv_resp_lower CS 'can''t go' OR lv_resp_lower CS 'cannot go' OR
      lv_resp_lower CS 'no exit' OR lv_resp_lower CS 'wall' OR lv_resp_lower CS 'closed'
    ).
    DATA(lv_new_loc) = parse_location( iv_response ).

    IF lv_direction IS NOT INITIAL AND lv_blocked = abap_false AND lv_new_loc IS NOT INITIAL.
      IF mv_current_location IS NOT INITIAL.
        READ TABLE mt_locations WITH KEY name = mv_current_location REFERENCE INTO DATA(lr_from).
        IF sy-subrc = 0 AND NOT line_exists( lr_from->connections[ direction = lv_direction ] ).
          APPEND VALUE #( direction = lv_direction destination = lv_new_loc ) TO lr_from->connections.
        ENDIF.
      ENDIF.
      mv_current_location = lv_new_loc.
      READ TABLE mt_locations WITH KEY name = lv_new_loc REFERENCE INTO DATA(lr_loc).
      IF sy-subrc = 0.
        lr_loc->visit_count = lr_loc->visit_count + 1.
      ELSE.
        APPEND VALUE ts_location( name = lv_new_loc description = iv_response visit_count = 1 first_visit = mv_move_count ) TO mt_locations.
      ENDIF.
    ELSEIF lv_new_loc IS NOT INITIAL AND lv_new_loc <> mv_current_location.
      mv_current_location = lv_new_loc.
      READ TABLE mt_locations WITH KEY name = lv_new_loc REFERENCE INTO lr_loc.
      IF sy-subrc = 0.
        lr_loc->visit_count = lr_loc->visit_count + 1.
      ELSE.
        APPEND VALUE ts_location( name = lv_new_loc description = iv_response visit_count = 1 first_visit = mv_move_count ) TO mt_locations.
      ENDIF.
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
    rv_ = |=== LOCATIONS ({ lines( mt_locations ) }) ===| && lv_nl.
    IF mv_model_name IS NOT INITIAL. rv_ = rv_ && |Model: { mv_model_name }| && lv_nl. ENDIF.
    rv_ = rv_ && lv_nl.

    LOOP AT mt_locations INTO DATA(ls_loc).
      rv_ = rv_ && |[{ ls_loc-name }]|.
      IF ls_loc-name = mv_current_location. rv_ = rv_ && ` <- HERE`. ENDIF.
      rv_ = rv_ && lv_nl && |  Visits: { ls_loc-visit_count }| && lv_nl.
      IF ls_loc-connections IS NOT INITIAL.
        rv_ = rv_ && '  Exits: '.
        LOOP AT ls_loc-connections INTO DATA(ls_conn).
          IF sy-tabix > 1. rv_ = rv_ && ', '. ENDIF.
          rv_ = rv_ && |{ ls_conn-direction }->{ ls_conn-destination }|.
        ENDLOOP.
        rv_ = rv_ && lv_nl.
      ENDIF.
      rv_ = rv_ && lv_nl.
    ENDLOOP.

    DATA(lv_trace) = get_visit_trace( ).
    IF lv_trace IS NOT INITIAL. rv_ = rv_ && |=== PATH ===| && lv_nl && lv_trace && lv_nl. ENDIF.
  ENDMETHOD.

  METHOD export_markdown.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    rv_ = |# Game Session| && lv_nl && lv_nl.
    IF mv_model_name IS NOT INITIAL. rv_ = rv_ && |**Model:** { mv_model_name }| && lv_nl. ENDIF.
    rv_ = rv_ && |**Moves:** { mv_move_count }| && lv_nl && lv_nl.
    rv_ = rv_ && |## Status| && lv_nl && |```| && lv_nl && get_structured_summary( ) && |```| && lv_nl && lv_nl.
    rv_ = rv_ && |## Map| && lv_nl && |```| && lv_nl && get_map_text( ) && |```| && lv_nl && lv_nl.
    rv_ = rv_ && |## Transcript| && lv_nl && lv_nl.
    IF mv_intro IS NOT INITIAL. rv_ = rv_ && |### Start| && lv_nl && |```| && lv_nl && mv_intro && |```| && lv_nl && lv_nl. ENDIF.
    LOOP AT mt_transcript INTO DATA(ls).
      rv_ = rv_ && |### Move { ls-move }| && lv_nl && |> { ls-command }| && lv_nl && |```| && lv_nl && ls-response && |```| && lv_nl && lv_nl.
    ENDLOOP.
  ENDMETHOD.

  METHOD export_json.
    DATA: BEGIN OF ls_export,
            model_name   TYPE string,
            move_count   TYPE i,
            location     TYPE string,
            visit_trace  TYPE string,
            inventory    TYPE tt_inventory,
            obstacles    TYPE tt_obstacles,
            achievements TYPE string_table,
            transcript   TYPE tt_transcript,
            locations    TYPE tt_locations,
            map_edges    TYPE tt_map_edges,
          END OF ls_export.
    ls_export-model_name = mv_model_name.
    ls_export-move_count = mv_move_count.
    ls_export-location = mv_current_location.
    ls_export-visit_trace = get_visit_trace( ).
    ls_export-inventory = mt_inventory.
    ls_export-obstacles = mt_obstacles.
    ls_export-achievements = mt_achievements.
    ls_export-transcript = mt_transcript.
    ls_export-locations = mt_locations.
    ls_export-map_edges = get_map_edges( ).
    rv_ = /ui2/cl_json=>serialize( data = ls_export pretty_name = /ui2/cl_json=>pretty_mode-low_case ).
  ENDMETHOD.

  METHOD get_transcript.
    rt_ = mt_transcript.
  ENDMETHOD.

  METHOD get_transcript_text.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    LOOP AT mt_transcript INTO DATA(ls).
      rv_ = rv_ && |> { ls-command }| && lv_nl && ls-response && lv_nl && lv_nl.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_intro.
    mv_intro = iv_.
  ENDMETHOD.

  METHOD get_intro.
    rv_ = mv_intro.
  ENDMETHOD.

  METHOD get_context_for_prompt.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_total) = lines( mt_transcript ).

    " Recent moves (never truncated)
    DATA(lv_recent_start) = COND i( WHEN lv_total > iv_recent_moves AND iv_recent_moves > 0
                                    THEN lv_total - iv_recent_moves + 1 ELSE 1 ).
    DATA lv_recent TYPE string.
    IF lv_total > 0.
      lv_recent = |=== RECENT MOVES ===| && lv_nl.
      LOOP AT mt_transcript INTO DATA(ls) FROM lv_recent_start.
        lv_recent = lv_recent && |--- Move { ls-move } ---| && lv_nl && |> { ls-command }| && lv_nl && ls-response && lv_nl && lv_nl.
      ENDLOOP.
    ENDIF.

    " Header with structured summary
    DATA(lv_header) = |=== GAME STATUS ===| && lv_nl && get_structured_summary( ) && lv_nl.
    IF mv_intro IS NOT INITIAL. lv_header = lv_header && |=== START ===| && lv_nl && mv_intro && lv_nl && lv_nl. ENDIF.
    IF mv_compressed_summary IS NOT INITIAL. lv_header = lv_header && mv_compressed_summary && lv_nl. ENDIF.

    " Earlier moves
    DATA lv_earlier TYPE string.
    DATA(lv_old_count) = lv_recent_start - 1.
    IF lv_old_count > 0 AND mv_compressed_summary IS INITIAL.
      lv_earlier = |=== EARLIER ({ lv_old_count }) ===| && lv_nl.
      LOOP AT mt_transcript INTO DATA(ls_old) TO lv_old_count.
        lv_earlier = lv_earlier && |{ ls_old-move }. { ls_old-command }| && lv_nl.
      ENDLOOP.
    ENDIF.

    " Truncate earlier if needed
    IF iv_max_chars > 0.
      DATA(lv_used) = strlen( lv_header ) + strlen( lv_recent ).
      DATA(lv_avail) = iv_max_chars - lv_used - 50.
      IF lv_avail > 0 AND strlen( lv_earlier ) > lv_avail.
        DATA(lv_skip) = strlen( lv_earlier ) - lv_avail.
        lv_earlier = |[...{ lv_skip } chars skipped...]| && lv_nl && lv_earlier+lv_skip.
      ELSEIF lv_avail <= 0.
        lv_earlier = |[{ lv_old_count } earlier moves omitted]| && lv_nl.
      ENDIF.
    ENDIF.

    rv_ = lv_header && lv_earlier && lv_recent.
  ENDMETHOD.

  METHOD strip_prompt.
    DATA lt_lines TYPE string_table.
    IF cv_output IS INITIAL. RETURN. ENDIF.
    SPLIT cv_output AT cl_abap_char_utilities=>newline INTO TABLE lt_lines.
    WHILE lines( lt_lines ) > 0.
      DATA(lv_idx) = lines( lt_lines ).
      IF lt_lines[ lv_idx ] = '>' OR lt_lines[ lv_idx ] IS INITIAL.
        DELETE lt_lines INDEX lv_idx.
      ELSE. EXIT.
      ENDIF.
    ENDWHILE.
    CLEAR cv_output.
    LOOP AT lt_lines INTO DATA(lv_line).
      IF sy-tabix > 1. cv_output = cv_output && cl_abap_char_utilities=>newline. ENDIF.
      cv_output = cv_output && lv_line.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
