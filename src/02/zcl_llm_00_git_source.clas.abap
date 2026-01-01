CLASS zcl_llm_00_git_source DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    types: string_t type Zif_LLM_00_types=>string_t.
    TYPES:
      ttr_string TYPE RANGE OF string .
    TYPES:
      ttr_token TYPE RANGE OF text50 .
    TYPES:
      ttr_name TYPE RANGE OF string .
    TYPES:
      ttr_index TYPE RANGE OF i .
    TYPES:
      BEGIN OF ts_aqo,
        token_all    TYPE ttr_token, "
        token_post   TYPE ttr_token, "post-commented tokens (nodes)
        token_inline TYPE ttr_token, "inline commented tokens
        no_grouping  TYPE ttr_token, "no grouping for these nodes
      END OF ts_aqo .
    TYPES:
      BEGIN OF ts_active_comment,
        row             TYPE i,
        col             TYPE i,
        node_name       TYPE string,
        node_name_diff  TYPE string, "differentiator for adj. dups.
        node_name_index TYPE i,
        comment         TYPE string,
        token_head      TYPE stokesx,
        token_tail      TYPE stokesx,
        comment_kind    TYPE string, "pre, post, inline
      END OF ts_active_comment .
    TYPES:
      tt_active_comment TYPE STANDARD TABLE OF ts_active_comment WITH KEY row .
    TYPES:
      BEGIN OF ts_token_pair,
        head     TYPE stokesx,
        head_idx TYPE i,
        tail     TYPE stokesx,
        tail_idx TYPE i,
      END OF ts_token_pair .

    METHODS get_
      RETURNING
        VALUE(rt_) TYPE string_t .
    METHODS filter
      IMPORTING
        !iv_       TYPE string OPTIONAL
        !itr_      TYPE ttr_string OPTIONAL
          PREFERRED PARAMETER iv_
      RETURNING
        VALUE(rt_) TYPE string_t .
    METHODS pps
      IMPORTING
        !iv_       TYPE string DEFAULT '{cp}'
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_git_source .
    CLASS-METHODS new
      IMPORTING
        !it_              TYPE STANDARD TABLE
        !itr_token_all    TYPE ttr_token
        !itr_token_post   TYPE ttr_token OPTIONAL
        !itr_token_inline TYPE ttr_token OPTIONAL
        !itr_no_grouping  TYPE ttr_token OPTIONAL
      RETURNING
        VALUE(ro_)        TYPE REF TO zcl_llm_00_git_source .
    CLASS-METHODS new_by_aqo
      IMPORTING
        !it_            TYPE STANDARD TABLE
        !iv_aqo_package TYPE string DEFAULT '$LOCAL_GIT'
        !iv_aqo_option  TYPE string DEFAULT 'ACTIVE_COMMENTS'
      RETURNING
        VALUE(ro_)      TYPE REF TO zcl_llm_00_git_source .
    CLASS-METHODS new_from_string_and_aqo
      IMPORTING
        !iv_            TYPE string
        !iv_aqo_package TYPE string DEFAULT '$LOCAL_GIT'
        !iv_aqo_option  TYPE string DEFAULT 'ACTIVE_COMMENTS'
      RETURNING
        VALUE(ro_)      TYPE REF TO zcl_llm_00_git_source .
    CLASS-METHODS new_from_tab_and_aqo
      IMPORTING
        !it_            TYPE string_t
        !iv_aqo_package TYPE string DEFAULT '$LOCAL_GIT'
        !iv_aqo_option  TYPE string DEFAULT 'ACTIVE_COMMENTS'
      RETURNING
        VALUE(ro_)      TYPE REF TO zcl_llm_00_git_source .
  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA mt_ TYPE string_t .
    DATA mt_post TYPE string_t .
    DATA mt_ac TYPE tt_active_comment .
    "DATA ms_aqo TYPE ts_aqo .
    DATA mo_tree TYPE REF TO cl_abap_syntax_tree .
    DATA mt_level TYPE slevel_tab .
    DATA mt_statement TYPE sstmnt_tab .
    DATA mt_token TYPE stokesx_tab .
    DATA mt_node TYPE cl_abap_syntax_tree=>t_nodeinfotab .
    DATA mt_node_rev TYPE cl_abap_syntax_tree=>t_nodeinfotab .
    DATA mv_node_lines TYPE i .
    DATA mtr_name TYPE ttr_name .
    DATA mtr_name_post TYPE ttr_name .
    DATA mtr_name_inline TYPE ttr_name .
    DATA mtr_no_grouping TYPE ttr_name .
    DATA mtr_index TYPE ttr_index .
    DATA mtr_index_post TYPE ttr_index .

    METHODS constructor
      IMPORTING
        !it_              TYPE STANDARD TABLE
        !itr_token_all    TYPE ttr_token
        !itr_token_post   TYPE ttr_token
        !itr_token_inline TYPE ttr_token
        !itr_no_grouping  TYPE ttr_token .
    METHODS get_current_token_pair
      IMPORTING
        !iv_       TYPE i
      RETURNING
        VALUE(rs_) TYPE ts_token_pair .
    METHODS get_current_statement
      IMPORTING
        !iv_       TYPE i
      RETURNING
        VALUE(rs_) TYPE sstmnt .
    METHODS statement_to_string
      IMPORTING
        !is_       TYPE sstmnt
      RETURNING
        VALUE(rv_) TYPE string .
ENDCLASS.



CLASS zcl_llm_00_git_source IMPLEMENTATION.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Instance Private Method zcl_llm_00_git_source->CONSTRUCTOR
* +-------------------------------------------------------------------------------------------------+
* | [--->] IT_                            TYPE        STANDARD TABLE
* | [--->] ITR_TOKEN_ALL                  TYPE        TTR_TOKEN
* | [--->] ITR_TOKEN_POST                 TYPE        TTR_TOKEN
* | [--->] ITR_TOKEN_INLINE               TYPE        TTR_TOKEN
* | [--->] ITR_NO_GROUPING                TYPE        TTR_TOKEN
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD constructor.
    mt_ = it_.

    SCAN ABAP-SOURCE mt_
     PRESERVING IDENTIFIER ESCAPING LEVELS INTO mt_level
     STATEMENTS INTO mt_statement
     TOKENS INTO mt_token WITH ANALYSIS.

    mo_tree = cl_abap_syntax_tree=>create(
         stmnts = mt_statement
         tokens = mt_token
    ).
    mt_node = mo_tree->get_nodes( ).
    mv_node_lines = lines( mt_node ).

    mt_node_rev = mt_node.
    SORT mt_node_rev BY index DESCENDING.

    mtr_name        = CORRESPONDING ttr_name( itr_token_all ).
    mtr_name_post   = CORRESPONDING ttr_name( itr_token_post ).
    mtr_name_inline = CORRESPONDING ttr_name( itr_token_inline ).
    mtr_no_grouping = CORRESPONDING ttr_name( itr_no_grouping ).

    DATA(lt_filter)      = mo_tree->get_name_filter( name_range  = mtr_name ).
    DATA(lt_filter_post) = mo_tree->get_name_filter( name_range  = mtr_name_post ).

    mtr_index = VALUE ttr_index( FOR ls_filter IN lt_filter
      ( sign = 'I'
        option = COND #( WHEN ls_filter-lo = ls_filter-hi THEN 'EQ'
                         ELSE 'BT' )
        low = ls_filter-lo high = ls_filter-hi )
    ).
    mtr_index_post = VALUE ttr_index( FOR ls_filter IN lt_filter_post
      ( sign = 'I'
        option = COND #( WHEN ls_filter-lo = ls_filter-hi THEN 'EQ'
                         ELSE 'BT' )
        low = ls_filter-lo high = ls_filter-hi )
    ).

  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Instance Public Method zcl_llm_00_git_source->FILTER
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_                            TYPE        STRING(optional)
* | [--->] ITR_                           TYPE        TTR_STRING(optional)
* | [<-()] RT_                            TYPE        STRING_T
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD filter.
    IF itr_ IS SUPPLIED AND itr_ IS NOT INITIAL.
      DATA(ltr_) = itr_.
    ELSE.
      ltr_ = VALUE #(
        ( sign = 'I' option = 'EQ' low = iv_ )
      ).
    ENDIF.

    LOOP AT mt_node REFERENCE INTO DATA(lr_node) WHERE name_index IN mtr_index.
      DATA(lv_node_name) = cl_abap_syntax_tree=>g_astnames[ lr_node->name_index ]-name.
      DATA(lv_tabix) = sy-tabix.
      DATA(ls_token) = me->get_current_token_pair( lv_tabix ).
      DATA(ls_statement) = me->get_current_statement( ls_token-head_idx ).
      IF ls_token-tail-str IN ltr_.
        APPEND statement_to_string( ls_statement ) TO rt_.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Instance Public Method zcl_llm_00_git_source->GET_
* +-------------------------------------------------------------------------------------------------+
* | [<-()] RT_                            TYPE        STRING_T
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD get_.
    rt_ = mt_post.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Instance Private Method zcl_llm_00_git_source->GET_CURRENT_STATEMENT
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_                            TYPE        I
* | [<-()] RS_                            TYPE        SSTMNT
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD get_current_statement.

    LOOP AT mt_statement INTO rs_ WHERE from <= iv_ AND to >= iv_.
      EXIT.
    ENDLOOP.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Instance Private Method zcl_llm_00_git_source->GET_CURRENT_TOKEN_PAIR
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_                            TYPE        I
* | [<-()] RS_                            TYPE        TS_TOKEN_PAIR
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD get_current_token_pair.
*    DATA(lv_rev) = mv_node_lines - iv_ + 1.
*    LOOP AT mt_node_rev FROM lv_rev TO mv_node_lines REFERENCE INTO DATA(lr_node).
*      IF lr_node->token_index = 0.
*        CONTINUE.
*      ENDIF.
*      rs_-head = VALUE #( mt_token[ lr_node->token_index ] OPTIONAL ).
*      rs_-head_idx = lr_node->token_index.
*      EXIT. "exit loop
*    ENDLOOP.

    LOOP AT mt_node FROM iv_ TO mv_node_lines REFERENCE INTO DATA(lr_node).
      IF rs_-head IS INITIAL.
        rs_-head = VALUE #( mt_token[ lr_node->token_index ] OPTIONAL ).
        rs_-head_idx = lr_node->token_index.
      ENDIF.
      IF lr_node->token_index = 0.
        CONTINUE.
      ENDIF.
      rs_-tail = VALUE #( mt_token[ lr_node->token_index ] OPTIONAL ).
      rs_-tail_idx = lr_node->token_index.
      RETURN.
    ENDLOOP.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Public Method zcl_llm_00_git_source=>NEW
* +-------------------------------------------------------------------------------------------------+
* | [--->] IT_                            TYPE        STANDARD TABLE
* | [--->] ITR_TOKEN_ALL                  TYPE        TTR_TOKEN
* | [--->] ITR_TOKEN_POST                 TYPE        TTR_TOKEN(optional)
* | [--->] ITR_TOKEN_INLINE               TYPE        TTR_TOKEN(optional)
* | [--->] ITR_NO_GROUPING                TYPE        TTR_TOKEN(optional)
* | [<-()] RO_                            TYPE REF TO zcl_llm_00_git_source
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD new.

    ro_ = NEW zcl_llm_00_git_source(
      it_              = it_
      itr_token_all    = itr_token_all
      itr_token_post   = itr_token_post
      itr_token_inline = itr_token_inline
      itr_no_grouping  = itr_no_grouping
    ).

  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Public Method zcl_llm_00_git_source=>NEW_BY_AQO
* +-------------------------------------------------------------------------------------------------+
* | [--->] IT_                            TYPE        STANDARD TABLE
* | [--->] IV_AQO_PACKAGE                 TYPE        STRING (default ='$LOCAL_GIT')
* | [--->] IV_AQO_OPTION                  TYPE        STRING (default ='ACTIVE_COMMENTS')
* | [<-()] RO_                            TYPE REF TO zcl_llm_00_git_source
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD new_by_aqo.
    DATA: ls_aqo TYPE ts_aqo.
    DATA(lo_aqo) = zcl_aqo_option=>create(
      iv_package_id = iv_aqo_package
      iv_option_id  = iv_aqo_option
      ir_data       = REF #( ls_aqo )
    ).

    ro_ = zcl_llm_00_git_source=>new(
      it_              = it_
      itr_token_all    = ls_aqo-token_all
      itr_token_post   = ls_aqo-token_post
      itr_token_inline = ls_aqo-token_inline
      itr_no_grouping  = ls_aqo-no_grouping
    ).

  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Public Method zcl_llm_00_git_source=>NEW_FROM_STRING_AND_AQO
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_                            TYPE        STRING
* | [--->] IV_AQO_PACKAGE                 TYPE        STRING (default ='$LOCAL_GIT')
* | [--->] IV_AQO_OPTION                  TYPE        STRING (default ='ACTIVE_COMMENTS')
* | [<-()] RO_                            TYPE REF TO zcl_llm_00_git_source
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD new_from_string_and_aqo.
    DATA: ls_aqo TYPE ts_aqo.
    DATA(lo_aqo) = zcl_aqo_option=>create(
      iv_package_id = iv_aqo_package
      iv_option_id  = iv_aqo_option
      ir_data       = REF #( ls_aqo )
    ).

    DATA(lv_) = iv_.
    DATA:lt_ TYPE string_t.
    REPLACE ALL OCCURRENCES OF zif_col=>cr_lf IN lv_ WITH zif_col=>n.
    SPLIT lv_ AT zif_col=>n INTO TABLE lt_.

    ro_ = zcl_llm_00_git_source=>new(
      it_              = lt_
      itr_token_all    = ls_aqo-token_all
      itr_token_post   = ls_aqo-token_post
      itr_token_inline = ls_aqo-token_inline
      itr_no_grouping  = ls_aqo-no_grouping
    ).

  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Static Public Method zcl_llm_00_git_source=>NEW_FROM_TAB_AND_AQO
* +-------------------------------------------------------------------------------------------------+
* | [--->] IT_                            TYPE        STRING_T
* | [--->] IV_AQO_PACKAGE                 TYPE        STRING (default ='$LOCAL_GIT')
* | [--->] IV_AQO_OPTION                  TYPE        STRING (default ='ACTIVE_COMMENTS')
* | [<-()] RO_                            TYPE REF TO zcl_llm_00_git_source
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD new_from_tab_and_aqo.
    DATA: ls_aqo TYPE ts_aqo.
    DATA(lo_aqo) = zcl_aqo_option=>create(
      iv_package_id = iv_aqo_package
      iv_option_id  = iv_aqo_option
      ir_data       = REF #( ls_aqo )
    ).

    ro_ = zcl_llm_00_git_source=>new(
      it_              = it_
      itr_token_all    = ls_aqo-token_all
      itr_token_post   = ls_aqo-token_post
      itr_token_inline = ls_aqo-token_inline
      itr_no_grouping  = ls_aqo-no_grouping
    ).

  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Instance Public Method zcl_llm_00_git_source->PPS
* +-------------------------------------------------------------------------------------------------+
* | [--->] IV_                            TYPE        STRING (default ='{cp}')
* | [<-()] RO_                            TYPE REF TO zcl_llm_00_git_source
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD pps.
    ro_ = me.
    LOOP AT mt_node REFERENCE INTO DATA(lr_node) WHERE name_index IN mtr_index.
      DATA(lv_node_name) = cl_abap_syntax_tree=>g_astnames[ lr_node->name_index ]-name.
      DATA(lv_tabix) = sy-tabix.
      DATA(ls_token) = me->get_current_token_pair( lv_tabix ).
      APPEND VALUE #(
        row             = ls_token-tail-row
        col             = ls_token-tail-col
        node_name       = lv_node_name
        node_name_diff  = lv_node_name
        node_name_index = lr_node->name_index
*"       comment         = |{ lv_node_name } { ls_token-head-str } . { ls_token-tail-str } |
*        comment         = |<co id="{ ls_token-tail-row + lv_offset }" type="{ lv_node_name }">\{comment placeholder\}</co>|
        token_head      = ls_token-head
        token_tail      = ls_token-tail
        comment_kind    = COND #(
          WHEN lv_node_name IN mtr_name_inline AND mtr_name_inline IS NOT INITIAL THEN 'inline'
          WHEN lv_node_name IN mtr_name_post   AND mtr_name_post   IS NOT INITIAL THEN 'post'
          ELSE 'pre'
        )
      ) TO mt_ac.
    ENDLOOP.

    DATA: lr_ac TYPE REF TO ts_active_comment.
*    LOOP AT mt_ac REFERENCE INTO lr_ac WHERE node_name IN mtr_no_grouping.
*      lr_ac->node_name_diff = lr_ac->node_name_diff && '-' && CONV string( sy-tabix ).
*    ENDLOOP.
*    SORT mt_ac BY row node_name_diff.
*    DELETE ADJACENT DUPLICATES FROM mt_ac COMPARING node_name_diff.
    SORT mt_ac BY row comment_kind.
    DELETE ADJACENT DUPLICATES FROM mt_ac COMPARING row comment_kind.
*--------------------------------------------------------------------*
    DATA(lv_counter) = 0.
    mt_post = mt_.

    LOOP AT mt_ac REFERENCE INTO lr_ac.
      CASE lr_ac->comment_kind.
        WHEN 'inline'.
          DATA(lv_row) = lr_ac->row + lv_counter.

          lr_ac->comment = |"~ <co id="{ lv_row }" type="{ lr_ac->node_name }">{ iv_ }</co>|.
          DATA(lr_post) = REF #( mt_post[ lv_row ] OPTIONAL ).
          IF lr_post IS BOUND.
            lr_post->* = lr_post->* && lr_ac->comment.
            CONTINUE.
          ENDIF.
        WHEN 'post'.
          lv_row = lr_ac->row + lv_counter + 1.
        WHEN OTHERS.
          lv_row = lr_ac->row + lv_counter.
      ENDCASE.
      IF lv_row = 0.
        lv_row = 1.
      ENDIF.
      lr_ac->comment = |*<co id="{ lv_row }" type="{ lr_ac->node_name }">{ iv_ }</co>|.
      INSERT lr_ac->comment INTO mt_post INDEX lv_row.
      ADD 1 TO lv_counter.
    ENDLOOP.
  ENDMETHOD.


* <SIGNATURE>---------------------------------------------------------------------------------------+
* | Instance Private Method zcl_llm_00_git_source->STATEMENT_TO_STRING
* +-------------------------------------------------------------------------------------------------+
* | [--->] IS_                            TYPE        SSTMNT
* | [<-()] RV_                            TYPE        STRING
* +--------------------------------------------------------------------------------------</SIGNATURE>
  METHOD statement_to_string.
    LOOP AT mt_token REFERENCE INTO DATA(lr_token) FROM is_-from TO is_-to.
      IF sy-tabix = 1.
        rv_ = lr_token->str.
        CONTINUE.
      ENDIF.
      rv_ = rv_ && ` ` && lr_token->str.
    ENDLOOP.
    "rv_ = rv_ && is_-terminator.
    rv_ = rv_ && '.'.
  ENDMETHOD.
ENDCLASS.
