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



CLASS ZCL_LLM_00_PAYLOAD_ADAPTER_CL IMPLEMENTATION.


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
      " Note: temperature set in constructor (Claude doesn't allow both temperature and top_p)
    ).

    " Claude-specific: Add JSON instruction to system message if requested
    IF iv_json = abap_true.
      " Note: Claude doesn't have json_object mode like OpenAI
      " We need to prompt engineer for JSON in system message
      IF ls_request-system IS INITIAL.
        ls_request-system = 'Respond with valid JSON only. Do not include any explanation.'.
      ELSE.
        ls_request-system = |{ ls_request-system }\n\nRespond with valid JSON only.|.
      ENDIF.
    ENDIF.

    " Convert to JSON using Claude IN serializer
    ro_ ?= zcl_llm_00_claude_in=>new( ls_request ).

  ENDMETHOD.


  METHOD zif_llm_00_payload_adapter~output.
    " ──────────────────────────────────────────────────────────────
    " Transform Claude JSON response to plain text
    " ──────────────────────────────────────────────────────────────

    DATA(lo_claude_out) = zcl_llm_00_claude_out=>new_from_json( iv_ ).
    rv_ = lo_claude_out->get_reply( ).

  ENDMETHOD.
ENDCLASS.
