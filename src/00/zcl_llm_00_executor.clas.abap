CLASS zcl_llm_00_executor DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    TYPES:
      BEGIN OF ts_result,
        success       TYPE abap_bool,
        answer        TYPE string,
        iterations    TYPE i,
        tool_calls    TYPE i,
        error         TYPE string,
      END OF ts_result.

    CLASS-METHODS new
      IMPORTING io_llm      TYPE REF TO zif_llm_00_llm_lazy
                io_registry TYPE REF TO zcl_llm_00_tool_registry
                io_trace    TYPE REF TO zif_llm_00_trace OPTIONAL
      RETURNING VALUE(ro_)  TYPE REF TO zcl_llm_00_executor.

    METHODS constructor
      IMPORTING io_llm      TYPE REF TO zif_llm_00_llm_lazy
                io_registry TYPE REF TO zcl_llm_00_tool_registry
                io_trace    TYPE REF TO zif_llm_00_trace OPTIONAL.

    METHODS run
      IMPORTING iv_prompt         TYPE string
                iv_max_iterations TYPE i DEFAULT 10
      RETURNING VALUE(rs_)        TYPE ts_result.

    METHODS get_trace
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_trace.

  PRIVATE SECTION.
    DATA mo_llm      TYPE REF TO zif_llm_00_llm_lazy.
    DATA mo_registry TYPE REF TO zcl_llm_00_tool_registry.
    DATA mo_trace    TYPE REF TO zif_llm_00_trace.
    DATA mo_caps     TYPE REF TO zif_llm_00_capabilities.
    DATA mv_iterations TYPE i.
    DATA mv_tool_calls TYPE i.

    " Types for Claude response parsing
    TYPES: BEGIN OF ts_content_item,
             type  TYPE string,
             id    TYPE string,
             name  TYPE string,
             text  TYPE string,
             input TYPE REF TO data,
           END OF ts_content_item.
    TYPES tt_content TYPE STANDARD TABLE OF ts_content_item WITH EMPTY KEY.

    TYPES: BEGIN OF ts_claude_response,
             model       TYPE string,
             id          TYPE string,
             type        TYPE string,
             role        TYPE string,
             content     TYPE tt_content,
             stop_reason TYPE string,
           END OF ts_claude_response.

    " Types for OpenAI response parsing
    TYPES: BEGIN OF ts_oai_function,
             name      TYPE string,
             arguments TYPE string,
           END OF ts_oai_function.
    TYPES: BEGIN OF ts_oai_tool_call,
             id       TYPE string,
             type     TYPE string,
             function TYPE ts_oai_function,
           END OF ts_oai_tool_call.
    TYPES tt_oai_tool_calls TYPE STANDARD TABLE OF ts_oai_tool_call WITH EMPTY KEY.

    TYPES: BEGIN OF ts_oai_message,
             role         TYPE string,
             content      TYPE string,
             tool_calls   TYPE tt_oai_tool_calls,
           END OF ts_oai_message.
    TYPES: BEGIN OF ts_oai_choice,
             index         TYPE i,
             message       TYPE ts_oai_message,
             finish_reason TYPE string,
           END OF ts_oai_choice.
    TYPES tt_oai_choices TYPE STANDARD TABLE OF ts_oai_choice WITH EMPTY KEY.

    TYPES: BEGIN OF ts_oai_response,
             id      TYPE string,
             object  TYPE string,
             model   TYPE string,
             choices TYPE tt_oai_choices,
           END OF ts_oai_response.

    METHODS run_claude
      IMPORTING iv_prompt         TYPE string
                iv_max_iterations TYPE i
                iv_tools_json     TYPE string
      RETURNING VALUE(rs_)        TYPE ts_result.

    METHODS run_openai
      IMPORTING iv_prompt         TYPE string
                iv_max_iterations TYPE i
                iv_tools_json     TYPE string
      RETURNING VALUE(rs_)        TYPE ts_result.

    METHODS parse_tool_calls_claude
      IMPORTING iv_ TYPE string
      RETURNING VALUE(rt_) TYPE zif_llm_00_tool=>tt_tool_calls.

    METHODS parse_tool_calls_openai
      IMPORTING iv_ TYPE string
      RETURNING VALUE(rt_) TYPE zif_llm_00_tool=>tt_tool_calls.

    METHODS extract_content_json
      IMPORTING iv_ TYPE string
      RETURNING VALUE(rv_) TYPE string.

    METHODS extract_text_claude
      IMPORTING iv_ TYPE string
      RETURNING VALUE(rv_) TYPE string.

    METHODS extract_text_openai
      IMPORTING iv_ TYPE string
      RETURNING VALUE(rv_) TYPE string.

    METHODS extract_tool_calls_json_openai
      IMPORTING iv_ TYPE string
      RETURNING VALUE(rv_) TYPE string.

ENDCLASS.


CLASS zcl_llm_00_executor IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #( io_llm = io_llm io_registry = io_registry io_trace = io_trace ).
  ENDMETHOD.

  METHOD constructor.
    mo_llm      = io_llm.
    mo_registry = io_registry.
    mo_trace    = io_trace.
    IF mo_trace IS NOT BOUND.
      mo_trace = zcl_llm_00_trace=>new( ).
    ENDIF.
    mo_registry->set_trace( mo_trace ).
    DATA(ls_config) = mo_llm->get_config( ).
    mo_caps = zcl_llm_00_capabilities=>new( ls_config-model_name ).
  ENDMETHOD.

  METHOD run.
    mv_iterations = 0.
    mv_tool_calls = 0.

    mo_trace->in( iv_ = iv_prompt iv_id = 'user' ).

    TRY.
        DATA(ls_caps) = mo_caps->get_capabilities( ).
        DATA lv_tools_json TYPE string.

        " Use appropriate tools format based on model family
        IF ls_caps-model_family = 'claude'.
          lv_tools_json = mo_registry->get_tools_json_claude( ).
          rs_ = run_claude(
            iv_prompt         = iv_prompt
            iv_max_iterations = iv_max_iterations
            iv_tools_json     = lv_tools_json
          ).
        ELSE.
          " OpenAI/GPT format
          lv_tools_json = mo_registry->get_tools_json_openai( ).
          rs_ = run_openai(
            iv_prompt         = iv_prompt
            iv_max_iterations = iv_max_iterations
            iv_tools_json     = lv_tools_json
          ).
        ENDIF.

      CATCH zcx_s INTO DATA(lx_err).
        rs_-success = abap_false.
        rs_-error   = lx_err->get_text( ).
        mo_trace->error( iv_context = 'run' iv_error = rs_-error ).
    ENDTRY.
  ENDMETHOD.

  METHOD run_claude.
    DATA(lo_adapter) = mo_llm->get_payload_adapter( ).
    DATA(lv_use_tools) = xsdbool( mo_caps->supports_tools( ) AND mo_registry->count( ) > 0 ).

    " Build initial messages
    DATA lt_messages TYPE zif_llm_00_types=>tt_message_in.
    APPEND VALUE #( role = 'user' content = iv_prompt ) TO lt_messages.

    DATA lv_resp TYPE string.

    " Agent loop
    WHILE mv_iterations < iv_max_iterations.
      mv_iterations = mv_iterations + 1.

      " Build request
      DATA lo_req TYPE REF TO zif_llm_00_json.
      IF lv_use_tools = abap_true.
        lo_req = lo_adapter->input_with_tools(
          it_msg        = lt_messages
          iv_tools_json = iv_tools_json
        ).
      ELSE.
        lo_req = lo_adapter->input( lt_messages ).
      ENDIF.

      " Call LLM
      DATA(lo_resp) = mo_llm->q( lo_req ).
      lv_resp = mo_llm->a( lo_resp ).
      mo_trace->out( iv_ = lv_resp iv_id = 'assistant' ).

      " Parse response
      DATA ls_response TYPE ts_claude_response.
      zcl_llm_00_json=>from_json( EXPORTING json = lv_resp CHANGING data = ls_response ).

      " Check if tool calls needed
      IF ls_response-stop_reason = 'tool_use' AND lv_use_tools = abap_true.
        DATA(lt_calls) = parse_tool_calls_claude( lv_resp ).

        IF lt_calls IS INITIAL.
          EXIT.
        ENDIF.

        " Add assistant message with tool_use to history
        DATA(lv_content_json) = extract_content_json( lv_resp ).
        APPEND VALUE #( role = 'assistant' content = lv_content_json ) TO lt_messages.

        " Execute tools and build tool_result message
        DATA lt_tool_results TYPE string_table.
        CLEAR lt_tool_results.
        LOOP AT lt_calls INTO DATA(ls_call).
          mv_tool_calls = mv_tool_calls + 1.
          DATA(ls_result) = mo_registry->invoke_call( ls_call ).

          DATA lv_tool_result TYPE string.
          IF ls_result-success = abap_true.
            mo_trace->out( iv_ = ls_result-output iv_id = ls_call-id ).
            lv_tool_result = '{"type":"tool_result","tool_use_id":"' &&
                             ls_call-id && '","content":' &&
                             zcl_llm_00_json=>to_json( ls_result-output ) && '}'.
          ELSE.
            mo_trace->error( iv_context = ls_call-name iv_error = ls_result-error ).
            lv_tool_result = '{"type":"tool_result","tool_use_id":"' &&
                             ls_call-id && '","is_error":true,"content":' &&
                             zcl_llm_00_json=>to_json( ls_result-error ) && '}'.
          ENDIF.
          APPEND lv_tool_result TO lt_tool_results.
        ENDLOOP.

        " Add user message with tool results
        DATA(lv_tool_results_json) = '[' && concat_lines_of( table = lt_tool_results sep = ',' ) && ']'.
        APPEND VALUE #( role = 'user' content = lv_tool_results_json ) TO lt_messages.

      ELSE.
        " No more tool calls - extract final text answer
        rs_-answer = extract_text_claude( lv_resp ).
        EXIT.
      ENDIF.
    ENDWHILE.

    IF mv_iterations >= iv_max_iterations AND rs_-answer IS INITIAL.
      rs_-answer = 'Max iterations reached'.
    ENDIF.

    rs_-success    = abap_true.
    rs_-iterations = mv_iterations.
    rs_-tool_calls = mv_tool_calls.
  ENDMETHOD.

  METHOD run_openai.
    DATA(lo_adapter) = mo_llm->get_payload_adapter( ).
    DATA(lv_use_tools) = xsdbool( mo_caps->supports_tools( ) AND mo_registry->count( ) > 0 ).

    " Build initial messages
    DATA lt_messages TYPE zif_llm_00_types=>tt_message_in.
    APPEND VALUE #( role = 'user' content = iv_prompt ) TO lt_messages.

    DATA lv_resp TYPE string.

    " Agent loop
    WHILE mv_iterations < iv_max_iterations.
      mv_iterations = mv_iterations + 1.

      " Build request
      DATA lo_req TYPE REF TO zif_llm_00_json.
      IF lv_use_tools = abap_true.
        lo_req = lo_adapter->input_with_tools(
          it_msg        = lt_messages
          iv_tools_json = iv_tools_json
        ).
      ELSE.
        lo_req = lo_adapter->input( lt_messages ).
      ENDIF.

      " Call LLM
      DATA(lo_resp) = mo_llm->q( lo_req ).
      lv_resp = mo_llm->a( lo_resp ).
      mo_trace->out( iv_ = lv_resp iv_id = 'assistant' ).

      " Parse response
      DATA ls_response TYPE ts_oai_response.
      zcl_llm_00_json=>from_json( EXPORTING json = lv_resp CHANGING data = ls_response ).

      " Get first choice
      IF ls_response-choices IS INITIAL.
        rs_-answer = 'No response from LLM'.
        EXIT.
      ENDIF.
      DATA(ls_choice) = ls_response-choices[ 1 ].

      " Check if tool calls needed
      IF ls_choice-finish_reason = 'tool_calls' AND lv_use_tools = abap_true.
        DATA(lt_calls) = parse_tool_calls_openai( lv_resp ).

        IF lt_calls IS INITIAL.
          EXIT.
        ENDIF.

        " Add assistant message with tool_calls to history
        " OpenAI format: {"role":"assistant","tool_calls":[...]}
        DATA(lv_tool_calls_json) = extract_tool_calls_json_openai( lv_resp ).
        DATA lv_assistant_msg TYPE string.
        lv_assistant_msg = '{"role":"assistant","tool_calls":' && lv_tool_calls_json && '}'.
        APPEND VALUE #( role = 'assistant' content = lv_assistant_msg ) TO lt_messages.

        " Execute tools and add tool result messages
        LOOP AT lt_calls INTO DATA(ls_call).
          mv_tool_calls = mv_tool_calls + 1.
          DATA(ls_result) = mo_registry->invoke_call( ls_call ).

          " OpenAI format: each tool result is a separate message with role=tool
          DATA lv_tool_msg TYPE string.
          IF ls_result-success = abap_true.
            mo_trace->out( iv_ = ls_result-output iv_id = ls_call-id ).
            lv_tool_msg = '{"role":"tool","tool_call_id":"' && ls_call-id &&
                          '","content":' && zcl_llm_00_json=>to_json( ls_result-output ) && '}'.
          ELSE.
            mo_trace->error( iv_context = ls_call-name iv_error = ls_result-error ).
            lv_tool_msg = '{"role":"tool","tool_call_id":"' && ls_call-id &&
                          '","content":' && zcl_llm_00_json=>to_json( 'Error: ' && ls_result-error ) && '}'.
          ENDIF.
          APPEND VALUE #( role = 'tool' content = lv_tool_msg ) TO lt_messages.
        ENDLOOP.

      ELSE.
        " No more tool calls - extract final text answer
        rs_-answer = extract_text_openai( lv_resp ).
        EXIT.
      ENDIF.
    ENDWHILE.

    IF mv_iterations >= iv_max_iterations AND rs_-answer IS INITIAL.
      rs_-answer = 'Max iterations reached'.
    ENDIF.

    rs_-success    = abap_true.
    rs_-iterations = mv_iterations.
    rs_-tool_calls = mv_tool_calls.
  ENDMETHOD.

  METHOD get_trace.
    ro_ = mo_trace.
  ENDMETHOD.

  METHOD parse_tool_calls_claude.
    DATA: ls_response TYPE ts_claude_response,
          ls_call     TYPE zif_llm_00_tool=>ts_tool_call.

    zcl_llm_00_json=>from_json(
      EXPORTING json = iv_
      CHANGING  data = ls_response
    ).

    LOOP AT ls_response-content INTO DATA(ls_item) WHERE type = 'tool_use'.
      CLEAR ls_call.
      ls_call-id   = ls_item-id.
      ls_call-name = ls_item-name.

      IF ls_item-input IS BOUND.
        ls_call-arguments = zcl_llm_00_json=>to_json( ls_item-input ).
      ELSE.
        ls_call-arguments = '{}'.
      ENDIF.

      IF ls_call-name IS NOT INITIAL.
        APPEND ls_call TO rt_.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD parse_tool_calls_openai.
    DATA: ls_response TYPE ts_oai_response,
          ls_call     TYPE zif_llm_00_tool=>ts_tool_call.

    zcl_llm_00_json=>from_json(
      EXPORTING json = iv_
      CHANGING  data = ls_response
    ).

    IF ls_response-choices IS INITIAL.
      RETURN.
    ENDIF.

    DATA(ls_choice) = ls_response-choices[ 1 ].

    LOOP AT ls_choice-message-tool_calls INTO DATA(ls_tc).
      CLEAR ls_call.
      ls_call-id        = ls_tc-id.
      ls_call-name      = ls_tc-function-name.
      ls_call-arguments = ls_tc-function-arguments.

      IF ls_call-name IS NOT INITIAL.
        APPEND ls_call TO rt_.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD extract_content_json.
    " Extract the content array from Claude response as JSON
    DATA lv_start TYPE i.
    DATA lv_end TYPE i.
    DATA lv_depth TYPE i.

    FIND '"content":' IN iv_ MATCH OFFSET lv_start.
    IF sy-subrc <> 0.
      rv_ = '[]'.
      RETURN.
    ENDIF.

    " Find the opening bracket
    lv_start = lv_start + 10.
    WHILE lv_start < strlen( iv_ ) AND iv_+lv_start(1) <> '['.
      lv_start = lv_start + 1.
    ENDWHILE.

    " Find matching closing bracket
    lv_depth = 1.
    lv_end = lv_start.
    WHILE lv_end < strlen( iv_ ) - 1 AND lv_depth > 0.
      lv_end = lv_end + 1.
      CASE iv_+lv_end(1).
        WHEN '['. lv_depth = lv_depth + 1.
        WHEN ']'. lv_depth = lv_depth - 1.
      ENDCASE.
    ENDWHILE.

    DATA(lv_len) = lv_end - lv_start + 1.
    rv_ = iv_+lv_start(lv_len).
  ENDMETHOD.

  METHOD extract_text_claude.
    DATA ls_response TYPE ts_claude_response.
    zcl_llm_00_json=>from_json(
      EXPORTING json = iv_
      CHANGING  data = ls_response
    ).

    LOOP AT ls_response-content INTO DATA(ls_item) WHERE type = 'text'.
      IF rv_ IS NOT INITIAL.
        rv_ = rv_ && cl_abap_char_utilities=>newline.
      ENDIF.
      rv_ = rv_ && ls_item-text.
    ENDLOOP.

    IF rv_ IS INITIAL.
      rv_ = iv_.
    ENDIF.
  ENDMETHOD.

  METHOD extract_text_openai.
    DATA ls_response TYPE ts_oai_response.
    zcl_llm_00_json=>from_json(
      EXPORTING json = iv_
      CHANGING  data = ls_response
    ).

    IF ls_response-choices IS NOT INITIAL.
      rv_ = ls_response-choices[ 1 ]-message-content.
    ENDIF.

    IF rv_ IS INITIAL.
      rv_ = iv_.
    ENDIF.
  ENDMETHOD.

  METHOD extract_tool_calls_json_openai.
    " Extract tool_calls array from OpenAI response
    DATA lv_start TYPE i.
    DATA lv_end TYPE i.
    DATA lv_depth TYPE i.

    FIND '"tool_calls":' IN iv_ MATCH OFFSET lv_start.
    IF sy-subrc <> 0.
      rv_ = '[]'.
      RETURN.
    ENDIF.

    " Find the opening bracket
    lv_start = lv_start + 13.
    WHILE lv_start < strlen( iv_ ) AND iv_+lv_start(1) <> '['.
      lv_start = lv_start + 1.
    ENDWHILE.

    " Find matching closing bracket
    lv_depth = 1.
    lv_end = lv_start.
    WHILE lv_end < strlen( iv_ ) - 1 AND lv_depth > 0.
      lv_end = lv_end + 1.
      CASE iv_+lv_end(1).
        WHEN '['. lv_depth = lv_depth + 1.
        WHEN ']'. lv_depth = lv_depth - 1.
      ENDCASE.
    ENDWHILE.

    DATA(lv_len) = lv_end - lv_start + 1.
    rv_ = iv_+lv_start(lv_len).
  ENDMETHOD.

ENDCLASS.
