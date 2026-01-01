*----------------------------------------------------------------------*
* Class ZCL_LLM_00_PREDICTOKEN_BASE
* Abstract base class for segmented token prediction
* Implements common feature extraction and segment logic
*----------------------------------------------------------------------*
CLASS zcl_llm_00_predictoken_base DEFINITION
  PUBLIC
  ABSTRACT
  CREATE PROTECTED.

  PUBLIC SECTION.
    INTERFACES zif_llm_00_predictoken_v2.

    ALIASES:
      ty_features     FOR zif_llm_00_predictoken_v2~ty_features,
      ty_prediction   FOR zif_llm_00_predictoken_v2~ty_prediction,
      ty_content_type FOR zif_llm_00_predictoken_v2~ty_content_type,
      gc_content_type FOR zif_llm_00_predictoken_v2~gc_content_type,
      gc_segment      FOR zif_llm_00_predictoken_v2~gc_segment.

    "! Segment boundaries
    CONSTANTS:
      BEGIN OF gc_segment_boundary,
        tiny_max   TYPE i VALUE 50,
        short_max  TYPE i VALUE 200,
        medium_max TYPE i VALUE 1000,
        long_max   TYPE i VALUE 5000,
      END OF gc_segment_boundary.

  PROTECTED SECTION.
    TYPES:
      BEGIN OF ty_coefficients,
        intercept         TYPE f,
        text_length       TYPE f,
        word_count        TYPE f,
        punctuation_count TYPE f,
        digit_count       TYPE f,
        whitespace_count  TYPE f,
        line_count        TYPE f,
        sentence_count    TYPE f,
        letter_count      TYPE f,
        bracket_count     TYPE f,
        char_per_word     TYPE f,
      END OF ty_coefficients.

    TYPES:
      BEGIN OF ty_segment_model,
        segment      TYPE string,
        coefficients TYPE ty_coefficients,
      END OF ty_segment_model.

    TYPES tt_segment_models TYPE STANDARD TABLE OF ty_segment_model WITH KEY segment.

    "! Get coefficients for content type and segment
    "! Must be implemented by subclasses
    METHODS get_coefficients
      IMPORTING
        iv_content_type TYPE ty_content_type
        iv_segment      TYPE string
      RETURNING
        VALUE(rs_coef)  TYPE ty_coefficients.

    "! Calculate prediction from features and coefficients
    METHODS calculate_prediction
      IMPORTING
        is_features TYPE ty_features
        is_coef     TYPE ty_coefficients
      RETURNING
        VALUE(rv_)  TYPE f.

    "! Determine segment based on text length
    METHODS get_segment
      IMPORTING
        iv_length       TYPE i
      RETURNING
        VALUE(rv_segment) TYPE string.

    "! Model name - must be redefined
    DATA mv_model_name TYPE string.

  PRIVATE SECTION.
ENDCLASS.


CLASS zcl_llm_00_predictoken_base IMPLEMENTATION.

  METHOD zif_llm_00_predictoken_v2~predict.
    DATA(ls_result) = zif_llm_00_predictoken_v2~predict_detailed(
      iv_text         = iv_text
      iv_content_type = iv_content_type
    ).
    rv_tokens = ls_result-tokens.
  ENDMETHOD.


  METHOD zif_llm_00_predictoken_v2~predict_detailed.
    " Extract features
    DATA(ls_features) = zif_llm_00_predictoken_v2~extract_features( iv_text ).

    " Detect content type if auto
    DATA(lv_content_type) = iv_content_type.
    IF lv_content_type = gc_content_type-auto OR lv_content_type IS INITIAL.
      lv_content_type = zif_llm_00_predictoken_v2~detect_content_type( iv_text ).
    ENDIF.

    " Get segment
    DATA(lv_len) = strlen( iv_text ).
    DATA(lv_segment) = get_segment( lv_len ).

    " Get coefficients for this content type and segment
    DATA(ls_coef) = get_coefficients(
      iv_content_type = lv_content_type
      iv_segment      = lv_segment
    ).

    " Calculate prediction
    DATA(lv_prediction) = calculate_prediction(
      is_features = ls_features
      is_coef     = ls_coef
    ).

    " Apply 2% overestimation bias and floor
    rs_result-tokens = ceil( lv_prediction * '1.02' ).
    IF rs_result-tokens < 1.
      rs_result-tokens = 1.
    ENDIF.

    rs_result-content_type = lv_content_type.
    rs_result-segment = lv_segment.
    rs_result-confidence = '0.9'.  " Could be calculated based on segment R²
  ENDMETHOD.


  METHOD zif_llm_00_predictoken_v2~extract_features.
    DATA(lv_text) = iv_text.
    DATA(lv_len) = strlen( lv_text ).

    rs_features-text_length = lv_len.

    IF lv_len = 0.
      rs_features-line_count = 1.
      rs_features-sentence_count = 1.
      rs_features-word_count = 1.
      rs_features-char_per_word = 0.
      RETURN.
    ENDIF.

    " Character-by-character analysis
    DO lv_len TIMES.
      DATA(lv_idx) = sy-index - 1.
      DATA(lv_char) = lv_text+lv_idx(1).

      " Letters
      IF lv_char CA 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'.
        rs_features-letter_count = rs_features-letter_count + 1.
      ENDIF.

      " Digits
      IF lv_char CA '0123456789'.
        rs_features-digit_count = rs_features-digit_count + 1.
      ENDIF.

      " Whitespace
      IF lv_char = ' '.
        rs_features-whitespace_count = rs_features-whitespace_count + 1.
      ENDIF.

      " Newlines
      IF lv_char = cl_abap_char_utilities=>newline.
        rs_features-line_count = rs_features-line_count + 1.
      ENDIF.

      " Punctuation
      IF lv_char CA '.,;:!?'.
        rs_features-punctuation_count = rs_features-punctuation_count + 1.
      ENDIF.

      " Sentence endings
      IF lv_char CA '.!?'.
        rs_features-sentence_count = rs_features-sentence_count + 1.
      ENDIF.

      " Brackets
      IF lv_char CA '()[]{}'.
        rs_features-bracket_count = rs_features-bracket_count + 1.
      ENDIF.
    ENDDO.

    " Finalize counts
    rs_features-line_count = rs_features-line_count + 1.
    rs_features-sentence_count = rs_features-sentence_count + 1.

    " Word count
    DATA lt_words TYPE string_table.
    SPLIT iv_text AT space INTO TABLE lt_words.
    DELETE lt_words WHERE table_line IS INITIAL.
    rs_features-word_count = lines( lt_words ).
    IF rs_features-word_count = 0.
      rs_features-word_count = 1.
    ENDIF.

    " Derived: chars per word
    rs_features-char_per_word = rs_features-text_length / rs_features-word_count.
  ENDMETHOD.


  METHOD zif_llm_00_predictoken_v2~detect_content_type.
    DATA(lv_upper) = to_upper( iv_text ).

    " ABAP detection
    IF lv_upper CS 'METHOD' OR lv_upper CS 'ENDMETHOD' OR lv_upper CS 'DATA'
       OR lv_upper CS 'SELECT' OR lv_upper CS 'LOOP' OR lv_upper CS 'ENDLOOP'
       OR lv_upper CS 'CLASS' OR lv_upper CS 'ENDCLASS' OR lv_upper CS 'TYPES'.
      rv_type = gc_content_type-abap.
      RETURN.
    ENDIF.

    " Python detection
    IF iv_text CS 'def ' OR iv_text CS 'import ' OR iv_text CS 'class '
       OR iv_text CS 'self.' OR iv_text CS '__init__' OR iv_text CS 'elif '.
      rv_type = gc_content_type-python.
      RETURN.
    ENDIF.

    " JavaScript detection
    IF iv_text CS 'const ' OR iv_text CS 'let ' OR iv_text CS 'function '
       OR iv_text CS '=>' OR iv_text CS 'require(' OR iv_text CS 'async '.
      rv_type = gc_content_type-javascript.
      RETURN.
    ENDIF.

    " JSON detection
    DATA(lv_stripped) = iv_text.
    CONDENSE lv_stripped.
    IF ( lv_stripped CP '{*}' OR lv_stripped CP '[*]' ) AND iv_text CS '": '.
      rv_type = gc_content_type-json.
      RETURN.
    ENDIF.

    " Default to prose
    rv_type = gc_content_type-prose.
  ENDMETHOD.


  METHOD zif_llm_00_predictoken_v2~get_model_name.
    rv_name = mv_model_name.
  ENDMETHOD.


  METHOD get_segment.
    rv_segment = COND #(
      WHEN iv_length < gc_segment_boundary-tiny_max   THEN gc_segment-tiny
      WHEN iv_length < gc_segment_boundary-short_max  THEN gc_segment-short
      WHEN iv_length < gc_segment_boundary-medium_max THEN gc_segment-medium
      WHEN iv_length < gc_segment_boundary-long_max   THEN gc_segment-long
      ELSE gc_segment-huge
    ).
  ENDMETHOD.


  METHOD calculate_prediction.
    rv_ = is_coef-intercept
        + is_coef-text_length       * is_features-text_length
        + is_coef-word_count        * is_features-word_count
        + is_coef-punctuation_count * is_features-punctuation_count
        + is_coef-digit_count       * is_features-digit_count
        + is_coef-whitespace_count  * is_features-whitespace_count
        + is_coef-line_count        * is_features-line_count
        + is_coef-sentence_count    * is_features-sentence_count
        + is_coef-letter_count      * is_features-letter_count
        + is_coef-bracket_count     * is_features-bracket_count
        + is_coef-char_per_word     * is_features-char_per_word.
  ENDMETHOD.


  METHOD get_coefficients.
    " Default implementation - subclasses should override
    " This returns zeros which will give poor predictions
    CLEAR rs_coef.
  ENDMETHOD.

ENDCLASS.
