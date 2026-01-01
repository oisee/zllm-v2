CLASS zcl_llm_00_yaac_ctx_prog DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.
    TYPES: string_t TYPE Zif_LLM_00_types=>string_t.
    TYPES:
      tt_d020s TYPE STANDARD TABLE OF d020s WITH KEY prog dnum .
    TYPES:
      tt_incl TYPE STANDARD TABLE OF syrepid WITH DEFAULT KEY .

    CLASS-METHODS get_src
      IMPORTING
        !iv_       TYPE string DEFAULT 'ZDOC_ABAP_CTX'
      EXPORTING
        !ev_desc   TYPE string
        !et_incl   TYPE string_t
      RETURNING
        VALUE(rt_) TYPE string_t .
    CLASS-METHODS get_doc
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(rv_) TYPE string .
    CLASS-METHODS get_doc_
      IMPORTING
        !iv_name   TYPE trobj_name
        !iv_type   TYPE trobjtype
      RETURNING
        VALUE(rv_) TYPE string .
    CLASS-METHODS new
      IMPORTING
        !is_       TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type
        !iv_main   TYPE syrepid
        !iv_incl   TYPE syrepid
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_yaac_ctx_prog .
    CLASS-METHODS get_scr_desc
      IMPORTING
        !it_       TYPE tt_d020s
      RETURNING
        VALUE(rt_) TYPE string_t .
  PRIVATE SECTION.

    DATA ms_ TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type .
    DATA mv_main TYPE syrepid .
    DATA mv_incl TYPE syrepid .

    CLASS-METHODS get_src_of
      IMPORTING
        !iv_       TYPE programm
      RETURNING
        VALUE(rt_) TYPE string_t .
    METHODS constructor
      IMPORTING
        !is_     TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type
        !iv_main TYPE syrepid
        !iv_incl TYPE syrepid .
ENDCLASS.



CLASS zcl_llm_00_yaac_ctx_prog IMPLEMENTATION.


  METHOD constructor.
    mv_main = iv_main.
    mv_incl = iv_incl.
    ms_     = is_    .
  ENDMETHOD.


  METHOD get_doc.

    DATA(ls_ctx) = zcl_llm_00_yaac_ctx=>get_context_type( CONV #( iv_ ) ).

    DATA(lt_doc) = zcl_llm_00_yaac_ctx_docu=>get_documentation(
                     iv_name = CONV #( ls_ctx-m-enclosing_obj_name )
                     iv_type = CONV #( ls_ctx-m-enclosing_object   )
                   ).

    DATA(lv_)     = ls_ctx-m-enclosing_obj_name.
    DATA(lv_type) = ls_ctx-m-enclosing_object.

    SELECT SINGLE *
      FROM trdirt
      WHERE name  = @lv_ AND
            sprsl = @sy-langu
      INTO @DATA(ls_trdirt).

    IF ls_trdirt IS NOT INITIAL.
      DATA(lv_desc) = |"~ { lv_type }: { lv_ } Description: { ls_trdirt-text }| && zif_col=>n.
    ENDIF.
*--------------------------------------------------------------------*
    DATA lt_d020s TYPE tt_d020s.
    SELECT *
      FROM d020s
      WHERE prog = @lv_
      INTO TABLE @lt_d020s.

    IF lt_d020s IS NOT INITIAL.
      DATA(lt_scr_desc) = get_scr_desc( lt_d020s ).
      DATA(lv_scr_desc) = zcl_llm=>tab_to_string( lt_scr_desc ).
    ENDIF.
*--------------------------------------------------------------------*
    "LO_CLS->CLASS_POOL
    DATA: lt_tp       TYPE SORTED TABLE OF textpool WITH UNIQUE KEY id key.
    READ TEXTPOOL lv_ INTO lt_tp LANGUAGE sy-langu.
    DATA: lt_ TYPE string_t.
    APPEND |"$. region    Texts for prog: { lv_ }\{| TO lt_.
    LOOP AT lt_tp REFERENCE INTO DATA(lr_tp) WHERE id NE 'S'.
      APPEND |"~ { lr_tp->key }: { lr_tp->entry } \| ({ lr_tp->id })| TO lt_.
    ENDLOOP.
    APPEND |"$. endregion Texts for prog: { lv_ }\}| TO lt_.
    APPEND `` TO lt_.
    DATA(lv_prog_texts) = zcl_llm=>tab_to_string( lt_ ) && zif_col=>n.
*--------------------------------------------------------------------*
    rv_ = lv_desc && lv_prog_texts && lv_scr_desc && zcl_llm=>tab_to_string( lt_doc ).
  ENDMETHOD.


  METHOD get_doc_.

    DATA(lv_)     = iv_name.
    DATA(lv_type) = iv_type.

    DATA(lt_doc) = zcl_llm_00_yaac_ctx_docu=>get_documentation(
                     iv_name = CONV #( lv_ )
                     iv_type = CONV #( lv_type )
                   ).

    SELECT SINGLE *
      FROM trdirt
      WHERE name  = @lv_ AND
            sprsl = @sy-langu
      INTO @DATA(ls_trdirt).

    IF ls_trdirt IS NOT INITIAL.
      DATA(lv_desc) = |"~ { lv_type }: { lv_ } Description: { ls_trdirt-text }| && zif_col=>n.
    ENDIF.
*--------------------------------------------------------------------*
    DATA lt_d020s TYPE tt_d020s.
    SELECT *
      FROM d020s
      WHERE prog = @lv_
      INTO TABLE @lt_d020s.

    IF lt_d020s IS NOT INITIAL.
      DATA(lt_scr_desc) = get_scr_desc( lt_d020s ).
      DATA(lv_scr_desc) = zcl_llm=>tab_to_string( lt_scr_desc ).
    ENDIF.
*--------------------------------------------------------------------*
    "LO_CLS->CLASS_POOL
    DATA: lt_tp       TYPE SORTED TABLE OF textpool WITH UNIQUE KEY id key.
    READ TEXTPOOL lv_ INTO lt_tp LANGUAGE sy-langu.
    IF lt_tp IS NOT INITIAL.
      DATA: lt_ TYPE string_t.
      APPEND |"$. region    Texts for { iv_type }: { lv_ }\{| TO lt_.
      LOOP AT lt_tp REFERENCE INTO DATA(lr_tp) WHERE id NE 'S'.
        APPEND |"~ { lr_tp->key }: { lr_tp->entry } \| ({ lr_tp->id })| TO lt_.
      ENDLOOP.
      APPEND |"$. endregion Texts for { iv_type }: { lv_ }\}| TO lt_.
      APPEND `` TO lt_.
      DATA(lv_prog_texts) = zcl_llm=>tab_to_string( lt_ ) && zif_col=>n.
    ENDIF.
*--------------------------------------------------------------------*
    rv_ = lv_desc && lv_prog_texts && lv_scr_desc && zcl_llm=>tab_to_string( lt_doc ).
  ENDMETHOD.


  METHOD get_scr_desc.
    TYPES:
      BEGIN OF ts_screen,
        prog TYPE d020s-prog,
        dnum TYPE d020s-dnum,
        id   TYPE string,
        text TYPE string,
        type TYPE string,
      END OF ts_screen .
    TYPES:
      tt_screen TYPE TABLE OF ts_screen WITH DEFAULT KEY .
*--------------------------------------------------------------------*
    IF it_ IS INITIAL.
      RETURN.
    ENDIF.
*    FIELD-SYMBOLS: <ls_screen>      LIKE LINE OF rt_screen,
*                   <ls_dynpro_list> LIKE LINE OF it_,
*                   <ls_fieldlist>   LIKE LINE OF lt_fl,
*                   <ls_text_pool>   LIKE LINE OF lt_tp,
*                   <ls_fieldtexts>  LIKE LINE OF lt_ft.

    DATA: lt_screen TYPE tt_screen.
    DATA: lt_tp         TYPE SORTED TABLE OF textpool WITH UNIQUE KEY id key,
          lv_field_type TYPE feld-gtyp.
    DATA(ls_) = it_[ 1 ].
    READ TEXTPOOL ls_-prog INTO lt_tp LANGUAGE sy-langu.

    LOOP AT it_ REFERENCE INTO DATA(lr_).
      CLEAR lt_screen.
      DATA: ls_header     TYPE d020s,
            lv_dynprotext TYPE d020t-dtxt,
            lt_params     TYPE TABLE OF d023s, "not used
            lt_ft         TYPE TABLE OF d021t,
            lt_fl         TYPE TABLE OF d021s.

      CALL FUNCTION 'RPY_DYNPRO_READ_NATIVE'
        EXPORTING
          progname         = lr_->prog
          dynnr            = lr_->dnum
        IMPORTING
          header           = ls_header
          dynprotext       = lv_dynprotext
        TABLES
          fieldlist        = lt_fl
          params           = lt_params
          fieldtexts       = lt_ft
        EXCEPTIONS
          cancelled        = 1
          not_found        = 2
          permission_error = 3
          OTHERS           = 4.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.

* Import texts

* Screen description
      APPEND VALUE #(
        prog = lr_->prog
        dnum = lr_->dnum
        type = 'SCREEN'
        id   = lr_->prog && '-' && lr_->dnum
        text = lv_dynprotext
      ) TO lt_screen.

      LOOP AT lt_fl REFERENCE INTO DATA(lr_fl) WHERE fnam NP '%*'.
        DATA(lv_id) = lr_fl->fnam.
        IF ls_header-type = 'S'.
          CASE lr_fl->grp3.
            WHEN 'PAR'.
              DATA(lv_text) = condense( VALUE #( lt_tp[ id = 'S' key = lv_id ]-entry OPTIONAL ) ).
              APPEND VALUE #(
                prog         = lr_->prog
                dnum         = lr_->dnum
                type         = lr_fl->grp3
                id   = lv_id
                text = lv_text
              ) TO lt_screen.

            WHEN 'LOW' OR 'HGH'.
              REPLACE ALL OCCURRENCES OF '-LOW' IN lv_id WITH ''.
              REPLACE ALL OCCURRENCES OF '-HIGH' IN lv_id WITH ''.

              lv_text = condense( VALUE #( lt_tp[ id = 'S' key = lv_id ]-entry OPTIONAL ) ).
              APPEND VALUE #(
                prog         = lr_->prog
                dnum         = lr_->dnum
                type         = lr_fl->grp3
                id   = lr_fl->fnam
                text = lv_text
              ) TO lt_screen.


            WHEN 'BLK'.
              lv_id = lr_fl->fnam+2(3).
              lv_text = condense( VALUE #( lt_tp[ id = 'I' key = lv_id ]-entry OPTIONAL ) ).
              APPEND VALUE #(
                prog         = lr_->prog
                dnum         = lr_->dnum
                type         = lr_fl->grp3
                id   = lv_id "lr_fl->fnam " lr_fl->fnam+2(3)
                text = lv_text
              ) TO lt_screen.
          ENDCASE.
** Program screen
        ELSE.
          lv_text = condense( VALUE #( lt_ft[ fldn = lv_id ]-dtxt OPTIONAL ) ).
          IF lv_text IS INITIAL.
            lv_text = condense( lr_fl->stxt ).
          ENDIF.
          APPEND VALUE #(
            prog         = lr_->prog
            dnum         = lr_->dnum
            type         = lr_fl->flg1
            id   = lr_fl->fnam " lr_fl->fnam+2(3)
            text = lv_text
          ) TO lt_screen.

        ENDIF.  "IF ls_header-type = 'S'.
      ENDLOOP. "LOOP AT lt_fl
      DELETE ADJACENT DUPLICATES FROM lt_screen COMPARING prog dnum id. "reduce SO LOW and HIGH
      APPEND `` TO rt_.
      APPEND |"$. region    Screen { lr_->dnum }-{ lv_dynprotext } elements \{| TO rt_.
      LOOP AT lt_screen REFERENCE INTO DATA(lr_screen).
        APPEND |"~ { lr_screen->id }: { lr_screen->text } \| ({ lr_screen->type })| TO rt_.
      ENDLOOP.
      APPEND |"$. endregion Screen { lr_->dnum }-{ lv_dynprotext } elements \}| TO rt_.
      APPEND `` TO rt_.
    ENDLOOP. "LOOP AT it_

  ENDMETHOD.


  METHOD get_src.
    TYPES:
      BEGIN OF ts_incl,
        name LIKE sy-repid,
      END OF ts_incl .
    TYPES:
      tt_incl TYPE TABLE OF ts_incl .
*--------------------------------------------------------------------*
    APPEND LINES OF get_src_of( CONV #( iv_ ) ) TO rt_.

    IF ev_desc IS REQUESTED.
      ev_desc = get_doc( iv_ ).
    ENDIF.

*--------------------------------------------------------------------*
    IF et_incl IS NOT REQUESTED.
      RETURN.
    ENDIF.
    DATA: lt_include TYPE tt_incl.
    CALL FUNCTION 'GET_INCLUDETAB'
      EXPORTING
        progname = iv_
      TABLES
        incltab  = lt_include.
    IF lt_include IS INITIAL.
      RETURN.
    ENDIF.

    APPEND `"$. region    all includes: {` TO et_incl.
    APPEND `` TO et_incl.
    LOOP AT lt_include REFERENCE INTO DATA(lr_include).
      APPEND `` TO et_incl.
      APPEND `"$. region    Include: ` && lr_include->name && ` {` TO et_incl.
      "APPEND |"~ Include: { lr_include->* }| TO rt_.
      APPEND LINES OF get_src_of( lr_include->name ) TO et_incl.
      APPEND `"$. endregion Include: ` && lr_include->name && ` {` TO et_incl.
      APPEND `` TO et_incl.
    ENDLOOP.
    APPEND `` TO et_incl.
    APPEND `"$. endregion all includes: }` TO et_incl.

  ENDMETHOD.


  METHOD get_src_of.
    READ REPORT iv_ INTO rt_.
  ENDMETHOD.


  METHOD new.

    ro_ = NEW #(
      iv_main = iv_main
      iv_incl = iv_incl
      is_     = is_
    ).

  ENDMETHOD.
ENDCLASS.
