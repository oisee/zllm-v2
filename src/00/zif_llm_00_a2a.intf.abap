INTERFACE zif_llm_00_a2a PUBLIC.

  "======================================================================
  " A2A Protocol Constants
  "======================================================================
  CONSTANTS:
    " A2A Protocol version
    c_version TYPE string VALUE '1.0',

    " Task states (per A2A spec)
    BEGIN OF c_task_state,
      submitted  TYPE string VALUE 'submitted',
      working    TYPE string VALUE 'working',
      input_required TYPE string VALUE 'input-required',
      completed  TYPE string VALUE 'completed',
      canceled   TYPE string VALUE 'canceled',
      failed     TYPE string VALUE 'failed',
    END OF c_task_state,

    " Artifact types
    BEGIN OF c_artifact_type,
      text     TYPE string VALUE 'text',
      code     TYPE string VALUE 'code',
      file     TYPE string VALUE 'file',
      data     TYPE string VALUE 'data',
    END OF c_artifact_type.

  "======================================================================
  " Agent Card Types (describes agent capabilities)
  "======================================================================
  TYPES:
    BEGIN OF ts_skill,
      id          TYPE string,
      name        TYPE string,
      description TYPE string,
      tags        TYPE string_table,
      examples    TYPE string_table,
    END OF ts_skill,
    tt_skills TYPE STANDARD TABLE OF ts_skill WITH KEY id.

  TYPES:
    BEGIN OF ts_auth_scheme,
      type   TYPE string,  " none, api_key, oauth2, bearer
      config TYPE string,  " JSON config if needed
    END OF ts_auth_scheme.

  TYPES:
    BEGIN OF ts_agent_card,
      name              TYPE string,
      description       TYPE string,
      url               TYPE string,
      version           TYPE string,
      protocol_version  TYPE string,
      capabilities      TYPE string_table,  " streaming, push_notifications, etc.
      skills            TYPE tt_skills,
      authentication    TYPE ts_auth_scheme,
      default_input_modes  TYPE string_table,  " text, file, data
      default_output_modes TYPE string_table,
    END OF ts_agent_card.

  "======================================================================
  " Task Types
  "======================================================================
  TYPES:
    BEGIN OF ts_message_part,
      type    TYPE string,  " text, file, data
      content TYPE string,  " text content or base64
      name    TYPE string,  " filename if file
      mime_type TYPE string,
    END OF ts_message_part,
    tt_message_parts TYPE STANDARD TABLE OF ts_message_part WITH EMPTY KEY.

  TYPES:
    BEGIN OF ts_message,
      role  TYPE string,  " user, agent
      parts TYPE tt_message_parts,
    END OF ts_message,
    tt_messages TYPE STANDARD TABLE OF ts_message WITH EMPTY KEY.

  TYPES:
    BEGIN OF ts_artifact,
      id          TYPE string,
      name        TYPE string,
      type        TYPE string,  " text, code, file, data
      mime_type   TYPE string,
      description TYPE string,
      content     TYPE string,
    END OF ts_artifact,
    tt_artifacts TYPE STANDARD TABLE OF ts_artifact WITH EMPTY KEY.

  TYPES:
    BEGIN OF ts_task_status,
      state     TYPE string,
      message   TYPE string,
      timestamp TYPE timestampl,
    END OF ts_task_status.

  TYPES:
    BEGIN OF ts_task,
      id            TYPE string,
      session_id    TYPE string,  " maps to our session
      status        TYPE ts_task_status,
      messages      TYPE tt_messages,
      artifacts     TYPE tt_artifacts,
      metadata      TYPE string,  " JSON for extra data
    END OF ts_task.

  "======================================================================
  " JSON-RPC Types
  "======================================================================
  TYPES:
    BEGIN OF ts_jsonrpc_request,
      jsonrpc TYPE string,
      id      TYPE string,
      method  TYPE string,
      params  TYPE string,  " JSON params
    END OF ts_jsonrpc_request.

  TYPES:
    BEGIN OF ts_jsonrpc_error,
      code    TYPE i,
      message TYPE string,
      data    TYPE string,
    END OF ts_jsonrpc_error.

  TYPES:
    BEGIN OF ts_jsonrpc_response,
      jsonrpc TYPE string,
      id      TYPE string,
      result  TYPE string,  " JSON result
      error   TYPE ts_jsonrpc_error,
    END OF ts_jsonrpc_response.

  " Standard JSON-RPC error codes
  CONSTANTS:
    BEGIN OF c_error,
      parse_error      TYPE i VALUE -32700,
      invalid_request  TYPE i VALUE -32600,
      method_not_found TYPE i VALUE -32601,
      invalid_params   TYPE i VALUE -32602,
      internal_error   TYPE i VALUE -32603,
      task_not_found   TYPE i VALUE -32001,
      task_canceled    TYPE i VALUE -32002,
    END OF c_error.

ENDINTERFACE.
