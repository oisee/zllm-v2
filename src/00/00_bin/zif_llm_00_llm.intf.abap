interface ZIF_LLM_00_LLM
  public .


  methods CHAT_COMPLETIONS
    importing
      !IO_ type ref to ZIF_LLM_00_JSON
    exporting
      !EV_JSON type STRING
    returning
      value(RO_) type ref to ZCL_LLM_00_CHAT_OUT
    raising
      ZCX_S .
  methods EMBEDDINGS
    importing
      !IO_ type ref to ZIF_LLM_00_JSON
    exporting
      !EV_JSON type STRING
    returning
      value(RO_) type ref to ZCL_LLM_00_EMBED_OUT
    raising
      ZCX_S .
  methods GET_MODEL
    returning
      value(RV_) type STRING .
endinterface.
