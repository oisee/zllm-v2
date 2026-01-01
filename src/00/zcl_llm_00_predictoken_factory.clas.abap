*----------------------------------------------------------------------*
* Class ZCL_LLM_00_PREDICTOKEN_FACTORY
* Factory for creating predictoken instances
*----------------------------------------------------------------------*
CLASS zcl_llm_00_predictoken_factory DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.
    TYPES ty_model_type TYPE string.

    CONSTANTS:
      BEGIN OF gc_model,
        gpt4    TYPE ty_model_type VALUE 'GPT4',
        gpt4o   TYPE ty_model_type VALUE 'GPT4O',
        mistral TYPE ty_model_type VALUE 'MISTRAL',
        qwen    TYPE ty_model_type VALUE 'QWEN',
        claude  TYPE ty_model_type VALUE 'CLAUDE',
      END OF gc_model.

    CLASS-METHODS create
      IMPORTING
        iv_model TYPE ty_model_type DEFAULT gc_model-gpt4
      RETURNING
        VALUE(ro_predictor) TYPE REF TO zif_llm_00_predictoken_v2.

    CLASS-METHODS create_for_llm
      IMPORTING
        io_llm TYPE REF TO zif_llm_00_llm_lazy
      RETURNING
        VALUE(ro_predictor) TYPE REF TO zif_llm_00_predictoken_v2.

ENDCLASS.

CLASS zcl_llm_00_predictoken_factory IMPLEMENTATION.

  METHOD create.
    CASE iv_model.
      WHEN gc_model-gpt4 OR gc_model-gpt4o.
        ro_predictor = NEW zcl_llm_00_predictoken_gpt4( ).
      WHEN gc_model-mistral.
        ro_predictor = NEW zcl_llm_00_predictoken_mistral( ).
      WHEN gc_model-qwen.
        ro_predictor = NEW zcl_llm_00_predictoken_qwen( ).
      WHEN gc_model-claude.
        ro_predictor = NEW zcl_llm_00_predictoken_claude( ).
      WHEN OTHERS.
        ro_predictor = NEW zcl_llm_00_predictoken_gpt4( ).
    ENDCASE.
  ENDMETHOD.

  METHOD create_for_llm.
    DATA(lv_model_type) = io_llm->get_config( )-model_type.

    IF lv_model_type CS 'MISTRAL'.
      ro_predictor = create( gc_model-mistral ).
    ELSEIF lv_model_type CS 'CLAUDE'.
      ro_predictor = create( gc_model-claude ).
    ELSEIF lv_model_type CS 'QWEN'.
      ro_predictor = create( gc_model-qwen ).
    ELSE.
      ro_predictor = create( gc_model-gpt4 ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
