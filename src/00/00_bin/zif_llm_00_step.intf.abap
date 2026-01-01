interface ZIF_LLM_00_STEP
  public .


  methods EXEC
    importing
      !IR_ type ref to DATA
    returning
      value(RV_) type STRING
    raising
      ZCX_S .
endinterface.
