CLASS zcl_llm_00_yaml DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    METHODS: parse_yaml IMPORTING iv_yaml    TYPE string
                        RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_json.
ENDCLASS.



CLASS ZCL_LLM_00_YAML IMPLEMENTATION.


  METHOD parse_yaml.
    "use all implementation of ZIF_LLM_00_JSON classes to map the yaml like this:
*# all params accepted by litellm.completion() - https://docs.litellm.ai/docs/completion/input
*model_list:
*  - model_name: azure-mistral
*    litellm_params:
*      model: groq/mistral-large
*      api_key: fmREitkF1kRyG9hrrkbbmt9RVobGfvWk
*      api_base: https://mistral-large-dep-serverless.francecentral.inference.ai.azure.com/v1/
*      rpm: 500
*  - model_name: groq
*    litellm_params:
*      model: groq/mixtral-8x7b-32768
*      api_key: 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
*      api_base: https://api.groq.com/openai/v1/
*      rpm: 500



  ENDMETHOD.
ENDCLASS.
