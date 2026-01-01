*----------------------------------------------------------------------*
* Interface ZIF_LLM_00_PREDICTOKEN_V2
* Token prediction interface v2 with content-aware segmented models
*----------------------------------------------------------------------*
INTERFACE zif_llm_00_predictoken_v2 PUBLIC.

  TYPES:
    BEGIN OF ty_features,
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
    END OF ty_features.

  TYPES:
    BEGIN OF ty_prediction,
      tokens       TYPE i,
      content_type TYPE string,
      confidence   TYPE f,
      segment      TYPE string,
    END OF ty_prediction.

  TYPES ty_content_type TYPE string.

  CONSTANTS:
    BEGIN OF gc_content_type,
      abap       TYPE ty_content_type VALUE 'abap',
      python     TYPE ty_content_type VALUE 'python',
      javascript TYPE ty_content_type VALUE 'javascript',
      json       TYPE ty_content_type VALUE 'json',
      prose      TYPE ty_content_type VALUE 'prose',
      auto       TYPE ty_content_type VALUE 'auto',
    END OF gc_content_type.

  CONSTANTS:
    BEGIN OF gc_segment,
      tiny   TYPE string VALUE 'tiny',
      short  TYPE string VALUE 'short',
      medium TYPE string VALUE 'medium',
      long   TYPE string VALUE 'long',
      huge   TYPE string VALUE 'huge',
    END OF gc_segment.

  "! Predict token count for text
  "! @parameter iv_text | Input text
  "! @parameter iv_content_type | Content type (optional, auto-detect if not provided)
  "! @parameter rv_tokens | Predicted token count
  METHODS predict
    IMPORTING
      iv_text         TYPE string
      iv_content_type TYPE ty_content_type DEFAULT gc_content_type-auto
    RETURNING
      VALUE(rv_tokens) TYPE i.

  "! Predict with detailed result
  "! @parameter iv_text | Input text
  "! @parameter iv_content_type | Content type (optional)
  "! @parameter rs_result | Prediction result with metadata
  METHODS predict_detailed
    IMPORTING
      iv_text         TYPE string
      iv_content_type TYPE ty_content_type DEFAULT gc_content_type-auto
    RETURNING
      VALUE(rs_result) TYPE ty_prediction.

  "! Extract features from text
  "! @parameter iv_text | Input text
  "! @parameter rs_features | Extracted features
  METHODS extract_features
    IMPORTING
      iv_text TYPE string
    RETURNING
      VALUE(rs_features) TYPE ty_features.

  "! Detect content type
  "! @parameter iv_text | Input text
  "! @parameter rv_type | Detected content type
  METHODS detect_content_type
    IMPORTING
      iv_text TYPE string
    RETURNING
      VALUE(rv_type) TYPE ty_content_type.

  "! Get model name (e.g., 'GPT4', 'MISTRAL')
  "! @parameter rv_name | Model name
  METHODS get_model_name
    RETURNING
      VALUE(rv_name) TYPE string.

ENDINTERFACE.
