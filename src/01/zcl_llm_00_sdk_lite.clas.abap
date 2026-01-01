CLASS zcl_llm_00_sdk_lite DEFINITION
  PUBLIC
  CREATE PRIVATE .

  PUBLIC SECTION.

    INTERFACES zif_llm_00_types.

    METHODS chat_completions
      IMPORTING
        !io_       TYPE REF TO zif_llm_00_json
      EXPORTING
        !ev_json   TYPE string
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_chat_out .
    CLASS-METHODS new
      IMPORTING
        !is_       TYPE zif_llm_00_types=>ts_env OPTIONAL
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_sdk_lite .
    METHODS embeddings
      IMPORTING
        !io_       TYPE REF TO zif_llm_00_json
      EXPORTING
        !ev_json   TYPE string
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_embed_out .
  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA ms_env TYPE zif_llm_00_types=>ts_env .

    METHODS constructor
      IMPORTING
        !is_ TYPE zif_llm_00_types=>ts_env .
    METHODS api_call
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(rv_) TYPE string .
    METHODS api_call_embedding
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(rv_) TYPE string .
ENDCLASS.



CLASS ZCL_LLM_00_SDK_LITE IMPLEMENTATION.


  METHOD api_call.
    DATA: lo_http_client TYPE REF TO if_http_client,
          lv_url         TYPE string.

    lv_url = |{ ms_env-api_url }openai/deployments/{ ms_env-api_dep }/chat/completions?api-version={ ms_env-api_ver }|.

    " Create the HTTP client
    cl_http_client=>create_by_url(
      EXPORTING
        url                = lv_url
      IMPORTING
        client             = lo_http_client
      EXCEPTIONS
        argument_not_found = 1
        plugin_not_active  = 2
        internal_error     = 3
        OTHERS             = 4 ).

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    " Set the request method and headers
    lo_http_client->request->set_method( 'POST' ).
    lo_http_client->request->set_header_field( name  = 'Content-Type'
                                               value = 'application/json' ).
    lo_http_client->request->set_header_field( name  = 'Authorization'
                                               value = |Bearer { ms_env-api_key }| ).
    lo_http_client->request->set_header_field( name  = 'api-key'
                                               value = ms_env-api_key ).

    " Serialize your ABAP data to JSON
    " Set the request body
    lo_http_client->request->set_cdata( iv_ ).

    " Send the request
    lo_http_client->send( ).

    " Receive the response
    lo_http_client->receive( ).

    " Check the response
    lo_http_client->response->get_status( IMPORTING code = DATA(lv_code) ) .
    IF lv_code = 200.
      rv_ = lo_http_client->response->get_cdata( ).
      " Deserialize the JSON response if needed
      " Your deserialization logic here
    ELSE.
      " Handle error
      rv_ = lo_http_client->response->get_cdata( ).
    ENDIF.

    FREE lo_http_client.

  ENDMETHOD.


  METHOD api_call_embedding.
    DATA: lo_http_client TYPE REF TO if_http_client,
          lv_url         TYPE string.

    lv_url = |{ ms_env-api_url }openai/deployments/{ ms_env-api_dep_embed }/embeddings?api-version={ ms_env-api_ver }|.

    " Create the HTTP client
    cl_http_client=>create_by_url(
      EXPORTING
        url                = lv_url
      IMPORTING
        client             = lo_http_client
      EXCEPTIONS
        argument_not_found = 1
        plugin_not_active  = 2
        internal_error     = 3
        OTHERS             = 4 ).

    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    " Set the request method and headers
    lo_http_client->request->set_method( 'POST' ).
    lo_http_client->request->set_header_field( name  = 'Content-Type'
                                               value = 'application/json' ).
    lo_http_client->request->set_header_field( name  = 'Authorization'
                                               value = |Bearer { ms_env-api_key }| ).
    lo_http_client->request->set_header_field( name  = 'api-key'
                                               value = ms_env-api_key ).

    " Serialize your ABAP data to JSON
    " Set the request body
    lo_http_client->request->set_cdata( iv_ ).

    " Send the request
    lo_http_client->send( ).

    " Receive the response
    lo_http_client->receive( ).

    " Check the response
    lo_http_client->response->get_status( IMPORTING code = DATA(lv_code) ) .
    IF lv_code = 200.
      rv_ = lo_http_client->response->get_cdata( ).
      " Deserialize the JSON response if needed
      " Your deserialization logic here
    ELSE.
      " Handle error
      rv_ = lo_http_client->response->get_cdata( ).
    ENDIF.

    FREE lo_http_client.

  ENDMETHOD.


  METHOD chat_completions.
    DATA(lv_json) = me->api_call( io_->to_json( ) ).
    ro_ = zcl_llm_00_chat_out=>new_from_json( lv_json ).
  ENDMETHOD.


  METHOD constructor.
    ms_env = is_.
  ENDMETHOD.


  METHOD embeddings.
    DATA(lv_json) = me->api_call_embedding( io_->to_json( ) ).
    ro_ = zcl_llm_00_embed_out=>new_from_json( lv_json ).
  ENDMETHOD.


  METHOD new.
    IF is_ IS INITIAL.
      DATA(ls_) = zcl_llm_00_dotenv=>get_azure_openai( ). "get_azure_openai( ).
      ro_ = NEW #( CORRESPONDING #( ls_ ) ).
    ELSE.
      ro_ = NEW #( CORRESPONDING #( is_ ) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
