INTERFACE zif_llm_00_cache
  PUBLIC .

  " Q-A pair structure
  TYPES: BEGIN OF ts_qa_pair,
           k TYPE string,  " request (key)
           v TYPE string,  " response (value)
         END OF ts_qa_pair.

  " Store response (v) for request (k) - now also stores k in Q field
  METHODS put
    IMPORTING
      k TYPE string
      v TYPE string.

  " Get response by request
  METHODS get
    IMPORTING
      k          TYPE string
    RETURNING
      VALUE(rv_) TYPE string.

  " Get original request by its hash
  METHODS get_request
    IMPORTING
      iv_hash    TYPE hash160
    RETURNING
      VALUE(rv_) TYPE string.

  " Get both Q and A as pair
  METHODS get_qa_pair
    IMPORTING
      k          TYPE string
    RETURNING
      VALUE(rs_) TYPE ts_qa_pair.

  " Check if request is cached (without retrieving)
  METHODS exists
    IMPORTING
      k          TYPE string
    RETURNING
      VALUE(rv_) TYPE abap_bool.

  METHODS invalidate
    IMPORTING
      k TYPE string.

  METHODS clear.
  METHODS clear_for_seed
    IMPORTING iv_seed TYPE i.
  METHODS trim.

ENDINTERFACE.
