CLASS zcl_llm_00_llm DEFINITION
  PUBLIC
  CREATE PRIVATE .

  PUBLIC SECTION.

    INTERFACES zif_llm_00_types .
    INTERFACES zif_llm_00_llm .

    ALIASES chat_completions
      FOR zif_llm_00_llm~chat_completions .
    ALIASES embeddings
      FOR zif_llm_00_llm~embeddings .

    CLASS-METHODS new
      IMPORTING
        !is_       TYPE zif_llm_00_types=>ts_env
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_llm .
    CLASS-METHODS new_from_file
      IMPORTING
        !io_       TYPE REF TO zif_llm_00_file
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_llm .
    METHODS get_model
      RETURNING
        VALUE(rv_) TYPE string .
  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA ms_env       TYPE zif_llm_00_types=>ts_env .
    DATA mv_url       TYPE string.
    DATA mv_url_embed TYPE string.
    DATA mv_model     TYPE string VALUE 'gpt-3.5-turbo'.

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



CLASS ZCL_LLM_00_LLM IMPLEMENTATION.


  METHOD api_call.
    DATA: lo_http_client TYPE REF TO if_http_client.

    " Create the HTTP client
    cl_http_client=>create_by_url(
      EXPORTING
        url                = mv_url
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
    lo_http_client->send(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state = 2
        http_processing_failed = 3
        http_invalid_timeout = 4
    ).

    IF sy-subrc NE 0.
      lo_http_client->get_last_error(
        IMPORTING
          code           = DATA(lv_subrc)           " Return Value, Return Value After ABAP Statements
          message        = DATA(lv_message)        " Error message
          message_class  = DATA(lv_message_class)  " Application area
          message_number = DATA(lv_message_number) " Message number
      ).
    ENDIF.

    " Receive the response
    lo_http_client->receive(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state         = 2
        http_processing_failed     = 3
    ).

    IF sy-subrc NE 0.
      lo_http_client->get_last_error(
        IMPORTING
          code           = lv_subrc          " Return Value, Return Value After ABAP Statements
          message        = lv_message        " Error message
          message_class  = lv_message_class  " Application area
          message_number = lv_message_number " Message number
      ).
    ENDIF.

    " Check the response
    lo_http_client->response->get_status(
      IMPORTING
        code   = DATA(lv_code)
        reason = DATA(lv_reason)
    ).
    IF lv_code = 200.
      rv_ = lo_http_client->response->get_cdata( ).
      " Deserialize the JSON response if needed
      " Your deserialization logic here
    ELSE.
      " Handle error
      rv_ = lo_http_client->response->get_cdata( ).
    ENDIF.

  ENDMETHOD.


  METHOD api_call_embedding.
    DATA: lo_http_client TYPE REF TO if_http_client.

    " Create the HTTP client
    cl_http_client=>create_by_url(
      EXPORTING
        url                = mv_url_embed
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
    lo_http_client->send(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state = 2
        http_processing_failed = 3
        http_invalid_timeout = 4
    ).

    " Receive the response
    lo_http_client->receive(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state         = 2
        http_processing_failed     = 3
    ).

    " Check the response
    lo_http_client->response->get_status(
      IMPORTING
        code   = DATA(lv_code)
        reason = DATA(lv_reason)
    ).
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


  METHOD constructor.
    ms_env = is_.
    IF ms_env-api_dep IS NOT INITIAL.
      mv_url = |{ ms_env-api_url }openai/deployments/{ ms_env-api_dep }/chat/completions?api-version={ ms_env-api_ver }|.
    ELSE.
      mv_url = COND #( WHEN ms_env-api_url IS INITIAL THEN |https://api.openai.com/v1/chat/completions|
                       ELSE |{ ms_env-api_url }v1/chat/completions| ).
    ENDIF.
    IF ms_env-api_dep_embed IS NOT INITIAL.
      mv_url_embed = |{ ms_env-api_url }openai/deployments/{ ms_env-api_dep_embed }/embeddings?api-version={ ms_env-api_ver }|.
    ELSE.
      mv_url_embed = COND #( WHEN ms_env-api_url IS INITIAL THEN |https://api.openai.com/v1/embeddings|
                             ELSE |{ ms_env-api_url }v1/embeddings| ).
    ENDIF.
    IF ms_env-api_model IS NOT INITIAL.
      mv_model = ms_env-api_model.
    ENDIF.

  ENDMETHOD.


  METHOD get_model.
    rv_ = mv_model.
  ENDMETHOD.


  METHOD new.
    ro_ = NEW zcl_llm_00_llm( CORRESPONDING #( is_ ) ).
  ENDMETHOD.


  METHOD new_from_file.
    ro_ = zcl_llm_00_llm=>new( zcl_llm_00_dotenv=>new( io_ )->get_config( ) ).
  ENDMETHOD.


  METHOD zif_llm_00_llm~chat_completions.
    DATA(lv_json) = me->api_call( io_->to_json( ) ).
    ro_ = zcl_llm_00_chat_out=>new_from_json( lv_json ).
  ENDMETHOD.


  METHOD zif_llm_00_llm~embeddings.
    DATA(lv_json) = me->api_call_embedding( io_->to_json( ) ).
    ro_ = zcl_llm_00_embed_out=>new_from_json( lv_json ).
  ENDMETHOD.


  METHOD zif_llm_00_llm~get_model.
    rv_ = mv_model.
  ENDMETHOD.
ENDCLASS.
