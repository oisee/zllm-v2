CLASS zcl_llm_00_predictoken DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    TYPES: string_t TYPE  zif_llm_00_types=>string_t.
    TYPES:
      BEGIN OF ts_coeff,
        text_length  TYPE decfloat16,
        words        TYPE decfloat16,
        punctuations TYPE decfloat16,
        numbers      TYPE decfloat16,
        whitespaces  TYPE decfloat16,
        lines        TYPE decfloat16,
        sentences    TYPE decfloat16,
        intercept    TYPE decfloat16,
      END OF ts_coeff .
    TYPES:
      BEGIN OF ts_features,
        text_length  TYPE i,
        words        TYPE i,
        punctuations TYPE i,
        numbers      TYPE i,
        whitespaces  TYPE i,
        lines        TYPE i,
        sentences    TYPE i,
      END OF ts_features .

    CONSTANTS:
      BEGIN OF gc_llm_type,
        gpt           TYPE string VALUE 'GPT',
        mistral       TYPE string VALUE 'MISTRAL',
        gpt_reasoning TYPE string VALUE 'GPT_REASONING',
        claude        TYPE string VALUE 'CLAUDE',
        qwen          TYPE string VALUE 'QWEN',
      END OF gc_llm_type .

    CLASS-METHODS class_constructor .
    CLASS-METHODS new
      IMPORTING
        !is_       TYPE ts_coeff OPTIONAL
        !iv_min    TYPE i OPTIONAL
          PREFERRED PARAMETER !is_
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_predictoken .
    CLASS-METHODS new_for_model_type
      IMPORTING
        !iv_       TYPE string DEFAULT gc_llm_type-gpt
        !iv_min    TYPE i OPTIONAL
          PREFERRED PARAMETER !iv_
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_predictoken .
    METHODS predict
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(rv_) TYPE i .
    METHODS predict_for_itab
      IMPORTING
        !it_       TYPE string_t
      RETURNING
        VALUE(rv_) TYPE i .
    CLASS-METHODS extract_features
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(rs_) TYPE ts_features .
    CLASS-METHODS new_for_llm
      IMPORTING
        !io_llm    TYPE REF TO zif_llm_00_llm_lazy
        !iv_min    TYPE i OPTIONAL
          PREFERRED PARAMETER !io_llm
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_predictoken .

  PROTECTED SECTION.
  PRIVATE SECTION.

    " V2 predictor - used for actual prediction
    DATA mo_v2 TYPE REF TO zif_llm_00_predictoken_v2.

    " Legacy fields kept for compatibility (tests access via FRIENDS)
    DATA ms_ TYPE ts_coeff .
    DATA mv_min TYPE i .
    DATA mv_model_type TYPE string.
    CLASS-DATA gs_co_gpt TYPE ts_coeff .
    CLASS-DATA gs_co_mistral TYPE ts_coeff .
    CLASS-DATA gs_co_claude TYPE ts_coeff .

    METHODS constructor
      IMPORTING
        !is_           TYPE ts_coeff
        !iv_model_type TYPE string
        !iv_min        TYPE i .

    METHODS predict_tokens
      IMPORTING
        !is_       TYPE ts_features
      RETURNING
        VALUE(rv_) TYPE i .
ENDCLASS.



CLASS zcl_llm_00_predictoken IMPLEMENTATION.

  METHOD class_constructor.
    " V1 coefficients kept for backwards compatibility - v2 adapter active
    gs_co_gpt = VALUE #(
      text_length  = '0.0610605'
      words        = '0.5011021'
      punctuations = '0.93815106'
      numbers      = '1.16759457'
      whitespaces  = '-0.01792212'
      lines        = '4.63131677'
      sentences    = '-1.67103032'
      intercept    = '-28.82816309097143'
    ).

    gs_co_mistral = VALUE #(
      text_length  = '0.18695786'
      words        = '-0.28615407'
      punctuations = '0.52599872'
      numbers      = '1.80894008'
      whitespaces  = '-0.02379413'
      lines        = '5.65761217'
      sentences    = '0.34037584'
      intercept    = '-56.52809407193536'
    ).

    gs_co_claude = gs_co_gpt.
  ENDMETHOD.


  METHOD constructor.
    ms_ = is_.
    mv_model_type = iv_model_type.

    IF iv_min IS INITIAL.
      mv_min = COND i(
        WHEN abs( ms_-intercept ) > 0 THEN abs( ms_-intercept )
        ELSE 1
      ).
    ELSE.
      mv_min = iv_min.
    ENDIF.

    " Create v2 predictor based on model type
    DATA(lv_v2_model) = SWITCH string( to_upper( iv_model_type )
      WHEN gc_llm_type-gpt OR gc_llm_type-gpt_reasoning
        THEN zcl_llm_00_predictoken_factory=>gc_model-gpt4
      WHEN gc_llm_type-mistral
        THEN zcl_llm_00_predictoken_factory=>gc_model-mistral
      WHEN gc_llm_type-claude
        THEN zcl_llm_00_predictoken_factory=>gc_model-claude
      WHEN gc_llm_type-qwen
        THEN zcl_llm_00_predictoken_factory=>gc_model-qwen
      ELSE zcl_llm_00_predictoken_factory=>gc_model-gpt4
    ).

    mo_v2 = zcl_llm_00_predictoken_factory=>create( lv_v2_model ).
  ENDMETHOD.


  METHOD extract_features.
    " Keep v1 counting logic for exact backwards compatibility
    DATA: lv_count TYPE i.

    rs_-text_length = strlen( iv_ ).

    " Count whitespaces (spaces and tabs)
    FIND ALL OCCURRENCES OF ` ` IN iv_ MATCH COUNT lv_count.
    rs_-whitespaces = lv_count.
    FIND ALL OCCURRENCES OF cl_abap_char_utilities=>horizontal_tab IN iv_ MATCH COUNT lv_count.
    ADD lv_count TO rs_-whitespaces.

    " Count punctuation (period only for v1 compat)
    FIND ALL OCCURRENCES OF '.' IN iv_ MATCH COUNT lv_count.
    rs_-punctuations = lv_count.

    " Count numbers
    FIND ALL OCCURRENCES OF REGEX '[0-9]' IN iv_ MATCH COUNT lv_count.
    rs_-numbers = lv_count.

    " Count newlines
    FIND ALL OCCURRENCES OF cl_abap_char_utilities=>newline IN iv_ MATCH COUNT lv_count.
    rs_-lines = lv_count + 1.  " At least 1 line

    " Count words (split by whitespace)
    SPLIT iv_ AT ` ` INTO TABLE DATA(lt_words).
    DELETE lt_words WHERE table_line IS INITIAL.
    rs_-words = lines( lt_words ).

    " Count sentences: split by sentence-ending punctuation, count non-empty segments
    DATA(lv_temp) = iv_.
    REPLACE ALL OCCURRENCES OF '.' IN lv_temp WITH '|'.
    REPLACE ALL OCCURRENCES OF '!' IN lv_temp WITH '|'.
    REPLACE ALL OCCURRENCES OF '?' IN lv_temp WITH '|'.
    SPLIT lv_temp AT '|' INTO TABLE DATA(lt_sentences).
    LOOP AT lt_sentences INTO DATA(lv_sent).
      lv_sent = condense( lv_sent ).
      IF lv_sent IS NOT INITIAL.
        ADD 1 TO rs_-sentences.
      ENDIF.
    ENDLOOP.
    rs_-sentences = COND #( WHEN rs_-sentences > 0 THEN rs_-sentences ELSE 1 ).
  ENDMETHOD.


  METHOD new.
    IF is_ IS NOT SUPPLIED.
      DATA(ls_) = gs_co_gpt.
    ELSE.
      ls_ = is_.
    ENDIF.

    ro_ = NEW #(
      is_           = ls_
      iv_model_type = gc_llm_type-gpt
      iv_min        = iv_min
    ).
  ENDMETHOD.


  METHOD new_for_llm.
    DATA(lv_model_type) = io_llm->get_config( )-model_type.
    ro_ = new_for_model_type(
      iv_    = lv_model_type
      iv_min = iv_min
    ).
  ENDMETHOD.


  METHOD new_for_model_type.
    DATA(ls_coeff) = SWITCH ts_coeff( to_upper( iv_ )
      WHEN gc_llm_type-mistral THEN gs_co_mistral
      WHEN gc_llm_type-claude  THEN gs_co_claude
      ELSE gs_co_gpt
    ).

    ro_ = NEW #(
      is_           = ls_coeff
      iv_model_type = iv_
      iv_min        = iv_min
    ).
  ENDMETHOD.


  METHOD predict.
    " Delegate to v2 predictor for improved accuracy
    rv_ = mo_v2->predict( iv_ ).

    " Apply minimum threshold (v1 behavior)
    IF rv_ < mv_min.
      rv_ = mv_min.
    ENDIF.
  ENDMETHOD.


  METHOD predict_for_itab.
    DATA lv_ TYPE string.
    LOOP AT it_ REFERENCE INTO DATA(lr_).
      IF sy-tabix = 1.
        lv_ = lr_->*.
      ELSE.
        lv_ = lv_ && cl_abap_char_utilities=>newline && lr_->*.
      ENDIF.
    ENDLOOP.
    rv_ = me->predict( lv_ ).
  ENDMETHOD.


  METHOD predict_tokens.
    " Legacy method using v1 coefficients (for backwards compatibility)
    DATA lv_sum TYPE decfloat34.
    lv_sum = ceil(
      ms_-intercept +
      ms_-text_length  * is_-text_length +
      ms_-words        * is_-words +
      ms_-punctuations * is_-punctuations +
      ms_-numbers      * is_-numbers +
      ms_-whitespaces  * is_-whitespaces +
      ms_-lines        * is_-lines +
      ms_-sentences    * is_-sentences
    ).

    rv_ = COND #(
      WHEN lv_sum > mv_min THEN lv_sum
      ELSE mv_min
    ).
  ENDMETHOD.

ENDCLASS.
