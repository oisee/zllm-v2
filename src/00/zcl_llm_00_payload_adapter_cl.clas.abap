CLASS zcl_llm_00_payload_adapter_cl DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    INTERFACES zif_llm_00_payload_adapter .

    CLASS-METHODS new
      IMPORTING
        !io_llm    TYPE REF TO zif_llm_00_llm_lazy
      RETURNING
        VALUE(ro_) TYPE REF TO zif_llm_00_payload_adapter .

  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA: mo_llm    TYPE REF TO zif_llm_00_llm_lazy.
    DATA: ms_config TYPE zif_llm_00_llm_lazy=>ts_llm_config.

    METHODS constructor
      IMPORTING
        !io_llm TYPE REF TO zif_llm_00_llm_lazy.
ENDCLASS.



CLASS zcl_llm_00_payload_adapter_cl IMPLEMENTATION.


  METHOD constructor.
    mo_llm = io_llm.
    ms_config = io_llm->get_config( ).
  ENDMETHOD.


  METHOD new.
    ro_ = NEW zcl_llm_00_payload_adapter_cl( io_llm ).
  ENDMETHOD.


  METHOD zif_llm_00_payload_adapter~input.
    " ──────────────────────────────────────────────────────────────
    " Transform ABAP messages to Claude Messages API format
    " ──────────────────────────────────────────────────────────────

    " Separate system message from conversation
    DATA: lv_system  TYPE string,
          lt_messages TYPE zcl_llm_00_claude_in=>tt_claude_message.

    LOOP AT it_msg INTO DATA(ls_msg).
      CASE ls_msg-role.
        WHEN 'system'.
          " Claude uses separate 'system' field, not in messages array
          IF lv_system IS INITIAL.
            lv_system = ls_msg-content.
          ELSE.
            " Concatenate multiple system messages
            lv_system = |{ lv_system }\n\n{ ls_msg-content }|.
          ENDIF.

        WHEN 'user' OR 'assistant'.
          " Add to messages array
          APPEND VALUE #(
            role    = ls_msg-role
            content = ls_msg-content
          ) TO lt_messages.

        WHEN OTHERS.
          " Unknown role - treat as user
          APPEND VALUE #(
            role    = 'user'
            content = ls_msg-content
          ) TO lt_messages.
      ENDCASE.
    ENDLOOP.

    " Build Claude request structure
    DATA(ls_request) = VALUE zcl_llm_00_claude_in=>ts_claude_request(
      model       = ms_config-model_name
      max_tokens  = ms_config-max_token  " REQUIRED for Claude!
      system      = lv_system
      messages    = lt_messages
    ).

    " Claude-specific: Add JSON instruction to system message if requested
    IF iv_json = abap_true.
      IF ls_request-system IS INITIAL.
        ls_request-system = 'Respond with valid JSON only. Do not include any explanation.'.
      ELSE.
        ls_request-system = |{ ls_request-system }\n\nRespond with valid JSON only.|.
      ENDIF.
    ENDIF.

    " Convert to JSON using Claude IN serializer
    TRY.
        ro_ ?= zcl_llm_00_claude_in=>new( ls_request ).
      CATCH zcx_s.
        " Return empty on error
    ENDTRY.

  ENDMETHOD.


  METHOD zif_llm_00_payload_adapter~output.
    " ──────────────────────────────────────────────────────────────
    " Transform Claude JSON response to plain text
    " ──────────────────────────────────────────────────────────────

    TRY.
        DATA(lo_claude_out) = zcl_llm_00_claude_out=>new_from_json( iv_ ).
        rv_ = lo_claude_out->get_reply( ).
      CATCH zcx_s.
        " Return empty on error
    ENDTRY.

  ENDMETHOD.


  METHOD zif_llm_00_payload_adapter~input_with_tools.
    " ──────────────────────────────────────────────────────────────
    " Transform ABAP messages to Claude Messages API format WITH TOOLS
    " Handles both text content and JSON array content (for tool results)
    " ──────────────────────────────────────────────────────────────

    DATA: lv_system TYPE string.
    DATA: lt_msg_json TYPE string_table.

    LOOP AT it_msg INTO DATA(ls_msg).
      IF ls_msg-role = 'system'.
        IF lv_system IS INITIAL.
          lv_system = ls_msg-content.
        ELSE.
          lv_system = lv_system && '\n\n' && ls_msg-content.
        ENDIF.
      ELSE.
        " Check if content is a JSON array (starts with [)
        DATA(lv_content) = ls_msg-content.
        CONDENSE lv_content.
        DATA lv_msg_entry TYPE string.
        IF lv_content CP '[*'.
          " Content is JSON array - don't quote it
          lv_msg_entry = '{"role":"' && ls_msg-role && '","content":' && ls_msg-content && '}'.
        ELSE.
          " Regular text content - serialize as string
          lv_msg_entry = '{"role":"' && ls_msg-role && '","content":' &&
                         zcl_llm_00_json=>to_json( ls_msg-content ) && '}'.
        ENDIF.
        APPEND lv_msg_entry TO lt_msg_json.
      ENDIF.
    ENDLOOP.

    " Build messages array
    DATA(lv_messages_json) = '[' && concat_lines_of( table = lt_msg_json sep = ',' ) && ']'.

    " Build full request JSON manually
    DATA lv_json TYPE string.
    lv_json = '{"model":' && zcl_llm_00_json=>to_json( ms_config-model_name ) &&
              ',"max_tokens":' && ms_config-max_token.

    IF lv_system IS NOT INITIAL.
      lv_json = lv_json && ',"system":' && zcl_llm_00_json=>to_json( lv_system ).
    ENDIF.

    lv_json = lv_json && ',"messages":' && lv_messages_json.

    IF iv_tools_json IS NOT INITIAL.
      lv_json = lv_json && ',"tools":' && iv_tools_json.
    ENDIF.

    lv_json = lv_json && '}'.

    " Return as JSON wrapper
    ro_ = zcl_llm_00_json_raw=>new( lv_json ).

  ENDMETHOD.


  METHOD zif_llm_00_payload_adapter~output_response.
    " ──────────────────────────────────────────────────────────────
    " Return full response object for tool call processing
    " ──────────────────────────────────────────────────────────────

    TRY.
        ro_ = zcl_llm_00_claude_out=>new_from_json( iv_ ).
      CATCH zcx_s.
        " Return empty on error
    ENDTRY.

  ENDMETHOD.
ENDCLASS.
