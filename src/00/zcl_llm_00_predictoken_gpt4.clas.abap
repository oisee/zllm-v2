*----------------------------------------------------------------------*
* Class ZCL_LLM_00_PREDICTOKEN_GPT4
* Token predictor for GPT4 - Content-aware segmented regression
*----------------------------------------------------------------------*
CLASS zcl_llm_00_predictoken_gpt4 DEFINITION
  PUBLIC
  INHERITING FROM zcl_llm_00_predictoken_base
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS constructor.

  PROTECTED SECTION.
    METHODS get_coefficients REDEFINITION.

  PRIVATE SECTION.
    " ABAP coefficients
    CONSTANTS c_ab_t_int TYPE f VALUE '-3.8913924175'.
    CONSTANTS c_ab_t_txtlen TYPE f VALUE '0.1752091111'.
    CONSTANTS c_ab_t_wrdcnt TYPE f VALUE '0.1643019150'.
    CONSTANTS c_ab_t_pnct TYPE f VALUE '0.2434423953'.
    CONSTANTS c_ab_t_digit TYPE f VALUE '0.0000000000'.
    CONSTANTS c_ab_t_wspace TYPE f VALUE '0.1643019150'.
    CONSTANTS c_ab_t_line TYPE f VALUE '0.0000000000'.
    CONSTANTS c_ab_t_sent TYPE f VALUE '0.2434423953'.
    CONSTANTS c_ab_t_letter TYPE f VALUE '0.1848034006'.
    CONSTANTS c_ab_t_brkt TYPE f VALUE '-0.2763818548'.
    CONSTANTS c_ab_t_cpw TYPE f VALUE '0.0023810501'.
    CONSTANTS c_ab_s_int TYPE f VALUE '-15.1130854138'.
    CONSTANTS c_ab_s_txtlen TYPE f VALUE '0.0288315547'.
    CONSTANTS c_ab_s_wrdcnt TYPE f VALUE '1.0633656098'.
    CONSTANTS c_ab_s_pnct TYPE f VALUE '4.0891861434'.
    CONSTANTS c_ab_s_digit TYPE f VALUE '0.4580641973'.
    CONSTANTS c_ab_s_wspace TYPE f VALUE '0.0427889171'.
    CONSTANTS c_ab_s_line TYPE f VALUE '-0.6251042138'.
    CONSTANTS c_ab_s_sent TYPE f VALUE '-2.9803330802'.
    CONSTANTS c_ab_s_letter TYPE f VALUE '0.0441620129'.
    CONSTANTS c_ab_s_brkt TYPE f VALUE '3.5518625151'.
    CONSTANTS c_ab_s_cpw TYPE f VALUE '2.5690882823'.
    CONSTANTS c_ab_m_int TYPE f VALUE '-29.5177522974'.
    CONSTANTS c_ab_m_txtlen TYPE f VALUE '-0.0059190314'.
    CONSTANTS c_ab_m_wrdcnt TYPE f VALUE '0.8105935606'.
    CONSTANTS c_ab_m_pnct TYPE f VALUE '-0.2261635504'.
    CONSTANTS c_ab_m_digit TYPE f VALUE '-0.1251662235'.
    CONSTANTS c_ab_m_wspace TYPE f VALUE '-0.3107273121'.
    CONSTANTS c_ab_m_line TYPE f VALUE '-0.1398382409'.
    CONSTANTS c_ab_m_sent TYPE f VALUE '-0.3651483936'.
    CONSTANTS c_ab_m_letter TYPE f VALUE '0.5516723846'.
    CONSTANTS c_ab_m_brkt TYPE f VALUE '-0.2546541876'.
    CONSTANTS c_ab_m_cpw TYPE f VALUE '-0.1892403335'.
    CONSTANTS c_ab_l_int TYPE f VALUE '16.5118917734'.
    CONSTANTS c_ab_l_txtlen TYPE f VALUE '0.6649513470'.
    CONSTANTS c_ab_l_wrdcnt TYPE f VALUE '0.3763040613'.
    CONSTANTS c_ab_l_pnct TYPE f VALUE '-1.2174151607'.
    CONSTANTS c_ab_l_digit TYPE f VALUE '0.5936815838'.
    CONSTANTS c_ab_l_wspace TYPE f VALUE '-0.3459640328'.
    CONSTANTS c_ab_l_line TYPE f VALUE '-3.7871472294'.
    CONSTANTS c_ab_l_sent TYPE f VALUE '4.3755739887'.
    CONSTANTS c_ab_l_letter TYPE f VALUE '-0.4634473778'.
    CONSTANTS c_ab_l_brkt TYPE f VALUE '-0.1412363040'.
    CONSTANTS c_ab_l_cpw TYPE f VALUE '0.5044424957'.
    CONSTANTS c_ab_h_int TYPE f VALUE '-340.8087492094'.
    CONSTANTS c_ab_h_txtlen TYPE f VALUE '0.3182621425'.
    CONSTANTS c_ab_h_wrdcnt TYPE f VALUE '1.4162508888'.
    CONSTANTS c_ab_h_pnct TYPE f VALUE '-0.1548505542'.
    CONSTANTS c_ab_h_digit TYPE f VALUE '0.0047435324'.
    CONSTANTS c_ab_h_wspace TYPE f VALUE '-0.4302489189'.
    CONSTANTS c_ab_h_line TYPE f VALUE '0.0914548164'.
    CONSTANTS c_ab_h_sent TYPE f VALUE '-0.0131279108'.
    CONSTANTS c_ab_h_letter TYPE f VALUE '-0.0952181355'.
    CONSTANTS c_ab_h_brkt TYPE f VALUE '0.4256915577'.
    CONSTANTS c_ab_h_cpw TYPE f VALUE '-0.0122799450'.
    " Prose coefficients (fallback)
    CONSTANTS c_pr_m_int TYPE f VALUE '-3.6521759147'.
    CONSTANTS c_pr_m_txtlen TYPE f VALUE '1.5306032130'.
    CONSTANTS c_pr_m_wrdcnt TYPE f VALUE '0.8957228976'.
    CONSTANTS c_pr_m_pnct TYPE f VALUE '-1.1762045210'.
    CONSTANTS c_pr_m_digit TYPE f VALUE '0.0000000000'.
    CONSTANTS c_pr_m_wspace TYPE f VALUE '-1.5215150062'.
    CONSTANTS c_pr_m_line TYPE f VALUE '1.2596423686'.
    CONSTANTS c_pr_m_sent TYPE f VALUE '-0.1413834924'.
    CONSTANTS c_pr_m_letter TYPE f VALUE '-1.5014297457'.
    CONSTANTS c_pr_m_brkt TYPE f VALUE '0.0000000000'.
    CONSTANTS c_pr_m_cpw TYPE f VALUE '-0.0597424365'.
ENDCLASS.

CLASS zcl_llm_00_predictoken_gpt4 IMPLEMENTATION.
  METHOD constructor.
    super->constructor( ).
    mv_model_name = 'GPT4'.
  ENDMETHOD.

  METHOD get_coefficients.
    " Simplified: use ABAP coefficients for code, prose for rest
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
      " Fallback to prose medium coefficients
      rs_coef = VALUE #( intercept = c_pr_m_int text_length = c_pr_m_txtlen
        word_count = c_pr_m_wrdcnt punctuation_count = c_pr_m_pnct
        digit_count = c_pr_m_digit whitespace_count = c_pr_m_wspace
        line_count = c_pr_m_line sentence_count = c_pr_m_sent
        letter_count = c_pr_m_letter bracket_count = c_pr_m_brkt
        char_per_word = c_pr_m_cpw ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
