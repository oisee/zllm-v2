INTERFACE zif_llm_00_capabilities PUBLIC.

  TYPES:
    BEGIN OF ts_capabilities,
      supports_json_mode  TYPE abap_bool,
      supports_tools      TYPE abap_bool,
      supports_vision     TYPE abap_bool,
      supports_streaming  TYPE abap_bool,
      max_context_tokens  TYPE i,
      max_output_tokens   TYPE i,
      model_family        TYPE string,  " 'claude'|'gpt'|'mistral'|'ollama'|'gemini'
      model_name          TYPE string,
    END OF ts_capabilities.

  METHODS get_capabilities
    RETURNING VALUE(rs_) TYPE ts_capabilities.

  METHODS supports_tools
    RETURNING VALUE(rv_) TYPE abap_bool.

  METHODS supports_json
    RETURNING VALUE(rv_) TYPE abap_bool.

  METHODS supports_vision
    RETURNING VALUE(rv_) TYPE abap_bool.

  METHODS get_model_family
    RETURNING VALUE(rv_) TYPE string.

ENDINTERFACE.
