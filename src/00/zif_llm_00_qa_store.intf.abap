INTERFACE zif_llm_00_qa_store PUBLIC.

  " Q-A Pair structure for full request/response storage
  TYPES: BEGIN OF ts_qa_pair,
           id          TYPE sysuuid_c32,    " Unique ID
           session_id  TYPE string,          " Groups related calls
           parent_id   TYPE sysuuid_c32,     " For tool results -> parent
           seq         TYPE i,               " Sequence in session
           direction   TYPE string,          " REQUEST/RESPONSE/TOOL_CALL/TOOL_RESULT
           request     TYPE string,          " Full request JSON
           response    TYPE string,          " Full response JSON
           hash        TYPE hash160,         " Hash of request for lookup
           model       TYPE string,          " Model name
           timestamp   TYPE timestampl,
           duration    TYPE i,               " Milliseconds
           tokens_in   TYPE i,
           tokens_out  TYPE i,
           metadata    TYPE string,          " Extra JSON
         END OF ts_qa_pair,
         tt_qa_pairs TYPE STANDARD TABLE OF ts_qa_pair WITH KEY id.

  " Store a Q-A pair
  METHODS put
    IMPORTING is_qa TYPE ts_qa_pair
    RETURNING VALUE(rv_id) TYPE sysuuid_c32.

  " Store request/response with auto-generated metadata
  METHODS store
    IMPORTING iv_session_id TYPE string
              iv_request    TYPE string
              iv_response   TYPE string
              iv_model      TYPE string OPTIONAL
              iv_duration   TYPE i OPTIONAL
              iv_parent_id  TYPE sysuuid_c32 OPTIONAL
    RETURNING VALUE(rv_id)  TYPE sysuuid_c32.

  " Get by ID
  METHODS get
    IMPORTING iv_id TYPE sysuuid_c32
    RETURNING VALUE(rs_) TYPE ts_qa_pair.

  " Get by hash (for cache lookup)
  METHODS get_by_hash
    IMPORTING iv_hash TYPE hash160
    RETURNING VALUE(rs_) TYPE ts_qa_pair.

  " Get by request (computes hash)
  METHODS get_by_request
    IMPORTING iv_request TYPE string
    RETURNING VALUE(rs_) TYPE ts_qa_pair.

  " Get all for session
  METHODS get_session
    IMPORTING iv_session_id TYPE string
    RETURNING VALUE(rt_) TYPE tt_qa_pairs.

  " Get conversation thread (parent + children)
  METHODS get_thread
    IMPORTING iv_parent_id TYPE sysuuid_c32
    RETURNING VALUE(rt_) TYPE tt_qa_pairs.

  " Delete by ID
  METHODS delete
    IMPORTING iv_id TYPE sysuuid_c32.

  " Delete session
  METHODS delete_session
    IMPORTING iv_session_id TYPE string.

  " Export session as JSON (for evaluation datasets)
  METHODS export_session_json
    IMPORTING iv_session_id TYPE string
    RETURNING VALUE(rv_) TYPE string.

  " Trim old entries
  METHODS trim
    IMPORTING iv_days TYPE i DEFAULT 30.

ENDINTERFACE.
