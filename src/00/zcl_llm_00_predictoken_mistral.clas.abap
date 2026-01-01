*----------------------------------------------------------------------*
* Class ZCL_LLM_00_PREDICTOKEN_MISTRAL
* Token predictor for Mistral - Content-aware segmented regression
*----------------------------------------------------------------------*
CLASS zcl_llm_00_predictoken_mistral DEFINITION
  PUBLIC
  INHERITING FROM zcl_llm_00_predictoken_base
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS constructor.

  PROTECTED SECTION.
    METHODS get_coefficients REDEFINITION.

  PRIVATE SECTION.
    " ABAP coefficients for Mistral tokenizer
    CONSTANTS c_ab_t_int TYPE f VALUE '-3.8740916252'.
    CONSTANTS c_ab_t_txtlen TYPE f VALUE '0.1628058631'.
    CONSTANTS c_ab_t_wrdcnt TYPE f VALUE '0.1526649067'.
    CONSTANTS c_ab_t_pnct TYPE f VALUE '0.2261968310'.
    CONSTANTS c_ab_t_digit TYPE f VALUE '0.0000000000'.
    CONSTANTS c_ab_t_wspace TYPE f VALUE '0.1526649067'.
    CONSTANTS c_ab_t_line TYPE f VALUE '0.0000000000'.
    CONSTANTS c_ab_t_sent TYPE f VALUE '0.2261968310'.
    CONSTANTS c_ab_t_letter TYPE f VALUE '0.1717160377'.
    CONSTANTS c_ab_t_brkt TYPE f VALUE '-0.2567900746'.
    CONSTANTS c_ab_t_cpw TYPE f VALUE '0.0022121747'.
    CONSTANTS c_ab_s_int TYPE f VALUE '-14.0541622977'.
    CONSTANTS c_ab_s_txtlen TYPE f VALUE '0.0267955413'.
    CONSTANTS c_ab_s_wrdcnt TYPE f VALUE '0.9883611556'.
    CONSTANTS c_ab_s_pnct TYPE f VALUE '3.8013970254'.
    CONSTANTS c_ab_s_digit TYPE f VALUE '0.4258006825'.
    CONSTANTS c_ab_s_wspace TYPE f VALUE '0.0397806549'.
    CONSTANTS c_ab_s_line TYPE f VALUE '-0.5811792550'.
    CONSTANTS c_ab_s_sent TYPE f VALUE '-2.7706764155'.
    CONSTANTS c_ab_s_letter TYPE f VALUE '0.0410496816'.
    CONSTANTS c_ab_s_brkt TYPE f VALUE '3.3014878780'.
    CONSTANTS c_ab_s_cpw TYPE f VALUE '2.3879008831'.
    CONSTANTS c_ab_m_int TYPE f VALUE '-27.4332963497'.
    CONSTANTS c_ab_m_txtlen TYPE f VALUE '-0.0055016870'.
    CONSTANTS c_ab_m_wrdcnt TYPE f VALUE '0.7533628920'.
    CONSTANTS c_ab_m_pnct TYPE f VALUE '-0.2102073753'.
    CONSTANTS c_ab_m_digit TYPE f VALUE '-0.1163367527'.
    CONSTANTS c_ab_m_wspace TYPE f VALUE '-0.2888430979'.
    CONSTANTS c_ab_m_line TYPE f VALUE '-0.1299982298'.
    CONSTANTS c_ab_m_sent TYPE f VALUE '-0.3394141065'.
    CONSTANTS c_ab_m_letter TYPE f VALUE '0.5127696697'.
    CONSTANTS c_ab_m_brkt TYPE f VALUE '-0.2367083445'.
    CONSTANTS c_ab_m_cpw TYPE f VALUE '-0.1759040067'.
    CONSTANTS c_ab_l_int TYPE f VALUE '15.3528920892'.
    CONSTANTS c_ab_l_txtlen TYPE f VALUE '0.6180323866'.
    CONSTANTS c_ab_l_wrdcnt TYPE f VALUE '0.3497905044'.
    CONSTANTS c_ab_l_pnct TYPE f VALUE '-1.1315825199'.
    CONSTANTS c_ab_l_digit TYPE f VALUE '0.5518892958'.
    CONSTANTS c_ab_l_wspace TYPE f VALUE '-0.3215694127'.
    CONSTANTS c_ab_l_line TYPE f VALUE '-3.5202019098'.
    CONSTANTS c_ab_l_sent TYPE f VALUE '4.0672074424'.
    CONSTANTS c_ab_l_letter TYPE f VALUE '-0.4307689626'.
    CONSTANTS c_ab_l_brkt TYPE f VALUE '-0.1313100393'.
    CONSTANTS c_ab_l_cpw TYPE f VALUE '0.4689016753'.
    CONSTANTS c_ab_h_int TYPE f VALUE '-316.8117317543'.
    CONSTANTS c_ab_h_txtlen TYPE f VALUE '0.2958804065'.
    CONSTANTS c_ab_h_wrdcnt TYPE f VALUE '1.3163892260'.
    CONSTANTS c_ab_h_pnct TYPE f VALUE '-0.1439472184'.
    CONSTANTS c_ab_h_digit TYPE f VALUE '0.0044097802'.
    CONSTANTS c_ab_h_wspace TYPE f VALUE '-0.3999702379'.
    CONSTANTS c_ab_h_line TYPE f VALUE '0.0850152694'.
    CONSTANTS c_ab_h_sent TYPE f VALUE '-0.0122032298'.
    CONSTANTS c_ab_h_letter TYPE f VALUE '-0.0885227987'.
    CONSTANTS c_ab_h_brkt TYPE f VALUE '0.3957050609'.
    CONSTANTS c_ab_h_cpw TYPE f VALUE '-0.0114164305'.
    " Prose coefficients (fallback)
    CONSTANTS c_pr_m_int TYPE f VALUE '-3.3955074538'.
    CONSTANTS c_pr_m_txtlen TYPE f VALUE '1.4227671814'.
    CONSTANTS c_pr_m_wrdcnt TYPE f VALUE '0.8327070093'.
    CONSTANTS c_pr_m_pnct TYPE f VALUE '-1.0934191291'.
    CONSTANTS c_pr_m_digit TYPE f VALUE '0.0000000000'.
    CONSTANTS c_pr_m_wspace TYPE f VALUE '-1.4143101820'.
    CONSTANTS c_pr_m_line TYPE f VALUE '1.1709749929'.
    CONSTANTS c_pr_m_sent TYPE f VALUE '-0.1314288006'.
    CONSTANTS c_pr_m_letter TYPE f VALUE '-1.3956015936'.
    CONSTANTS c_pr_m_brkt TYPE f VALUE '0.0000000000'.
    CONSTANTS c_pr_m_cpw TYPE f VALUE '-0.0555293177'.
ENDCLASS.

CLASS zcl_llm_00_predictoken_mistral IMPLEMENTATION.
  METHOD constructor.
    super->constructor( ).
    mv_model_name = 'MISTRAL'.
  ENDMETHOD.

  METHOD get_coefficients.
    IF iv_content_type = 'abap'.
      CASE iv_segment.
        WHEN 'tiny'.
          rs_coef = VALUE #( intercept = c_ab_t_int text_length = c_ab_t_txtlen
            word_count = c_ab_t_wrdcnt punctuation_count = c_ab_t_pnct
            digit_count = c_ab_t_digit whitespace_count = c_ab_t_wspace
            line_count = c_ab_t_line sentence_count = c_ab_t_sent
            letter_count = c_ab_t_letter bracket_count = c_ab_t_brkt
            char_per_word = c_ab_t_cpw ).
        WHEN 'short'.
          rs_coef = VALUE #( intercept = c_ab_s_int text_length = c_ab_s_txtlen
            word_count = c_ab_s_wrdcnt punctuation_count = c_ab_s_pnct
            digit_count = c_ab_s_digit whitespace_count = c_ab_s_wspace
            line_count = c_ab_s_line sentence_count = c_ab_s_sent
            letter_count = c_ab_s_letter bracket_count = c_ab_s_brkt
            char_per_word = c_ab_s_cpw ).
        WHEN 'medium'.
          rs_coef = VALUE #( intercept = c_ab_m_int text_length = c_ab_m_txtlen
            word_count = c_ab_m_wrdcnt punctuation_count = c_ab_m_pnct
            digit_count = c_ab_m_digit whitespace_count = c_ab_m_wspace
            line_count = c_ab_m_line sentence_count = c_ab_m_sent
            letter_count = c_ab_m_letter bracket_count = c_ab_m_brkt
            char_per_word = c_ab_m_cpw ).
        WHEN 'long'.
          rs_coef = VALUE #( intercept = c_ab_l_int text_length = c_ab_l_txtlen
            word_count = c_ab_l_wrdcnt punctuation_count = c_ab_l_pnct
            digit_count = c_ab_l_digit whitespace_count = c_ab_l_wspace
            line_count = c_ab_l_line sentence_count = c_ab_l_sent
            letter_count = c_ab_l_letter bracket_count = c_ab_l_brkt
            char_per_word = c_ab_l_cpw ).
        WHEN 'huge'.
          rs_coef = VALUE #( intercept = c_ab_h_int text_length = c_ab_h_txtlen
            word_count = c_ab_h_wrdcnt punctuation_count = c_ab_h_pnct
            digit_count = c_ab_h_digit whitespace_count = c_ab_h_wspace
            line_count = c_ab_h_line sentence_count = c_ab_h_sent
            letter_count = c_ab_h_letter bracket_count = c_ab_h_brkt
            char_per_word = c_ab_h_cpw ).
        WHEN OTHERS.
          rs_coef = VALUE #( intercept = c_ab_m_int text_length = c_ab_m_txtlen
            word_count = c_ab_m_wrdcnt punctuation_count = c_ab_m_pnct
            digit_count = c_ab_m_digit whitespace_count = c_ab_m_wspace
            line_count = c_ab_m_line sentence_count = c_ab_m_sent
            letter_count = c_ab_m_letter bracket_count = c_ab_m_brkt
            char_per_word = c_ab_m_cpw ).
      ENDCASE.
    ELSE.
      rs_coef = VALUE #( intercept = c_pr_m_int text_length = c_pr_m_txtlen
        word_count = c_pr_m_wrdcnt punctuation_count = c_pr_m_pnct
        digit_count = c_pr_m_digit whitespace_count = c_pr_m_wspace
        line_count = c_pr_m_line sentence_count = c_pr_m_sent
        letter_count = c_pr_m_letter bracket_count = c_pr_m_brkt
        char_per_word = c_pr_m_cpw ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
