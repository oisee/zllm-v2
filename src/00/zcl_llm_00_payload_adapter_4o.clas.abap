CLASS zcl_llm_00_payload_adapter_4o DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    INTERFACES zif_llm_00_payload_adapter .

    CLASS-METHODS new
      IMPORTING
        !io_llm           TYPE REF TO zif_llm_00_llm_lazy
      RETURNING
        VALUE(ro_)        TYPE REF TO zif_llm_00_payload_adapter .
  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA: mo_llm            TYPE REF TO zif_llm_00_llm_lazy.
    DATA: mv_json_expected  TYPE sap_bool.
    DATA: ms_config         TYPE zif_llm_00_llm_lazy=>ts_llm_config.
    METHODS constructor
      IMPORTING
        !io_llm           TYPE REF TO zif_llm_00_llm_lazy.
ENDCLASS.



CLASS zcl_llm_00_payload_adapter_4o IMPLEMENTATION.


  METHOD constructor.
    mo_llm    = io_llm.
    ms_config = io_llm->get_config( ).
  ENDMETHOD.


  METHOD new.
    ro_ = NEW zcl_llm_00_payload_adapter_4o( io_llm ).
  ENDMETHOD.


  METHOD zif_llm_00_payload_adapter~input.
    TRY.
        DATA(ls_in) = VALUE zif_llm_00_types=>ts_chat_in(
          model    = ms_config-model_name
          messages = it_msg
        ).
        IF iv_json = abap_true.
          ls_in-response_format = zcl_llm_00_kv=>new( VALUE #( ( k = 'type' v = 'json_object' ) ) ).
        ENDIF.

        ro_ ?= zcl_llm_00_chat_in=>new( ls_in ).
      CATCH zcx_s.
    ENDTRY.
  ENDMETHOD.


  METHOD zif_llm_00_payload_adapter~output.
    TRY.
        DATA(lo_chat_out) = zcl_llm_00_chat_out=>new_from_json( iv_ ).
        rv_ = lo_chat_out->get_reply( ).
      CATCH zcx_s.
    ENDTRY.
  ENDMETHOD.


  METHOD zif_llm_00_payload_adapter~input_with_tools.
    " ──────────────────────────────────────────────────────────────
    " Transform ABAP messages to OpenAI Chat API format WITH TOOLS
    " Handles:
    " - Regular text content (quoted as JSON string)
    " - Pre-formatted JSON objects (starting with {) - passed as-is
    " - JSON arrays (starting with [) - passed as-is
    " ──────────────────────────────────────────────────────────────

    DATA: lt_msg_json TYPE string_table.

    LOOP AT it_msg INTO DATA(ls_msg).
      DATA(lv_content) = ls_msg-content.
      CONDENSE lv_content.
      DATA lv_msg_entry TYPE string.

      IF lv_content CP '{*'.
        " Content is pre-formatted JSON object (assistant with tool_calls or tool response)
        " Use it as-is - it's already a complete message
        lv_msg_entry = lv_content.
      ELSEIF lv_content CP '[*'.
        " Content is JSON array - don't quote it
        lv_msg_entry = '{"role":"' && ls_msg-role && '","content":' && ls_msg-content && '}'.
      ELSE.
        " Regular text content
        lv_msg_entry = '{"role":"' && ls_msg-role && '","content":' &&
                       zcl_llm_00_json=>to_json( ls_msg-content ) && '}'.
      ENDIF.
      APPEND lv_msg_entry TO lt_msg_json.
    ENDLOOP.

    " Build messages array
    DATA(lv_messages_json) = '[' && concat_lines_of( table = lt_msg_json sep = ',' ) && ']'.

    " Build full request JSON
    DATA lv_json TYPE string.
    lv_json = '{"model":' && zcl_llm_00_json=>to_json( ms_config-model_name ) &&
              ',"messages":' && lv_messages_json.

    IF iv_json = abap_true.
      lv_json = lv_json && ',"response_format":{"type":"json_object"}'.
    ENDIF.

    IF iv_tools_json IS NOT INITIAL.
      lv_json = lv_json && ',"tools":' && iv_tools_json.
    ENDIF.

    lv_json = lv_json && '}'.

    ro_ = zcl_llm_00_json_raw=>new( lv_json ).
  ENDMETHOD.


  METHOD zif_llm_00_payload_adapter~output_response.
    TRY.
        ro_ = zcl_llm_00_chat_out=>new_from_json( iv_ ).
      CATCH zcx_s.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
