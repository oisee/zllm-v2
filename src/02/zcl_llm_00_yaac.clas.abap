CLASS zcl_llm_00_yaac DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES: string_t TYPE Zif_LLM_00_types=>string_t.
    INTERFACES zif_llm_00_yaac_ae .

    ALIASES completion_results
      FOR zif_llm_00_yaac_ae~completion_results .
    ALIASES ts_completion_value
      FOR zif_llm_00_yaac_ae~ts_completion_value .
    ALIASES ts_ctx
      FOR zif_llm_00_yaac_ae~ts_ctx .
    ALIASES ts_ctx_type
      FOR zif_llm_00_yaac_ae~ts_ctx_type .
    ALIASES tt_completion_value
      FOR zif_llm_00_yaac_ae~tt_completion_value .
    ALIASES t_user_settings
      FOR zif_llm_00_yaac_ae~t_user_settings .

    TYPES:
      BEGIN OF ts_src_and_dep,
        src TYPE string,
        dep TYPE string,
      END OF ts_src_and_dep .
    TYPES:
      BEGIN OF ts_clas_desc,
        src  TYPE string_t,
        test TYPE string_t,
        desc TYPE string,
      END OF ts_clas_desc .
    TYPES:
*--------------------------------------------------------------------*
      BEGIN OF ts_max_items,
        prefix_len TYPE i,
        max_main   TYPE i,
        max_second TYPE i,
      END   OF ts_max_items .
    TYPES:
      tt_max_items TYPE SORTED TABLE OF ts_max_items
                                               WITH UNIQUE KEY prefix_len .
    TYPES:
      BEGIN OF ts_text_element,
        key         TYPE textpoolky,
        length      TYPE textpoolln,
        mastervalue TYPE string,
        translation TYPE string,
      END   OF ts_text_element .
    TYPES:
      tt_textpool TYPE SORTED TABLE OF textpool WITH UNIQUE KEY id key .
    TYPES:
      tt_text_element TYPE SORTED TABLE OF ts_text_element WITH UNIQUE KEY key .
    TYPES:
      BEGIN OF ts_message,
        msgnr TYPE msgnr,
        text  TYPE natxt,
      END   OF ts_message .
    TYPES:
      tt_message TYPE SORTED TABLE OF ts_message WITH UNIQUE KEY msgnr .
    TYPES:
      BEGIN OF ts_builtin_function,
        fctname TYPE string,
        sig     TYPE i,
      END OF ts_builtin_function .
    TYPES:
      tt_builtin_function TYPE HASHED TABLE OF ts_builtin_function WITH UNIQUE KEY fctname .
    TYPES:
      BEGIN OF ts_builtin_parameter,
        sig     TYPE i,           " index of signature
        parname TYPE string,      " - parameter name
        textid  TYPE c LENGTH 3,  "   text-element id
        text    TYPE string,      "   text
        inc_sig TYPE i,           " - OR: index of included signature
      END OF ts_builtin_parameter .
    TYPES:
      tt_builtin_parameter TYPE SORTED TABLE OF ts_builtin_parameter WITH NON-UNIQUE KEY sig parname .

    CONSTANTS progtype_class TYPE subc VALUE 'K' ##NO_TEXT.
    CONSTANTS progtype_include TYPE subc VALUE 'I' ##NO_TEXT.
    CONSTANTS progtype_fugr TYPE subc VALUE 'F' ##NO_TEXT.
    CONSTANTS progtype_subpool TYPE subc VALUE 'S' ##NO_TEXT.
    CONSTANTS progtype_modpool TYPE subc VALUE 'M' ##NO_TEXT.
    CONSTANTS progtype_typepool TYPE subc VALUE 'T' ##NO_TEXT.
    CONSTANTS progtype_exec TYPE subc VALUE '1' ##NO_TEXT.
    DATA m_context_provider TYPE REF TO if_abap_context_provider .
    CONSTANTS c_all_components TYPE i VALUE cl_abap_math=>max_int4 ##NO_TEXT.
    CONSTANTS:
      BEGIN OF token_cat,
        undef              TYPE int1 VALUE 0,  " undefined token category
        identifier         TYPE int1 VALUE 1,  " identifier
        operator           TYPE int1 VALUE 2,  " operator
        token_operator     TYPE int1 VALUE 3,  " component select operator (e.g. ~)
        ws                 TYPE int1 VALUE 4,  " whitespace
        comment            TYPE int1 VALUE 5,  " comment
        literal            TYPE int1 VALUE 6,  " literal
        maybe_keyword      TYPE int1 VALUE 7,  " looks like a keyword, but might be anidentifer
        cat_keyword        TYPE int1 VALUE 8,  " keyword
        cat_strict_keyword TYPE int1 VALUE 9,  " definately keyword
        cat_incomplete     TYPE int1 VALUE 10, " incomplete token
      END OF token_cat .
    CONSTANTS:
      BEGIN OF c_compl_mode,
        "! get code completion suggestions
        completion TYPE i VALUE 0,
        "! get code info
        codeinfo   TYPE i VALUE 1,
        "! get code completion suggestions in restricted ABAP mode
        restricted TYPE i VALUE 2,
      END   OF c_compl_mode .

    CLASS-METHODS class_constructor .
    METHODS constructor .
    CLASS-METHODS new
      RETURNING
        VALUE(ro_) TYPE REF TO zif_llm_00_yaac_ae .
    CLASS-METHODS _debug
      IMPORTING
        !iv_ TYPE sap_bool .
  PROTECTED SECTION.

    CLASS-DATA go_ TYPE REF TO zif_llm_00_yaac_ae .
    CLASS-DATA go_ctx TYPE REF TO zcl_llm_00_yaac_ctx .
    DATA mo_ TYPE REF TO zcl_llm_00_yaac .
  PRIVATE SECTION.

    DATA ms_ctx TYPE ts_ctx .
    DATA ms_ctx_type TYPE ts_ctx_type .
    DATA ms_ec TYPE zcl_llm_00_yaac_ctx=>ts_ec .
    DATA mt_result TYPE string_t .
    " lazy, async llm/ai
    DATA mo_fl TYPE REF TO zif_llm_00_file_list .
*    DATA mo_env_free TYPE REF TO zif_llm_00_file .
*    DATA mo_env_exp  TYPE REF TO zif_llm_00_file .
    DATA mo_llm_comp TYPE REF TO zif_llm_00_llm_lazy .     "for complete
    DATA mo_llm_ac TYPE REF TO zif_llm_00_llm_lazy .       "for active comments
    DATA mo_llm_ut TYPE REF TO zif_llm_00_llm_lazy .       "for unit tests
    DATA mo_llm_aft8k TYPE REF TO zif_llm_00_llm_lazy .
    DATA mo_llm_free TYPE REF TO zif_llm_00_llm_lazy .
    DATA mo_llm_exp TYPE REF TO zif_llm_00_llm_lazy .
    DATA mo_fm_comp TYPE REF TO zif_llm_00_formula .
    DATA mo_fm_test TYPE REF TO zif_llm_00_formula .
    DATA mo_step TYPE REF TO zif_llm_00_step_lazy .
    DATA mo_flow TYPE REF TO zif_llm_00_flow_lazy .
    DATA mo_step_res TYPE REF TO zif_llm_00_step_result .
    DATA mo_fm_ac TYPE REF TO zif_llm_00_formula .
    DATA mo_step_ac_split TYPE REF TO zif_llm_00_step_lazy .
    DATA mo_step_ac TYPE REF TO zif_llm_00_step_lazy .
    DATA mo_flow_ac TYPE REF TO zif_llm_00_flow_lazy .
    DATA mo_step_test TYPE REF TO zif_llm_00_step_lazy .
    DATA mo_flow_test TYPE REF TO zif_llm_00_flow_lazy .
    DATA mo_eac TYPE REF TO zcl_llm_00_eac_json .
    DATA mo_src TYPE REF TO zcl_llm_00_git_source .
    DATA mv_quickinfo TYPE string .
    DATA mv_identifier TYPE scc_identifier .
    DATA mv_abap TYPE string .

*    DATA mt_abap TYPE string_t .
    METHODS find_first_comment_up_from
      IMPORTING
        !iv_       TYPE i
        !it_       TYPE string_t
      RETURNING
        VALUE(rv_) TYPE i .
    METHODS find_first_non_comment_up_from
      IMPORTING
        !iv_       TYPE i
        !it_       TYPE string_t
      RETURNING
        VALUE(rv_) TYPE i .
    METHODS user_prompt_from_above_comment
      IMPORTING
        !it_       TYPE string_t
      RETURNING
        VALUE(rv_) TYPE string .
    METHODS res_to_src
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(rt_) TYPE string_t .
    METHODS src_to_str
      IMPORTING
        !it_       TYPE string_t
      RETURNING
        VALUE(rv_) TYPE string .
    METHODS inject_line
      IMPORTING
        !iv_     TYPE string
        !iv_ypos TYPE i
      CHANGING
        !ct_     TYPE string_t .
    METHODS completion_auto
      IMPORTING
        !is_          TYPE ts_ctx
      CHANGING
        !incl_source  TYPE sourcetable
        !compl_result TYPE completion_results
        !compl_values TYPE tt_completion_value .
    METHODS completion_active_comments
      IMPORTING
        !is_          TYPE ts_ctx
      CHANGING
        !incl_source  TYPE sourcetable
        !compl_result TYPE completion_results
        !compl_values TYPE tt_completion_value .
    METHODS completion_get_tech_context
      IMPORTING
        !is_          TYPE ts_ctx
      CHANGING
        !incl_source  TYPE sourcetable
        !compl_result TYPE completion_results
        !compl_values TYPE tt_completion_value .
    METHODS completion_gen_unit_tests
      IMPORTING
        !is_          TYPE ts_ctx
      CHANGING
        !incl_source  TYPE sourcetable
        !compl_result TYPE completion_results
        !compl_values TYPE tt_completion_value .
    METHODS completion_auto_comments_clean
      IMPORTING
        !is_          TYPE ts_ctx
      CHANGING
        !incl_source  TYPE sourcetable
        !compl_result TYPE completion_results
        !compl_values TYPE tt_completion_value .

    CLASS-DATA: gv_debug TYPE sap_bool.
ENDCLASS.



CLASS ZCL_LLM_00_YAAC IMPLEMENTATION.


  METHOD class_constructor.
    IF go_ IS NOT BOUND.
      go_ = zcl_llm_00_yaac=>new( ).
    ENDIF.
    IF go_ctx IS NOT BOUND.
      go_ctx = zcl_llm_00_yaac_ctx=>new( ).
    ENDIF.

  ENDMETHOD.


  METHOD completion_active_comments.

    INSERT VALUE #( kind = 6
                    identifier = mv_identifier
                    role = '140'
                    icon = '9'
                    insert_event = '1'
*                   prop1 = '1'
                    quickinfo_event = '1'
                    syntcntxt = '25'
                    color = '1'
                    )
           INTO compl_result INDEX 1.

    DATA(lv_lines) = lines( incl_source ).
    IF is_-ypos > lv_lines.
      DATA(lv_line) = ``.
    ELSE.
      lv_line = VALUE #( incl_source[ is_-ypos ] OPTIONAL ).
      DATA(lv_line_condensed) = condense( VALUE #( incl_source[ is_-ypos ] OPTIONAL ) ).
    ENDIF.

    DATA(lt_abap) = zcl_llm_00_src=>inject( incl_source ).
    mv_abap = zcl_llm=>tab_to_string( lt_abap ).
    mo_step_res = mo_flow_ac->to_step( )->start( ir_ = REF #( mv_abap ) ).

  ENDMETHOD.


  METHOD completion_auto.
    INSERT VALUE #( kind = 6
                    identifier = mv_identifier
                    role = '140'
                    icon = '9'
                    insert_event = '1'
*                   prop1 = '1'
                    quickinfo_event = '1'
                    syntcntxt = '25'
                    color = '2'
                    )
           INTO compl_result INDEX 1.

    DATA(lv_lines) = lines( incl_source ).
    IF is_-ypos > lv_lines.
      DATA(lv_line) = ``.
    ELSE.
      lv_line = VALUE #( incl_source[ is_-ypos ] OPTIONAL ).
      DATA(lv_line_condensed) = condense( VALUE #( incl_source[ is_-ypos ] OPTIONAL ) ).
    ENDIF.

    IF lv_line_condensed IS INITIAL.
      lv_line = ` <complete/> `.
    ELSE.
      RETURN." lv_line = me->inject_tag( iv_ = lv_line iv_tag  = ` <complete/> ` iv_xpos = xpos ).
    ENDIF.

    me->inject_line(
      EXPORTING
        iv_     = lv_line
        iv_ypos = is_-ypos
      CHANGING
        ct_ = incl_source
    ).
*--------------------------------------------------------------------*
    DATA(lo_src_clas) = zcl_llm_00_yaac_ctx_clas=>new(
       is_     = ms_ctx_type
       iv_main = ms_ctx-mainprogname
       iv_incl = ms_ctx-includename
     ).
    DATA(lt_dep) = lo_src_clas->scan_for_ext_src_deps( ).

    DATA(ls_src_and_dep) = VALUE ts_src_and_dep(
      src = zcl_llm=>tab_to_string( incl_source )
    ).

    DATA:lt_dep_src TYPE string_t.
    LOOP AT lt_dep REFERENCE INTO DATA(lr_dep).
      APPEND LINES OF lo_src_clas->get_src_deep( lr_dep->name ) TO lt_dep_src.
    ENDLOOP.
    ls_src_and_dep-dep = zcl_llm=>tab_to_string( lt_dep_src ).

    mo_step_res = mo_flow->to_step( )->start( REF #( ls_src_and_dep ) ).

  ENDMETHOD.


  METHOD completion_auto_comments_clean.

    INSERT VALUE #( kind = 6
                    identifier = mv_identifier
                    role = '140'
                    icon = '9'
                    insert_event = '1'
*                   prop1 = '1'
                    quickinfo_event = '1'
                    syntcntxt = '25'
                    color = '1'
                    )
           INTO compl_result INDEX 1.

    DATA(lt_) = incl_source.
    LOOP AT lt_ REFERENCE INTO DATA(lr_).
      IF lr_->* NS `"~ `.
        CONTINUE.
      ENDIF.
      SPLIT lr_->* AT `"~ ` INTO DATA(lv_head) DATA(lv_tail).
      IF lv_tail IS INITIAL.
        CONTINUE.
      ENDIF.
      lr_->* = lv_head.
    ENDLOOP.

    LOOP AT lt_ REFERENCE INTO lr_.
      IF lr_->* NS `*~ `.
        CONTINUE.
      ENDIF.
      SPLIT lr_->* AT `*~ ` INTO lv_head lv_tail.
      IF lv_tail IS INITIAL.
        CONTINUE.
      ENDIF.
      lr_->* = lv_head.
    ENDLOOP.
    LOOP AT lt_ REFERENCE INTO lr_..
      IF condense( lr_->* ) = '' .
        CLEAR lr_->*.
      ENDIF.
    ENDLOOP.
    DATA(lv_) = zcl_llm=>tab_to_string( lt_ ).
    REPLACE ALL OCCURRENCES OF zif_llm=>n && zif_llm=>n && zif_llm=>n IN lv_ WITH zif_llm=>n && zif_llm=>n .
    REPLACE ALL OCCURRENCES OF zif_llm=>n && zif_llm=>n && zif_llm=>n IN lv_ WITH zif_llm=>n && zif_llm=>n .
    REPLACE ALL OCCURRENCES OF zif_llm=>n && zif_llm=>n && zif_llm=>n IN lv_ WITH zif_llm=>n && zif_llm=>n .
    REPLACE ALL OCCURRENCES OF zif_llm=>n && zif_llm=>n && zif_llm=>n IN lv_ WITH zif_llm=>n && zif_llm=>n .

    mo_step_res = zcl_llm_00_step_result=>new_from_string( lv_ ).
  ENDMETHOD.


  METHOD completion_gen_unit_tests.

    INSERT VALUE #( kind = 6
                    identifier = mv_identifier
                    role = '140'
                    icon = '9'
                    insert_event = '1'
*                   prop1 = '1'
                    quickinfo_event = '1'
                    syntcntxt = '25'
                    color = '3'
                    )
           INTO compl_result INDEX 1.

    DATA(lo_src_clas) = zcl_llm_00_yaac_ctx_clas=>new(
      is_ = ms_ctx_type
      iv_main = ms_ctx-mainprogname
      iv_incl = ms_ctx-includename
    ).
    DATA lt_test TYPE string_t.
    DATA lv_desc TYPE string.
    DATA ls_ TYPE ts_clas_desc.
    ls_-src = lo_src_clas->get_src(
      EXPORTING iv_ = CONV #( ms_ctx_type-i-enclosing_obj_name )
      IMPORTING et_test = ls_-test
                ev_desc = ls_-desc
    ).

    IF ls_-src IS INITIAL.
*     sy-subrc = 4.
      ls_-src = incl_source.
    ENDIF.

*    DATA(lv_lines) = lines( incl_source ).
*    IF ypos > lv_lines.
*      DATA(lv_line) = ``.
*    ELSE.
*      lv_line = VALUE #( incl_source[ ypos ] OPTIONAL ).
*      DATA(lv_line_condensed) = condense( VALUE #( incl_source[ ypos ] OPTIONAL ) ).
*    ENDIF.
*
*    DATA(lo_src) = zcl_col_000_git_source=>new_from_tab_and_aqo( incl_source ).
*    mt_abap = lo_src->pps( )->get_( ).
*    mv_abap = me->src_to_str( mt_abap ).
    mo_step_res = mo_flow_test->to_step( )->start( ir_ = REF #( ls_ ) ).

  ENDMETHOD.


  METHOD completion_get_tech_context.

    INSERT VALUE #( kind = 6
                    identifier = mv_identifier
                    role = '140'
                    icon = '9'
                    insert_event = '1'
*                   prop1 = '1'
                    quickinfo_event = '1'
                    syntcntxt = '25'
                    color = '1'
                    )
           INTO compl_result INDEX 1.

*    DATA(lv_lines) = lines( incl_source ).
*    IF ypos > lv_lines.
*      DATA(lv_line) = ``.
*    ELSE.
*      lv_line = VALUE #( incl_source[ ypos ] OPTIONAL ).
*      DATA(lv_line_condensed) = condense( VALUE #( incl_source[ ypos ] OPTIONAL ) ).
*    ENDIF.
*
*    DATA(lo_src) = zcl_col_000_git_source=>new_from_tab_and_aqo( incl_source ).
*    mt_abap = lo_src->pps( '{comment-placeholder}' )->get_( ).
*    mv_abap = me->src_to_str( mt_abap ).
*    mo_step_res = mo_flow_ac->to_step( )->start( ir_ = REF #( mv_abap ) ).
    DATA(ls_) = zcl_llm_00_yaac_ctx=>get_context_type(
       iv_main = is_-mainprogname
       iv_incl = is_-includename
     ).

    DATA(lo_) = zcl_llm_00_yaac_ctx_clas=>new(
      is_     = ls_
       iv_main = is_-mainprogname
       iv_incl = is_-includename
    ).

    mo_step_res = zcl_llm_00_step_result=>new_from_string(
      iv_ = |" Incl Obj:     { ls_-i-object } / { ls_-i-obj_name } | && zif_llm=>n &&
            |" Incl Enc Obj: { ls_-i-enclosing_object } / { ls_-i-enclosing_obj_name } | && zif_llm=>n &&
            |" Main Obj:     { ls_-m-object } / { ls_-m-obj_name } | && zif_llm=>n &&
            |" Main Enc Obj: { ls_-m-enclosing_object } / { ls_-m-enclosing_obj_name } | && zif_llm=>n &&
            |" Include:             { is_-includename  } | && zif_llm=>n &&
            |" Main:                { is_-mainprogname } |
    " Main:                ZCL_LLM_00_YAAC_CTX_CLAS======CP
    " Include:             ZCL_LLM_00_YAAC_CTX_CLAS======CCAU
    " Inck Obj:     CINC / AU
    " Inck Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Include:                        ZCL_LLM_00_YAAC_CTX_CLAS======CCAU
    " Main:                           ZCL_LLM_00_YAAC_CTX_CLAS======CP
    ).
  ENDMETHOD.


  METHOD constructor.
*    mo_fl = zcl_llm_00_file_list_local=>new_from_folder(
*      iv_     = 'C:\TEMP\@ABAP\'
*      iv_mask = '*.env;*.md'
*     ).
    DATA(lv_bin) = `$ZRAY_` && sy-uname.

    SELECT SINGLE *
      FROM zllm_00_bin
      WHERE bin = @lv_bin
      INTO @DATA(ls_bin).
    IF sy-subrc NE 0.
      lv_bin = `$ZRAY`.
    ENDIF.

    mo_fl = zcl_llm_00_file_list_bin=>new_from_bin(
      iv_bin   = lv_bin
      iv_mask = '*.env;*.md'
    ).

    DATA(lo_never_cache) = zcl_llm_00_cache_never=>new( ).

*    DATA(lo_llm_mistral) = zcl_llm_00_llm_lazy=>new_from_file( mo_fl->get_by_name( 'local_mistral.env' ) ).
*    mo_llm_aft8k         = zcl_llm_00_llm_lazy=>new_from_file( mo_fl->get_by_name( 'aft8k.env' ) ).
*    mo_llm_free          = zcl_llm_00_llm_lazy=>new_from_file( mo_fl->get_by_name( 'local_free.env' ) ).
*    mo_llm_exp           = zcl_llm_00_llm_lazy=>new_from_file( mo_fl->get_by_name( 'local_exp.env' ) ).
    mo_llm_comp          = zcl_llm_00_llm_lazy=>new_from_file(
     io_      = mo_fl->get_by_name( 'DEFAULT-MAX.ENV'     )
     io_cache = lo_never_cache
    ). "smart = gpt-4o

*    mo_llm_ut          = zcl_llm_00_llm_lazy=>new_from_file(
*     io_      = mo_fl->get_by_name( 'AZURE-O4-MINI.ENV'     )
*     io_cache = lo_never_cache
*    ). "smart = gpt-4o

    mo_llm_ut = mo_llm_comp.

*    mo_llm = zcl_llm_00_llm_lazy_composite=>new(
*      io_llm       = mo_llm_free
*      io_llm_exp   = mo_llm_exp
*      iv_threshold = 20000
*    ).

*    mo_llm_comp = zcl_llm_00_llm_lazy_balancer=>new(
*      VALUE #(
**       ( mo_llm_aft8k )
*        ( mo_llm_free  )
*        ( mo_llm_exp   )
*      )
*    ).

    mo_fm_comp  = zcl_llm_00_formula=>new_from_name(
      io_fl     = mo_fl
      iv_name   = 'completion_and_dep'
    ).

    mo_step = zcl_llm_00_step_lazy=>new_from_formula(
      io_      = mo_fm_comp
      io_llm   = mo_llm_comp
    ).

    mo_flow = zcl_llm_00_flow_lazy=>new( VALUE #(
      ( mo_step )
    ) ).
*--------------------------------------------------------------------*
*    DATA mo_fm_ac         TYPE REF TO zif_llm_00_formula .
*    DATA mo_step_ac_split TYPE REF TO zif_llm_00_step_lazy .
*    DATA mo_step_ac       TYPE REF TO zif_llm_00_step_lazy .
*    DATA mo_flow_ac       TYPE REF TO zif_llm_00_flow_lazy .
*    mo_llm_ac = zcl_llm_00_llm_lazy_balancer=>new(
*      VALUE #(
**       ( mo_llm_free )
*        ( mo_llm_comp )
*      )
*    ).

    mo_fm_ac = zcl_llm_00_formula=>new_from_name(
                       io_fl      = mo_fl
                       iv_name    = 'annotate'
     ).
    mo_step_ac_split = zcl_llm_00_step_lp_split=>new( mo_llm_comp ).
    mo_step_ac = zcl_llm_00_step_lazy_parallel=>new_from_formula(
                      io_           = mo_fm_ac
                      io_llm        = mo_llm_comp
                      iv_force_json = 'X'
    ).
*    mo_step_ac = zcl_llm_00_step_lazy=>new_from_formula(
*                      io_           = mo_fm_ac
*                      io_llm        = mo_llm_comp
*                      iv_force_json = 'X'
*    ).
    mo_flow_ac = zcl_llm_00_flow_lazy=>new( VALUE #(
      ( mo_step_ac_split )
      ( mo_step_ac )
    ) ).

    "   mo_eac = zcl_col_000_extract_ac_json=>new( ).
    mo_eac = zcl_llm_00_eac_json=>new(
*               iv_id               = `id="(\d+)"`
*               iv_tag_open         = '<co[^>]*>'
*               iv_tag_close        = '</co>'
*               iv_co_prefix        = ` "~ `
*               iv_co_inline        = ` "~ `
*               iv_co_prefix_search = `"~ `
             ).
*--------------------------------------------------------------------*
*    mo_llm_ut = zcl_llm_00_llm_lazy_balancer=>new(
*      VALUE #(
**       ( mo_llm_free )
*        ( mo_llm_comp )
*      )
*    ).
    mo_fm_test = zcl_llm_00_formula=>new_from_name(
      io_fl    = mo_fl
      iv_name  = 'class_to_test'
    ).

    mo_step_test = zcl_llm_00_step_lazy=>new_from_formula(
      io_      = mo_fm_test
      io_llm   = mo_llm_ut "mo_llm_comp
    ).

    mo_flow_test = zcl_llm_00_flow_lazy=>new( VALUE #(
      ( mo_step_test )
    ) ).
  ENDMETHOD.


  METHOD find_first_comment_up_from.

    DATA(lv_index) = iv_.
    DO iv_ TIMES.
      ADD -1 TO lv_index.
      IF lv_index <= 0.
        RETURN.
      ENDIF.
      DATA(lv_line) = VALUE #( it_[ lv_index ] OPTIONAL ).

      IF lv_line IS INITIAL.
        CONTINUE.
      ENDIF.

      DATA(lv_line_condensed) = condense( lv_line ).

      IF lv_line_condensed IS NOT INITIAL AND
         ( ( lv_line_condensed+0(1) = '*' OR
             lv_line_condensed+0(1) = '"' ) AND strlen( lv_line_condensed ) NE 1 ).
        rv_ = lv_index.
        RETURN.
      ENDIF.
    ENDDO.

  ENDMETHOD.


  METHOD find_first_non_comment_up_from.

    DATA(lv_index) = iv_.

    DO iv_ TIMES.
      ADD -1 TO lv_index.
      IF lv_index <= 0.
        RETURN.
      ENDIF.
      DATA(lv_line) = condense( VALUE #( it_[ lv_index ] OPTIONAL ) ).

      IF lv_line IS INITIAL.
        rv_ = lv_index.
        RETURN.
      ENDIF.

      IF ( lv_line+0(1) NE '*'
        OR lv_line+0(1) NE '"' ).
        rv_ = lv_index.
        RETURN.
      ENDIF.
    ENDDO.

  ENDMETHOD.


  METHOD inject_line.
    IF iv_ypos > lines( ct_ ).
      APPEND iv_ TO ct_.
      RETURN.
    ENDIF.
    INSERT iv_ INTO ct_ INDEX iv_ypos.
  ENDMETHOD.


  METHOD new.
    " useful when developing, to renew the version.
    IF go_ IS BOUND.
      ro_ = go_.
      RETURN.
    ENDIF.
    ro_ ?= NEW zcl_llm_00_yaac( ).

  ENDMETHOD.


  METHOD res_to_src.

    DATA(lv_) = iv_.
    REPLACE ALL OCCURRENCES OF zif_llm=>cr_lf IN lv_ WITH zif_llm=>n.
    SPLIT lv_ AT zif_llm=>n INTO TABLE DATA(lt_).

    LOOP AT lt_ REFERENCE INTO DATA(lr_)." WHERE table_line NP '_```*'.
      DATA(lv_skip) = condense( lr_->* ).
      DATA(lv_skip_len) = strlen( lv_skip ).
      IF lv_skip_len >= 3 AND lv_skip+0(3) =  '```'.
        CONTINUE.
      ENDIF.
      APPEND lr_->* TO rt_.
    ENDLOOP.

    IF lines( rt_ ) >= 15.
      INSERT `"$. region    {` INTO rt_ INDEX 1.
      APPEND `"$. endregion }` TO rt_.
    ENDIF.

  ENDMETHOD.


  METHOD src_to_str.

    LOOP AT it_ REFERENCE INTO DATA(lr_).
      IF sy-tabix = 1.
        rv_ = lr_->*.
      ELSE.
        rv_ = rv_ && zif_llm=>n && lr_->*.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD user_prompt_from_above_comment.

    DATA(lv_end_line)   = me->find_first_comment_up_from(
      iv_ = ms_ctx-ypos
      it_ = it_
    ).
    DATA(lv_start_line) = me->find_first_non_comment_up_from(
      iv_ = lv_end_line
      it_ = it_
    ).

    IF lv_end_line = 0.
      RETURN.
    ENDIF.
    IF lv_start_line = 0.
      lv_start_line = 1.
    ENDIF.

    LOOP AT it_ FROM lv_start_line TO lv_end_line REFERENCE INTO DATA(lr_).
      DATA(lv_line_condensed) = condense( lr_->* ).
      IF lv_line_condensed IS INITIAL.
        CONTINUE.
      ENDIF.
      IF lv_line_condensed+0(1) = '*' OR
        lv_line_condensed+0(1)  = '"'.
        DATA(lv_len) = strlen( lv_line_condensed ) - 1.
        rv_ = rv_ && condense( lv_line_condensed+1(lv_len) ) && cl_abap_char_utilities=>newline.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD zif_llm_00_yaac_ae~completion.
    TRY.
        ms_ctx = VALUE #(
              ypos           = ypos
              xpos           = xpos
              beg_ypos       = beg_ypos
              beg_xpos       = beg_xpos
              sourceline     = sourceline
              includename    = includename
              mainprogname   = mainprogname
              real_ypos      = real_ypos
              real_xpos      = real_xpos
              real_beg_xpos  = real_beg_xpos
              dialog_allowed = dialog_allowed
              incl_source    = incl_source
              compl_result   = compl_result
              compl_values   = compl_values
     ).

        IF sourceline IS NOT INITIAL AND sourceline NP '*__*'.
          RAISE skip.
          RETURN.
        ENDIF.
        DATA(lv_command) = condense( sourceline ).
*--------------------------------------------------------------------*
        ms_ctx_type = go_ctx->get_context_type(
          iv_main = ms_ctx-mainprogname
          iv_incl = ms_ctx-includename
          ).
        DATA(lv_prompt) = me->user_prompt_from_above_comment( incl_source ).
        IF lv_prompt IS INITIAL.
          mv_quickinfo  = |__{ ms_ctx_type-i-object }-{ ms_ctx_type-i-obj_name }:{ ms_ctx_type-i-enclosing_object }-{ ms_ctx_type-i-enclosing_obj_name } |.
          mv_identifier = mv_quickinfo.
        ELSE.
          mv_quickinfo  = |__{ ms_ctx_type-i-object }-{ ms_ctx_type-i-obj_name }:{ ms_ctx_type-i-enclosing_object }-{ ms_ctx_type-i-enclosing_obj_name }  | &&
                          zif_llm=>n && lv_prompt.
          mv_identifier = |__{ ms_ctx_type-i-object }-{ ms_ctx_type-i-obj_name }: { lv_prompt }|.
        ENDIF.

*        IF ms_ctx_type-i-object   = 'CINC' AND
*           ms_ctx_type-i-obj_name = 'AU'   AND
*          .
**          lv_command = '__='.
*          INSERT VALUE #( kind = 6
*                          identifier = '__='
*                          role = '140'
*                          icon = '9'
*                          insert_event = '1'
**                   prop1 = '1'
*                          quickinfo_event = '1'
*                          syntcntxt = '25'
*                          color = '3'
*                          )
*                 INTO compl_result INDEX 1.
*        ENDIF.

*       CASE ms_ctx_type-i-object.
*         WHEN 'CINC'.
*         WHEN OTHERS.
*       ENDCASE.

        CASE lv_command.
          WHEN '__t'. "technical context
            mv_identifier = lv_command.
            "gen_unit_tests
            me->completion_get_tech_context(
              EXPORTING
                is_ = ms_ctx
              CHANGING
                compl_result        = compl_result
                compl_values        = compl_values
                incl_source         = incl_source
            ).
            IF sy-subrc <> 0.
              RAISE skip.
              RETURN.
            ENDIF.

          WHEN '__-'. "cleanup auto comments
            mv_identifier = lv_command.
            "gen_unit_tests
            me->completion_auto_comments_clean(
              EXPORTING
                is_ = ms_ctx
              CHANGING
                compl_result        = compl_result
                compl_values        = compl_values
                incl_source         = incl_source
            ).
            IF sy-subrc <> 0.
              RAISE skip.
              RETURN.
            ENDIF.


          WHEN '__='.
            mv_identifier = lv_command.
            "gen_unit_tests
            me->completion_gen_unit_tests(
              EXPORTING
                is_ = ms_ctx
              CHANGING
                compl_result        = compl_result
                compl_values        = compl_values
                incl_source         = incl_source
            ).
            IF sy-subrc <> 0.
              RAISE skip.
              RETURN.
            ENDIF.
          WHEN '__d'.
            me->_debug( xsdbool( gv_debug = abap_false ) ).
          WHEN '__+'.
            mv_identifier = lv_command.
            me->completion_active_comments(
              EXPORTING
                is_ = ms_ctx
              CHANGING
                compl_result        = compl_result
                compl_values        = compl_values
                incl_source         = incl_source
            ).
            IF sy-subrc <> 0.
              RAISE skip.
              RETURN.
            ENDIF.
          WHEN OTHERS.
            me->completion_auto(
              EXPORTING
                is_ = ms_ctx
              CHANGING
                compl_result        = compl_result
                compl_values        = compl_values
                incl_source         = incl_source
            ).
            IF sy-subrc <> 0.
              RAISE skip.
              RETURN.
            ENDIF.
        ENDCASE.
*--------------------------------------------------------------------*
      CATCH zcx_s INTO DATA(lx_s).
        DATA(lv_msg) = lx_s->get_text( ).
        INSERT VALUE #( kind = 6
                        identifier = |__Error: { lv_msg }|
                        role = '140'
                        icon = '9'
                        insert_event = '1'
*                   prop1 = '1'
                        quickinfo_event = '1'
                        syntcntxt = '25'
                        )
               INTO compl_result INDEX 1.
        RAISE skip.
    ENDTRY.
    RAISE skip.
  ENDMETHOD.


  METHOD zif_llm_00_yaac_ae~insertion.
    IF identifier NE mv_identifier.
      RETURN.
    ENDIF.
*    IF mt_result is NOT INITIAL.
*
*    ENDIF.
    IF mo_step_res IS NOT BOUND.
      RETURN.
    ENDIF.
    IF mv_abap IS NOT INITIAL.
      IF gv_debug = abap_true.
        cl_demo_output=>display_text( mv_abap ).
      ENDIF.
    ENDIF.
    DATA(lv_res) = mo_step_res->to_string( ).

    CASE identifier.
      WHEN '__+'. "active comments
        IF gv_debug = abap_true.
          BREAK-POINT.
        ENDIF.
        DATA(lt_ac) = mo_eac->extract( lv_res ).
        lv_res = mo_eac->merge(
          iv_src                    = mv_abap
          it_ac                     = lt_ac
          iv_append_zero_id_comment = 'X'
        ).
        IF gv_debug = abap_true.
          cl_demo_output=>display_text( lv_res ).
        ENDIF.
      WHEN '__='. "gen unit tests

      WHEN OTHERS.

    ENDCASE.

    mt_result = me->res_to_src( lv_res ).

    IF mt_result IS INITIAL.
      RETURN.
    ENDIF.
    compl_text = CORRESPONDING #( mt_result ).
    success = abap_true.

    CLEAR: mv_quickinfo, mv_identifier, mt_result, mv_abap, mo_step_res.
    FREE: mo_step_res.
  ENDMETHOD.


  METHOD zif_llm_00_yaac_ae~quickinfo.
    IF identifier NE mv_identifier.
      RETURN.
    ENDIF.
    IF mv_quickinfo IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    help_text = mv_quickinfo.
    success = abap_true.
  ENDMETHOD.


  METHOD _debug.
    gv_debug = iv_.
    zcl_llm_00_step_result=>_debug( gv_debug ).
    zcl_llm_00_llm_lazy=>_debug( gv_debug ).
    zcl_llm_00_llm_response=>_debug( gv_debug ).
*    zcl_llm_00_step_lazy=>_debug( gv_debug ).
*    zcl_llm_00_step_lazy_parallel=>_debug( gv_debug ).

    IF gv_debug = abap_true.
      MESSAGE 'YAAC Debug Activated' TYPE 'S' DISPLAY LIKE 'W'.
    ELSE.
      MESSAGE 'YAAC Debug Deactivated' TYPE 'S' DISPLAY LIKE 'S'.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
