CLASS zcl_llm_00_eac_json DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    TYPES: string_t TYPE zif_llm_00_types=>string_t.
    TYPES:
      tt_pad_pos TYPE TABLE OF i WITH DEFAULT KEY .
    TYPES:
      BEGIN OF ts_line_json,
        k TYPE i,
        v TYPE string,
      END OF ts_line_json .
    TYPES:
      tt_line_json TYPE STANDARD TABLE OF ts_line_json WITH KEY k .
    TYPES:
      BEGIN OF ts_ac_json,
        result TYPE tt_line_json,
      END OF ts_ac_json .
    TYPES:
      BEGIN OF ts_ac,
        id         TYPE i,
        id_txt     TYPE string,
        annotation TYPE string,
        type       TYPE string,
        extra      TYPE string,
      END OF ts_ac .
    TYPES:
      tt_ac TYPE STANDARD TABLE OF ts_ac WITH KEY id .

    CLASS-DATA gv_pad TYPE string .
    CLASS-DATA gt_pad_pos TYPE tt_pad_pos .

    CLASS-METHODS class_constructor .
    METHODS constructor
      IMPORTING
        !iv_id               TYPE string
        !iv_tag_open         TYPE string
        !iv_tag_close        TYPE string
        !iv_co_prefix        TYPE string
        !iv_co_inline        TYPE string
        !iv_co_prefix_search TYPE string .
    CLASS-METHODS new
      IMPORTING
        !iv_id               TYPE string DEFAULT `id="(\d+)"`
        !iv_tag_open         TYPE string DEFAULT '<co[^>]*>'
        !iv_tag_close        TYPE string DEFAULT '</co>'
        !iv_co_prefix        TYPE string DEFAULT ` "~ `
        !iv_co_inline        TYPE string DEFAULT ` "~ `
        !iv_co_prefix_search TYPE string DEFAULT `"~ `
      RETURNING
        VALUE(ro_)           TYPE REF TO zcl_llm_00_eac_json .
    METHODS extract
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(rt_) TYPE tt_ac .
    METHODS merge
      IMPORTING
        !iv_src                    TYPE string
        !it_ac                     TYPE tt_ac
        !iv_append_zero_id_comment TYPE sap_bool OPTIONAL
      RETURNING
        VALUE(rv_)                 TYPE string .
    METHODS merge_t
      IMPORTING
        !it_src                    TYPE string_t
        !it_ac                     TYPE tt_ac
        !iv_append_zero_id_comment TYPE sap_bool OPTIONAL
      RETURNING
        VALUE(rv_)                 TYPE string .
    CLASS-METHODS pad
      IMPORTING
        !iv_       TYPE i
      RETURNING
        VALUE(rv_) TYPE string .
    CLASS-METHODS align
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(rv_) TYPE string .
  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA:
      mv_id               TYPE string,
      mv_tag_open         TYPE string,
      mv_tag_close        TYPE string,
      mv_co_prefix        TYPE string,
      mv_co_prefix_search TYPE string,
      mv_co_inline        TYPE string.

    CLASS-DATA go_tf TYPE REF TO zcl_llm_00_text_format.
    DATA mo_tf TYPE REF TO zcl_llm_00_text_format.
ENDCLASS.



CLASS ZCL_LLM_00_EAC_JSON IMPLEMENTATION.


  METHOD align.
    rv_ = iv_.
    DATA(lv_len) = strlen( iv_ ).
    LOOP AT gt_pad_pos INTO DATA(lv_).
      IF lv_len < lv_.
        DATA(lv_pad) = lv_ - lv_len.
        rv_ = rv_ && pad( lv_pad ).
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD class_constructor.
    gv_pad = `    `. "len 4
    DO 6 TIMES.
      gv_pad = gv_pad && gv_pad.
    ENDDO.

    gt_pad_pos = VALUE #(
      ( 1  )
      ( 58 )
      ( 64 )
      ( 70 )
      ( 75 )
    ).

    go_tf = zcl_llm_00_text_format=>new( ).
  ENDMETHOD.


  METHOD constructor.
    " Assigning the input parameters to the instance attributes
    mv_co_prefix        = iv_co_prefix.
    mv_co_inline        = iv_co_inline.
    " Assigning the input parameters to the instance attributes
    mv_id               = iv_id.
    mv_tag_open         = iv_tag_open.
    mv_tag_close        = iv_tag_close.
    mv_co_prefix_search = iv_co_prefix_search.
    mo_tf = go_tf.
  ENDMETHOD.


  METHOD extract.
    "DATA:ls_ TYPE ts_ac_json.
    DATA:lt_ TYPE tt_line_json .
    zcl_llm_00_json=>from_json(
      EXPORTING
        json = iv_
      CHANGING
        data = lt_
    ).

*    IF ls_-result IS INITIAL.
*      RETURN.
*    ENDIF.

    IF lt_ IS INITIAL.
      RETURN.
    ENDIF.

    "LOOP AT ls_-result REFERENCE INTO DATA(lr_).
    LOOP AT lt_ REFERENCE INTO DATA(lr_).
      APPEND VALUE #(
        id         = lr_->k
        annotation = lr_->v
      ) TO rt_.
    ENDLOOP.
  ENDMETHOD.


  METHOD merge.
    rv_ = iv_src.
    IF it_ac IS INITIAL.
      RETURN.
    ENDIF.
*    DATA: lt_src TYPE string_t.
*    DATA: rt_    TYPE string_t.
*    REPLACE ALL OCCURRENCES OF zif_col=>cr_lf IN rv_ WITH zif_col=>n.
*    SPLIT rv_ AT zif_col=>n INTO TABLE lt_src.
    DATA(lt_src) = zcl_llm=>string_to_tab( iv_src ).

    rv_ = merge_t(
      it_src                    = lt_src
      it_ac                     = it_ac
      iv_append_zero_id_comment = iv_append_zero_id_comment
    ).

  ENDMETHOD.


  METHOD merge_t.
    "default output = it_src "source
    rv_ = zcl_llm=>tab_to_string( it_src ).
*--------------------------------------------------------------------*
    IF it_ac IS INITIAL.
      RETURN.
    ENDIF.
    IF it_src IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    DATA: rt_    TYPE string_t.
    DATA(lt_src) = it_src.

    LOOP AT lt_src REFERENCE INTO DATA(lr_src).
      DATA(lv_inline) = abap_false.
      DATA(lv_prefix) = mv_co_prefix.
      DATA(lv_) = condense( lr_src->* ).
      IF lv_ IS INITIAL.
        APPEND lr_src->* TO rt_. "empty line -> add to source
        CONTINUE.
      ENDIF.
      DATA(lv_head) = ``.
      DATA(lv_tail) = ``.

      IF lv_+0(1) NE '"' AND
         lv_+0(1) NE '*'. "not a comment and not inline comment - skip/bypass
        SPLIT lr_src->* AT mv_co_prefix_search INTO lv_head lv_tail.
        IF lv_tail IS INITIAL.
          APPEND lr_src->* TO rt_. " code, no comments -> add to source
          CONTINUE.
        ENDIF.
        FIND FIRST OCCURRENCE OF REGEX mv_tag_open && '.*' && mv_tag_close
          IN lv_tail MATCH COUNT DATA(lv_match_count).
        IF sy-subrc NE 0.
          APPEND lr_src->* TO rt_.
          CONTINUE.
        ENDIF.
        lv_ = lv_tail.
        lv_inline = 'X'.   "inline comment case
        lv_prefix = mv_co_inline.
      ENDIF.
*--------------------------------------------------------------------*
      FIND FIRST OCCURRENCE OF REGEX mv_id IN lv_ RESULTS DATA(ls_id).
      IF sy-subrc NE 0.
        APPEND lr_src->* TO rt_. " comment, but id is not found -> add to source
        CONTINUE.
      ELSEIF ls_id-submatches IS NOT INITIAL.
        DATA(ls_) = VALUE ts_ac( ).
        DATA(lv_off) = ls_id-submatches[ 1 ]-offset.
        DATA(lv_len) = ls_id-submatches[ 1 ]-length.
        ls_-id_txt = lv_+lv_off(lv_len).
        ls_-id = CONV i( ls_-id_txt ).
        IF ls_-id_txt IS NOT INITIAL.
          DATA(lr_ac) = REF #( it_ac[ id = ls_-id ] OPTIONAL ).
          IF lr_ac IS NOT BOUND.
            APPEND lr_src->* TO rt_." comment, but id is not found -> add to source
            CONTINUE.
          ELSEIF lr_ac IS BOUND AND lr_ac->annotation IS INITIAL.
            IF lv_inline = 'X'.
              "APPEND lr_src->* TO rt_." comment, but annotation is blank -> add to source, but only head.
              APPEND lv_head TO rt_.
              CONTINUE.
            ELSE.
              APPEND lr_src->* TO rt_." comment, but annotation is blank -> add to source
              CONTINUE.
            ENDIF.
          ELSE.
            IF lv_inline = 'X'.
              DATA(lv_comment) = me->align( lv_head ) && mv_co_inline && lr_ac->annotation.
            ELSE.
              lv_comment = mv_co_prefix && lr_ac->annotation.
            ENDIF.
            APPEND lv_comment TO rt_.
          ENDIF.
        ENDIF.
      ENDIF.
    ENDLOOP.

    DATA(lv_lines) = lines( rt_ ).
    rv_ = zcl_llm=>tab_to_string( rt_ ).
*--------------------------------------------------------------------*
    IF iv_append_zero_id_comment IS INITIAL.
      RETURN.
    ENDIF.
    DATA:lt_ac0 TYPE string_t.
    LOOP AT it_ac REFERENCE INTO lr_ac WHERE id = 0 AND annotation IS NOT INITIAL.
      APPEND me->align( mv_co_prefix ) && lr_ac->annotation TO lt_ac0.
    ENDLOOP.

    DATA(lv_ac0) = zcl_llm=>tab_to_string( lt_ac0 ).
    DATA(lv_ac0_formatted) = mo_tf->format_and_comment( lv_ac0 ).

    rv_ = lv_ac0_formatted && zif_col=>n && rv_.

  ENDMETHOD.


  METHOD new.
    ro_ = NEW zcl_llm_00_eac_json(
      iv_id               = iv_id
      iv_co_prefix        = iv_co_prefix
      iv_co_inline        = iv_co_inline
      iv_co_prefix_search = iv_co_prefix_search
      iv_tag_open         = iv_tag_open
      iv_tag_close        = iv_tag_close
    ).
  ENDMETHOD.


  METHOD pad.
    IF iv_ >= 1.
      rv_ = substring( val = gv_pad len = iv_ ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
