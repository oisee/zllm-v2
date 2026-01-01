class ZCL_LLM_00_SRC definition
  public
  final
  create private .

public section.

  types STRING_T type ZIF_LLM_00_TYPES=>STRING_T .
  types:
    BEGIN OF ts_coord,
        s_row TYPE i,
        s_col TYPE i,
        e_row TYPE i,
        e_col TYPE i,
      END OF ts_coord .
  types:
    BEGIN OF ts_cut,
        head TYPE string_t,
        cut  TYPE string_t,
        tail TYPE string_t,
      END OF ts_cut .
  types:
    ttr_string TYPE RANGE OF string .
  types:
    ttr_token TYPE RANGE OF text50 .
  types:
    ttr_name TYPE RANGE OF string .
  types:
    ttr_index TYPE RANGE OF i .
  types:
    BEGIN OF ts_scan_res,
        t_level     TYPE slevel_tab,
        t_statement TYPE sstmnt_tab,
        t_token     TYPE stokesx_tab,
        t_node      TYPE cl_abap_syntax_tree=>t_nodeinfotab,
        o_tree      TYPE REF TO cl_abap_syntax_tree,
      END OF ts_scan_res .
  types:
    BEGIN OF ts_token_res,
        tr_name       TYPE ttr_name,
        tr_name_index TYPE ttr_index,
*       t_filter TYPE cl_abap_syntax_tree=>t_name_filter,
      END OF ts_token_res .
  types:
    BEGIN OF ts_aqo,
        token_all    TYPE ttr_token, "
        token_post   TYPE ttr_token, "post-commented tokens (nodes)
        token_inline TYPE ttr_token, "inline commented tokens
        no_grouping  TYPE ttr_token, "no grouping for these nodes
      END OF ts_aqo .
  types:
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
  types:
    tt_active_comment TYPE STANDARD TABLE OF ts_active_comment WITH KEY row .
  types:
    BEGIN OF ts_token_pair,
        head     TYPE stokesx,
        head_idx TYPE i,
        tail     TYPE stokesx,
        tail_idx TYPE i,
      END OF ts_token_pair .

  class-data GV_PAD type STRING .

  class-methods GET_AQO
    returning
      value(RS_) type TS_AQO .
  class-methods CLASS_CONSTRUCTOR .
  class-methods COMPRESS
    importing
      !IT_ type STRING_T optional
    preferred parameter IT_
    returning
      value(RT_) type STRING_T .
  class-methods CUT_SRC
    importing
      !IT_ type STRING_T
      !IS_COORD type TS_COORD
    returning
      value(RS_) type TS_CUT .
  class-methods ALL_CUTS_FOR_ENCLOSING_TOKENS
    importing
      !IT_ type STRING_T
      !IV_TOKEN_START type STRING
      !IV_TOKEN_END type STRING
      !IV_ type STRING .
  class-methods CUT
    importing
      !ITR_TOKEN_TEXT type TTR_STRING optional
      !IT_ type STRING_T
      !IV_TOKEN_START type STRING
      !IV_TOKEN_END type STRING
    returning
      value(RS_) type TS_CUT .
  class-methods CUT_COUNT
    importing
      !ITR_TOKEN_TEXT type TTR_STRING optional
      !IT_ type STRING_T
      !IV_TOKEN_START type STRING
      !IV_TOKEN_END type STRING
    returning
      value(RV_) type I .
  class-methods FILTER
    importing
      !ITR_TOKEN_TEXT type TTR_STRING optional
      !IT_ type STRING_T
      !ITR_TOKEN type TTR_TOKEN
    returning
      value(RT_) type STRING_T .
*       !itr_token_all    TYPE ttr_token OPTIONAL
*       !itr_token_post   TYPE ttr_token OPTIONAL
*       !itr_token_inline TYPE ttr_token OPTIONAL
*       !itr_no_grouping  TYPE ttr_token OPTIONAL
  class-methods INJECT
    importing
      !IV_CP type STRING default '{comment-placeholder}'
      !IT_ type STRING_T
      !IV_ type STRING optional
      !IV_PRE type STRING default `"~ `
      !IV_PST type STRING default `"~ `
      !IV_INL type STRING default `"~ `
    preferred parameter IT_
    returning
      value(RT_) type STRING_T .
  class-methods RES_TO_SRC
    importing
      !IV_ type STRING
    returning
      value(RT_) type STRING_T .
  class-methods SRC_TO_STR
    importing
      !IT_ type STRING_T
    returning
      value(RV_) type STRING .
  class-methods COMMENT
    importing
      !IV_ type STRING
      !IV_COMMENT_PREFIX type STRING default `"~ `
    returning
      value(RV_) type STRING .
  class-methods NEW
    returning
      value(RO_) type ref to ZCL_LLM_00_SRC .
  class-methods COMMENT_T
    importing
      !IV_ type STRING
      !IV_COMMENT_PREFIX type STRING default `"~ `
    returning
      value(RT_) type STRING_T .
  PROTECTED SECTION.
private section.

  data MT_ type STRING_T .
  data MT_POST type STRING_T .
  data MT_AC type TT_ACTIVE_COMMENT .
    "DATA ms_aqo TYPE ts_aqo .
  data MO_TREE type ref to CL_ABAP_SYNTAX_TREE .
  data MT_LEVEL type SLEVEL_TAB .
  data MT_STATEMENT type SSTMNT_TAB .
  data MT_TOKEN type STOKESX_TAB .
  data MT_NODE type CL_ABAP_SYNTAX_TREE=>T_NODEINFOTAB .
  data MV_NODE_LINES type I .
  data MTR_NAME type TTR_NAME .
  data MTR_NAME_POST type TTR_NAME .
  data MTR_NAME_INLINE type TTR_NAME .
  data MTR_NO_GROUPING type TTR_NAME .
  data MTR_INDEX type TTR_INDEX .
  data MTR_INDEX_POST type TTR_INDEX .
"   CLASS-DATA go_aqo TYPE REF TO zcl_aqo_option .
  class-data GS_AQO type TS_AQO .

  class-methods SCAN
    importing
      !IT_ type STRING_T optional
    preferred parameter IT_
    returning
      value(RS_) type TS_SCAN_RES .
  class-methods CONVERT_TOKEN_TO_INDEX
    importing
      !ITR_ type TTR_TOKEN
      !IO_TREE type ref to CL_ABAP_SYNTAX_TREE
    returning
      value(RS_) type TS_TOKEN_RES .
  class-methods GET_CURRENT_TOKEN_PAIR
    importing
      !IV_ type I
      !IT_NODE type CL_ABAP_SYNTAX_TREE=>T_NODEINFOTAB
      !IT_TOKEN type STOKESX_TAB
    returning
      value(RS_) type TS_TOKEN_PAIR .
  class-methods GET_CURRENT_STATEMENT
    importing
      !IV_ type I
      !IT_STATEMENT type SSTMNT_TAB
    returning
      value(RS_) type SSTMNT .
  class-methods STATEMENT_TO_STRING
    importing
      !IS_ type SSTMNT
      !IT_TOKEN type STOKESX_TAB
    returning
      value(RV_) type STRING .
  class-methods STATEMENT_TO_STRING_WITH_TERM
    importing
      !IS_ type SSTMNT
      !IT_TOKEN type STOKESX_TAB
    returning
      value(RT_) type STRING_T .
ENDCLASS.



CLASS ZCL_LLM_00_SRC IMPLEMENTATION.


  METHOD ALL_CUTS_FOR_ENCLOSING_TOKENS.
    DATA(ls_) = scan( it_ ).

    DATA(ls_coord) = VALUE ts_coord( ).

*    data(ls_find_next_token_starting_from(
*      it_      = it_
**     iv_start = 1
*      iv_token = iv_token_start
*    ).

    LOOP AT ls_-t_token REFERENCE INTO DATA(lr_token) WHERE str = iv_token_start.
      DATA(lv_s_tabix) = sy-tabix.
      EXIT.
    ENDLOOP.

    DATA(ls_s_statement) = get_current_statement(
      iv_          = lv_s_tabix
      it_statement = ls_-t_statement
    ).

    DATA(ls_s_token) = ls_-t_token[ ls_s_statement-to + 1 ].
    ls_coord-s_row = ls_s_token-row.
    ls_coord-s_col = ls_s_token-col.

    LOOP AT ls_-t_token REFERENCE INTO lr_token FROM lv_s_tabix WHERE str = iv_token_end.
      DATA(lv_e_tabix) = sy-tabix.
      EXIT.
    ENDLOOP.

    DATA(ls_e_statement) = get_current_statement(
      iv_          = ( lv_e_tabix )
      it_statement = ls_-t_statement
    ).

    DATA(ls_e_token) = ls_-t_token[ ls_e_statement-from  ].
    ls_coord-e_row = ls_e_token-row.
    ls_coord-e_col = ls_e_token-col.

*    rs_ = cut_src(
*      it_      = it_
*      is_coord = ls_coord
*    ).

*    DATA(ls_s) = convert_token_to_index( itr_ = VALUE ttr_token( ( sign = 'I' option = 'EQ' low = iv_token_start ) ) io_tree = ls_-o_tree ).
*    DATA(ls_e) = convert_token_to_index( itr_ = VALUE ttr_token( ( sign = 'I' option = 'EQ' low = iv_token_end   ) ) io_tree = ls_-o_tree ).
*
*    DATA(ls_coord) = VALUE ts_coord(
*    ).
*    DATA(lv_start) = 1.
*    LOOP AT ls_-t_node REFERENCE INTO DATA(lr_node) WHERE name_index IN ls_s-tr_name_index.
*      DATA(lv_node_name) = cl_abap_syntax_tree=>g_astnames[ lr_node->name_index ]-name.
*      DATA(lv_tabix)     = sy-tabix.
*      DATA(ls_token)     = get_current_token_pair( iv_ = lv_tabix it_node = ls_-t_node it_token = ls_-t_token ).
*      DATA(ls_statement) = get_current_statement(  iv_ = ls_token-head_idx it_statement = ls_-t_statement ).
*      IF ls_token-tail-str IN itr_token_text.
**        APPEND statement_to_string( is_ = ls_statement it_token = ls_-t_token ) TO rt_.
*        DATA(ls_token_start) = ls_token.
*        lv_start = lv_tabix.
*      ENDIF.
*    ENDLOOP.
*    DATA(lv_end) = lv_start.
*
*    LOOP AT ls_-t_node REFERENCE INTO lr_node FROM lv_start WHERE name_index IN ls_e-tr_name_index.
*      lv_node_name = cl_abap_syntax_tree=>g_astnames[ lr_node->name_index ]-name.
*      lv_tabix     = sy-tabix.
*      ls_token     = get_current_token_pair( iv_ = lv_tabix it_node = ls_-t_node it_token = ls_-t_token ).
*      ls_statement = get_current_statement(  iv_ = ls_token-head_idx it_statement = ls_-t_statement ).
*      IF ls_token-tail-str IN itr_token_text.
**        APPEND statement_to_string( is_ = ls_statement it_token = ls_-t_token ) TO rt_.
*        DATA(ls_token_end) = ls_token.
*        lv_start = lv_tabix.
*      ENDIF.
*    ENDLOOP.

  ENDMETHOD.


  METHOD class_constructor.
    gv_pad = `    `. "len 4
    DO 8 TIMES.
      gv_pad = gv_pad && gv_pad.
    ENDDO.
    " gv_pad is now len 1024
*    go_aqo = zcl_aqo_option=>create(
*      iv_package_id = '$LOCAL_GIT'
*      iv_option_id  = 'ACTIVE_COMMENTS'
*      ir_data       = REF #( gs_aqo )
*    ).

    gs_aqo = get_aqo( ).

    APPEND LINES OF gs_aqo-token_inline TO gs_aqo-token_all.
    APPEND LINES OF gs_aqo-token_post   TO gs_aqo-token_all.
    APPEND LINES OF gs_aqo-no_grouping  TO gs_aqo-token_all.

    SORT gs_aqo-token_inline BY sign option low high.
    DELETE ADJACENT DUPLICATES FROM gs_aqo-token_inline.

    SORT gs_aqo-token_post BY sign option low high.
    DELETE ADJACENT DUPLICATES FROM gs_aqo-token_post.

    SORT gs_aqo-token_all BY sign option low high.
    DELETE ADJACENT DUPLICATES FROM gs_aqo-token_all.

  ENDMETHOD.


  METHOD comment.

    DATA(lt_) = comment_t( iv_ ).
    rv_ = zcl_llm=>tab_to_string( lt_ ).

  ENDMETHOD.


  METHOD comment_t.
    IF iv_ IS INITIAL.
      RETURN.
    ENDIF.
    rt_ = zcl_llm=>string_to_tab( iv_ ).
    LOOP AT rt_ REFERENCE INTO DATA(lr_).
      DATA(lv_) = condense( lr_->* ).
      IF lv_ IS INITIAL.
        CONTINUE.
      ENDIF.
      IF lv_+0(1) = '"' OR lv_+0(1) = '*'.
        CONTINUE. "already a comment
      ENDIF.
      lr_->* = iv_comment_prefix && lr_->*. "comment line
    ENDLOOP.

  ENDMETHOD.


  METHOD compress.
    DATA(ls_) = scan( it_ ).
    LOOP AT ls_-t_statement REFERENCE INTO DATA(lr_statement).
      APPEND statement_to_string( is_ = lr_statement->* it_token = ls_-t_token ) TO rt_.
      "APPEND LINES OF statement_to_string_with_term( is_ = lr_statement->* it_token = ls_-t_token ) TO rt_.
    ENDLOOP.
  ENDMETHOD.


  METHOD convert_token_to_index.

    rs_-tr_name       = CORRESPONDING ttr_name( itr_ ).
    DATA(lt_filter)   = io_tree->get_name_filter( name_range = rs_-tr_name ).
    rs_-tr_name_index = VALUE ttr_index( FOR ls_filter IN lt_filter
      ( sign   = 'I'
        option = COND #( WHEN ls_filter-lo = ls_filter-hi THEN 'EQ' ELSE 'BT' )
        low    = ls_filter-lo high = ls_filter-hi )
    ).

  ENDMETHOD.


  METHOD cut.
    DATA(ls_) = scan( it_ ).

    DATA(ls_coord) = VALUE ts_coord( ).

    LOOP AT ls_-t_token REFERENCE INTO DATA(lr_token) WHERE str = iv_token_start.
      DATA(lv_s_tabix) = sy-tabix.
      EXIT.
    ENDLOOP.

    DATA(ls_s_statement) = get_current_statement(
      iv_          = lv_s_tabix
      it_statement = ls_-t_statement
    ).

    DATA(ls_s_token) = ls_-t_token[ ls_s_statement-to + 1 ].
    ls_coord-s_row = ls_s_token-row.
    ls_coord-s_col = ls_s_token-col.

    LOOP AT ls_-t_token REFERENCE INTO lr_token FROM lv_s_tabix WHERE str = iv_token_end.
      DATA(lv_e_tabix) = sy-tabix.
      EXIT.
    ENDLOOP.

    DATA(ls_e_statement) = get_current_statement(
      iv_          = ( lv_e_tabix )
      it_statement = ls_-t_statement
    ).

    DATA(ls_e_token) = ls_-t_token[ ls_e_statement-from  ].
    ls_coord-e_row = ls_e_token-row.
    ls_coord-e_col = ls_e_token-col.

    rs_ = cut_src(
      it_      = it_
      is_coord = ls_coord
    ).

*    DATA(ls_s) = convert_token_to_index( itr_ = VALUE ttr_token( ( sign = 'I' option = 'EQ' low = iv_token_start ) ) io_tree = ls_-o_tree ).
*    DATA(ls_e) = convert_token_to_index( itr_ = VALUE ttr_token( ( sign = 'I' option = 'EQ' low = iv_token_end   ) ) io_tree = ls_-o_tree ).
*
*    DATA(ls_coord) = VALUE ts_coord(
*    ).
*    DATA(lv_start) = 1.
*    LOOP AT ls_-t_node REFERENCE INTO DATA(lr_node) WHERE name_index IN ls_s-tr_name_index.
*      DATA(lv_node_name) = cl_abap_syntax_tree=>g_astnames[ lr_node->name_index ]-name.
*      DATA(lv_tabix)     = sy-tabix.
*      DATA(ls_token)     = get_current_token_pair( iv_ = lv_tabix it_node = ls_-t_node it_token = ls_-t_token ).
*      DATA(ls_statement) = get_current_statement(  iv_ = ls_token-head_idx it_statement = ls_-t_statement ).
*      IF ls_token-tail-str IN itr_token_text.
**        APPEND statement_to_string( is_ = ls_statement it_token = ls_-t_token ) TO rt_.
*        DATA(ls_token_start) = ls_token.
*        lv_start = lv_tabix.
*      ENDIF.
*    ENDLOOP.
*    DATA(lv_end) = lv_start.
*
*    LOOP AT ls_-t_node REFERENCE INTO lr_node FROM lv_start WHERE name_index IN ls_e-tr_name_index.
*      lv_node_name = cl_abap_syntax_tree=>g_astnames[ lr_node->name_index ]-name.
*      lv_tabix     = sy-tabix.
*      ls_token     = get_current_token_pair( iv_ = lv_tabix it_node = ls_-t_node it_token = ls_-t_token ).
*      ls_statement = get_current_statement(  iv_ = ls_token-head_idx it_statement = ls_-t_statement ).
*      IF ls_token-tail-str IN itr_token_text.
**        APPEND statement_to_string( is_ = ls_statement it_token = ls_-t_token ) TO rt_.
*        DATA(ls_token_end) = ls_token.
*        lv_start = lv_tabix.
*      ENDIF.
*    ENDLOOP.

  ENDMETHOD.


  METHOD cut_count.
    DATA(ls_) = scan( it_ ).

    DATA(ls_coord) = VALUE ts_coord( ).

    DATA(lv_result) = 'X'.
    DATA(lv_e_tabix) = 1.
    WHILE lv_result = abap_true.
      CLEAR lv_result.
      LOOP AT ls_-t_token REFERENCE INTO DATA(lr_token) FROM lv_e_tabix WHERE str = iv_token_start.
        DATA(lv_s_tabix) = sy-tabix.
        EXIT.
      ENDLOOP.
      LOOP AT ls_-t_token REFERENCE INTO lr_token FROM lv_s_tabix WHERE str = iv_token_end.
        lv_e_tabix = sy-tabix.
        ADD 1 TO rv_.
        lv_result = 'X'.
        EXIT.
      ENDLOOP.
    ENDWHILE.

  ENDMETHOD.


  METHOD cut_src.
    "~ Initial method description: Splits the source code into head, cut, and tail segments based on provided coordinates.
    "  Cut the source code into three parts: head, cut, and tail based on the coordinates
    "~ This method is designed to segment source code into three parts (head, cut, tail) based on specified coordinates,
    "~ facilitating operations like extraction or modification within these segments.
    "~ Inputs include the source code as a table and coordinates for segmentation; outputs are the segmented parts of the code.
    "~ The method ensures that segmentation respects the logical structure of the code by adjusting boundaries to valid positions,
    "~ avoiding partial line cuts.
    IF it_ IS INITIAL.
      RETURN.
    ENDIF.

    rs_-head = it_.

    DATA(ls_coord) = is_coord. " local copy to adjust
    DATA(lv_rows)  = lines( it_ ).                          "~ Determines the total number of rows in the input table to guide further processing.
*   data(lv_first_row) = it_[ 1 ].
*   data(lv_last_row)  = it_[ lv_rows ].

    IF ls_coord-s_row < 1.
      RETURN.
    ENDIF.

    IF ls_coord-e_row < 1.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    IF ls_coord-s_row > ls_coord-e_row.
      DATA(lv_temp) = ls_coord-s_row.
      ls_coord-s_row = ls_coord-e_row.
      ls_coord-e_row = lv_temp.
    ENDIF.

    IF ls_coord-s_row = ls_coord-e_row.
      IF ls_coord-s_col > ls_coord-e_col.
        lv_temp = ls_coord-s_col.
        ls_coord-s_col = ls_coord-e_col.
        ls_coord-e_col = lv_temp.
      ENDIF.
    ENDIF.

*--------------------------------------------------------------------*
    IF ls_coord-s_row < 1.
      ls_coord-s_row = 1.
    ENDIF.

    IF ls_coord-s_col < 0.
      ls_coord-s_col = 0.
    ENDIF.

    IF ls_coord-e_row > lv_rows.
      ls_coord-e_row = lv_rows.
    ENDIF.

    DATA(lv_first_cut_row) = it_[ ls_coord-s_row ].
    DATA(lv_last_cut_row)  = it_[ ls_coord-e_row ].

    IF ls_coord-s_col > strlen( lv_first_cut_row ).        "~ Checks if the start column exceeds the length of the first row to be cut, adjusting the start position if necessary.
      ls_coord-s_col = 0.
      ADD 1 TO ls_coord-s_row.
    ENDIF.

*    IF ls_coord-s_row > lv_rows.
*      RETURN.
*    ENDIF.
*
*    IF ls_coord-s_col > ls_coord-e_col.
*      RETURN.
*    ENDIF.
*--------------------------------------------------------------------*
    " If the end column of the cut is greater than the length of the last row of the cut,
    " adjust the end column to the length of the last row of the cut.

    IF ls_coord-e_col > strlen( lv_last_cut_row ).         "~ Adjusts the end column index if it exceeds the length of the last row to be cut.
      ls_coord-e_col = strlen( lv_last_cut_row ).          "~ Sets the end column to the length of the last row in the cut segment, ensuring it does not exceed the row's bounds.
    ENDIF.
*--------------------------------------------------------------------*
    CLEAR  rs_-head.
    APPEND LINES OF it_ FROM 1              TO ls_coord-s_row TO rs_-head.
    APPEND LINES OF it_ FROM ls_coord-s_row TO ls_coord-e_row TO rs_-cut.
    APPEND LINES OF it_ FROM ls_coord-e_row TO lv_rows        TO rs_-tail.
*--------------------------------------------------------------------*

    "~ Obtains references to the last line of the head segment, the first and last lines of the cut segment, and the first line of the tail segment for further processing.
    DATA(lr_last_head)  = REF #( rs_-head[ ls_coord-s_row ] ).
    DATA(lr_first_cut)  = REF #( rs_-cut[ 1 ] ).
    DATA(lr_last_cut)   = REF #( rs_-cut[ lines( rs_-cut ) ] ).
    DATA(lr_first_tail) = REF #( rs_-tail[ 1 ] ).

    DATA(lv_len_last_head)  = strlen( lr_last_head->*  ).  "~ Calculates the length of the last line in the head segment.
    DATA(lv_len_first_cut)  = strlen( lr_first_cut->*  ).  "~ Calculates the length of the first line in the cut segment.
    DATA(lv_len_last_cut)   = strlen( lr_last_cut->*   ).  "~ Calculates the length of the last line in the cut segment.
    DATA(lv_len_first_tail) = strlen( lr_first_tail->* ).  "~ Calculates the length of the first line in the tail segment.

    IF ls_coord-s_col < lv_len_last_head AND ls_coord-s_col > 1.
      lr_last_head->* = substring( val = lr_last_head->* len = ls_coord-s_col ). "~ Trims the last line of the head segment to the start column, preparing it for concatenation.
    ENDIF.

    IF ls_coord-e_col < lv_len_first_tail AND ls_coord-e_col > 1  .
      lr_first_tail->* = lr_first_tail->*+ls_coord-e_col.
    ENDIF.

    IF lines( rs_-cut ) = 1.                               "~ Checks if the cut segment consists of only one line, potentially for special handling.
      IF ls_coord-s_col < lv_len_first_cut AND ls_coord-s_col > 1.
        lr_first_cut->* = lr_first_cut->*+ls_coord-s_col.
      ENDIF.
      DATA(lv_diff) = ls_coord-e_col - ls_coord-s_col.
      IF ls_coord-e_col < lv_len_last_cut AND ls_coord-e_col > 1  .
        lr_last_cut->* = substring( val = lr_last_cut->* len = lv_diff ).
      ENDIF.
    ELSE.
      IF ls_coord-s_col < lv_len_first_cut AND ls_coord-s_col > 1.
        lr_first_cut->* = lr_first_cut->*+ls_coord-s_col.
      ENDIF.
      IF ls_coord-e_col < lv_len_last_cut AND ls_coord-e_col > 1  .
        lr_last_cut->* = substring( val = lr_last_cut->* len = ls_coord-e_col ).
      ENDIF.
    ENDIF.

  ENDMETHOD.


  METHOD filter.
    DATA(ls_) = scan( it_ ).
    DATA(ls_all) = convert_token_to_index( itr_ = itr_token io_tree = ls_-o_tree ).

    LOOP AT ls_-t_node REFERENCE INTO DATA(lr_node) WHERE name_index IN ls_all-tr_name_index.
      DATA(lv_node_name) = cl_abap_syntax_tree=>g_astnames[ lr_node->name_index ]-name.
      DATA(lv_tabix)     = sy-tabix.
      DATA(ls_token)     = get_current_token_pair( iv_ = lv_tabix it_node = ls_-t_node it_token = ls_-t_token ).
      DATA(ls_statement) = get_current_statement(  iv_ = ls_token-head_idx it_statement = ls_-t_statement ).
      IF ls_token-tail-str IN itr_token_text.
        APPEND statement_to_string( is_ = ls_statement it_token = ls_-t_token ) TO rt_.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_current_statement.

    LOOP AT it_statement INTO rs_ WHERE from <= iv_ AND to >= iv_.
      EXIT.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_current_token_pair.
    DATA(lv_lines) = lines( it_node ).
    LOOP AT it_node FROM iv_ TO lv_lines REFERENCE INTO DATA(lr_node).
      IF rs_-head IS INITIAL.
        rs_-head = VALUE #( it_token[ lr_node->token_index ] OPTIONAL ).
        rs_-head_idx = lr_node->token_index.
      ENDIF.
      IF lr_node->token_index = 0.
        CONTINUE.
      ENDIF.
      rs_-tail = VALUE #( it_token[ lr_node->token_index ] OPTIONAL ).
      rs_-tail_idx = lr_node->token_index.
      RETURN.
    ENDLOOP.
  ENDMETHOD.


  METHOD inject.
    DATA: lt_ LIKE it_.
    IF iv_ IS NOT INITIAL.
      lt_ = zcl_llm=>string_to_tab( iv_ ).
    ELSE.
      lt_    = it_.
    ENDIF.
    rt_ = lt_.
    DATA(ls_)    = scan( lt_ ).
    DATA(ls_all) = convert_token_to_index( itr_ = gs_aqo-token_all    io_tree = ls_-o_tree ).
    DATA(ls_pst) = convert_token_to_index( itr_ = gs_aqo-token_post   io_tree = ls_-o_tree ).
    DATA(ls_inl) = convert_token_to_index( itr_ = gs_aqo-token_inline io_tree = ls_-o_tree ).
    DATA(ls_nog) = convert_token_to_index( itr_ = gs_aqo-no_grouping  io_tree = ls_-o_tree ).

    DATA: lt_ac TYPE tt_active_comment.

    "~ Method implementation for processing syntax tree nodes.
    "~ This code is part of a method for processing syntax tree nodes to generate
    "~ and insert comments into a given structure based on node names and positions.
    "~ It loops through nodes, determines comment types, and inserts comments accordingly.
    "~ The method is crucial for enhancing code readability and maintenance
    "~ by automatically documenting syntax tree structures. inputs include syntax tree nodes and tokens,
    "~ while outputs are modified structures with inserted comments.
    "~ the method relies on predefined
    "~ mappings of node names to comment types and handles inline, post, and default comment insertions.

    "~ Loop through syntax tree nodes filtered by name index.
    LOOP AT ls_-t_node REFERENCE INTO DATA(lr_node) WHERE name_index IN ls_all-tr_name_index.
      "~ Retrieve the node name from the global syntax tree names array.
      DATA(lv_node_name) = cl_abap_syntax_tree=>g_astnames[ lr_node->name_index ]-name.
      DATA(lv_tabix) = sy-tabix.
      DATA(ls_token) = get_current_token_pair( "~ Call method to get the current token pair based on the node's position.
                         iv_      = lv_tabix
                         it_node  = ls_-t_node
                         it_token = ls_-t_token
                       ).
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
 "~ Determine the comment kind based on node name and predefined mappings.
        comment_kind    = COND #(
          WHEN lv_node_name IN ls_inl-tr_name AND ls_inl-tr_name IS NOT INITIAL THEN 'inline'
          WHEN lv_node_name IN ls_pst-tr_name AND ls_pst-tr_name IS NOT INITIAL THEN 'post'
          ELSE 'pre'
        )
      ) TO lt_ac.
    ENDLOOP.

    DATA: lr_ac TYPE REF TO ts_active_comment. "~ Declare a reference to a structure for active comments.
*    LOOP AT mt_ac REFERENCE INTO lr_ac WHERE node_name IN mtr_no_grouping.
*      lr_ac->node_name_diff = lr_ac->node_name_diff && '-' && CONV string( sy-tabix ).
*    ENDLOOP.
*    SORT mt_ac BY row node_name_diff.
*    DELETE ADJACENT DUPLICATES FROM mt_ac COMPARING node_name_diff.
    SORT lt_ac BY row comment_kind.
    DELETE ADJACENT DUPLICATES FROM lt_ac COMPARING row comment_kind.
*--------------------------------------------------------------------*
    DATA(lv_counter) = 0.

    "~ Loop through the active comments table.
    LOOP AT lt_ac REFERENCE INTO lr_ac.
      "~ Switch case based on the kind of comment to process.
      CASE lr_ac->comment_kind.
          "~ Handle inline comments by adjusting row number and appending.
        WHEN 'inline'.
          DATA(lv_row) = lr_ac->row + lv_counter.
          lr_ac->comment = |{ iv_inl } <co id="{ lv_row }" type="{ lr_ac->node_name }">{ iv_cp }</co>|.
          DATA(lr_res) = REF #( rt_[ lv_row ] OPTIONAL ).
          IF lr_res IS BOUND.
            lr_res->* = lr_res->* && lr_ac->comment.
            CONTINUE.
          ENDIF.
          "~ Handle post comments by adjusting row number for insertion.
        WHEN 'post'.
          lv_row = lr_ac->row + lv_counter + 1.
          "~ Handle default case for comment kind, adjusting row number.
        WHEN OTHERS.
          lv_row = lr_ac->row + lv_counter.
      ENDCASE.
      "~ Ensure the row number is not zero before inserting the comment.
      IF lv_row = 0.
        lv_row = 1.
      ENDIF.
      IF lr_ac->comment_kind = 'post'.
        lr_ac->comment = |{ iv_pst }<co id="{ lv_row }" type="{ lr_ac->node_name }">{ iv_cp }</co>|.
      "ELSEIF lr_ac->comment_kind = 'post'.
      "ELSEIF lr_ac->comment_kind = 'pre'.
      ELSE."lr_ac->comment_kind = 'post'.
        lr_ac->comment = |{ iv_pre }<co id="{ lv_row }" type="{ lr_ac->node_name }">{ iv_cp }</co>|.
      ENDIF.
      INSERT lr_ac->comment INTO rt_ INDEX lv_row.
      ADD 1 TO lv_counter.
    ENDLOOP.
  ENDMETHOD.


  METHOD new.
    ro_ = NEW zcl_llm_00_src( ).
  ENDMETHOD.


  METHOD res_to_src.

    DATA(lv_) = iv_.
    REPLACE ALL OCCURRENCES OF zif_col=>cr_lf IN lv_ WITH zif_col=>n.
    SPLIT lv_ AT zif_col=>n INTO TABLE DATA(lt_).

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


  METHOD scan.
    SCAN ABAP-SOURCE it_
     PRESERVING IDENTIFIER ESCAPING LEVELS INTO rs_-t_level
     STATEMENTS INTO rs_-t_statement
     TOKENS INTO rs_-t_token WITH ANALYSIS.

    rs_-o_tree = cl_abap_syntax_tree=>create(
         stmnts = rs_-t_statement
         tokens = rs_-t_token
    ).
    rs_-t_node = rs_-o_tree->get_nodes( ).
  ENDMETHOD.


  METHOD src_to_str.

    LOOP AT it_ REFERENCE INTO DATA(lr_).
      IF sy-tabix = 1.
        rv_ = lr_->*.
      ELSE.
        rv_ = rv_ && zif_col=>n && lr_->*.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.


  METHOD statement_to_string.
    LOOP AT it_token REFERENCE INTO DATA(lr_token) FROM is_-from TO is_-to.
      IF sy-tabix = is_-from.
        rv_ = lr_token->str.
        CONTINUE.
      ENDIF.
      rv_ = rv_ && ` ` && lr_token->str.
    ENDLOOP.
    "rv_ = rv_ && is_-terminator.
    rv_ = rv_ && '.'.
  ENDMETHOD.


  METHOD statement_to_string_with_term.
    DATA:lv_pad   TYPE string.
    DATA:lv_colon TYPE string.
    DATA(ls_) = is_.
    IF ls_-terminator = ','.
      lv_colon = ':'.
    ENDIF.

    IF ls_-colonrow NE 0 AND ls_-colonrow < ls_-from.
      "a part of the following ',' statement, no ':' needed.
      ls_-from = ls_-from + 1.
      CLEAR lv_colon.
      DATA(ls_token) = it_token[ is_-from ].
      lv_pad = substring( val = gv_pad len = ls_-coloncol ).
    ENDIF.

    DATA: lv_ TYPE string.
    LOOP AT it_token REFERENCE INTO DATA(lr_token) FROM ls_-from TO ls_-to.
      IF sy-tabix = ls_-from.
        IF lv_pad IS INITIAL.
          lv_ = lr_token->str && lv_colon.
        ELSE.
          lv_ = lv_pad && lr_token->str && lv_colon.
        ENDIF.
        IF lv_colon IS NOT INITIAL.
          APPEND lv_ TO rt_.
          CLEAR lv_.
        ENDIF.
        CONTINUE.
      ENDIF.
      lv_ = lv_ && ` ` && lr_token->str.
    ENDLOOP.
    lv_ = lv_ && is_-terminator.
    APPEND lv_ TO rt_.
  ENDMETHOD.


  METHOD get_aqo.

    rs_ = VALUE #(
      token_post   = VALUE #(
        ( sign ='I' option = 'EQ'	low = 'ClassDefinition' )
        ( sign ='I' option = 'EQ'	low = 'ClassImplementation' )
        ( sign ='I' option = 'EQ'	low = 'Function' )
        ( sign ='I' option = 'EQ'	low = 'MethodImpl' )
        ( sign ='I' option = 'EQ'	low = 'FunctionPool' )
        ( sign ='I' option = 'EQ'	low = 'MsgClass' )
        ( sign ='I' option = 'EQ'	low = 'Comment' )
        ( sign ='I' option = 'EQ'	low = 'Form' )
        ( sign ='I' option = 'EQ'	low = 'Report' )
        ( sign ='I' option = 'EQ'	low = 'TypePool' )
        ( sign ='I' option = 'EQ'	low = 'EndOf' )
        ( sign ='I' option = 'EQ'	low = 'Class' )
      )
      token_inline = VALUE #(
        ( sign = 'I' option = 'EQ' low = 'Methods' )
        ( sign = 'I' option = 'EQ' low = 'Perform' )
        ( sign = 'I' option = 'EQ' low = 'MCall' )
        ( sign = 'I' option = 'EQ' low = 'ClassMethods' )
      )
      no_grouping  = VALUE #(
        ( sign = 'I' option = 'CP' low = 'Method*' )
        ( sign = 'I' option = 'CP' low = 'Form*' )
      )
      token_all    = VALUE #(
        ( sign = 'I' option = 'CP' low = 'Call*' )
        ( sign = 'I' option = 'CP' low = 'Commit*' )
        ( sign = 'I' option = 'CP' low = 'Db*' )
        ( sign = 'I' option = 'EQ' low = 'Alias' )
        ( sign = 'I' option = 'EQ' low = 'Aliases' )
        ( sign = 'I' option = 'EQ' low = 'AtUserCommand' )
        ( sign = 'I' option = 'EQ' low = 'Call' )
        ( sign = 'I' option = 'EQ' low = 'CallBadi' )
        ( sign = 'I' option = 'EQ' low = 'CallBadiDyn' )
        ( sign = 'I' option = 'EQ' low = 'Case' )
        ( sign = 'I' option = 'EQ' low = 'Class' )
        ( sign = 'I' option = 'EQ' low = 'ClassConstructor' )
        ( sign = 'I' option = 'EQ' low = 'ClassData' )
        ( sign = 'I' option = 'EQ' low = 'ClassDefinition' )
        ( sign = 'I' option = 'EQ' low = 'ClassDefinitionDeferred' )
        ( sign = 'I' option = 'EQ' low = 'ClassDefinitionLoad' )
        ( sign = 'I' option = 'EQ' low = 'ClassDefinitionLocalFriends' )
        ( sign = 'I' option = 'EQ' low = 'ClassEvent' )
        ( sign = 'I' option = 'EQ' low = 'ClassImplementation' )
        ( sign = 'I' option = 'EQ' low = 'ClassInto' )
        ( sign = 'I' option = 'EQ' low = 'ClassMethods' )
        ( sign = 'I' option = 'EQ' low = 'ClassPool' )
        ( sign = 'I' option = 'EQ' low = 'Classes' )
        ( sign = 'I' option = 'EQ' low = 'CollectItab' )
        ( sign = 'I' option = 'EQ' low = 'Comment' )
        ( sign = 'I' option = 'EQ' low = 'ConsCond' )
        ( sign = 'I' option = 'EQ' low = 'ConsNew' )
        ( sign = 'I' option = 'EQ' low = 'ConsSwitch' )
        ( sign = 'I' option = 'EQ' low = 'Constant' )
        ( sign = 'I' option = 'EQ' low = 'Continue' )
        ( sign = 'I' option = 'EQ' low = 'CreateClass' )
        ( sign = 'I' option = 'EQ' low = 'CreateObject' )
        ( sign = 'I' option = 'EQ' low = 'CteInterface' )
        ( sign = 'I' option = 'EQ' low = 'CustomerFunction' )
        ( sign = 'I' option = 'EQ' low = 'DBTable' )
        ( sign = 'I' option = 'EQ' low = 'DbProcCall' )
        ( sign = 'I' option = 'EQ' low = 'DeleteClass' )
        ( sign = 'I' option = 'EQ' low = 'DeleteDbtab' )
        ( sign = 'I' option = 'EQ' low = 'Do' )
        ( sign = 'I' option = 'EQ' low = 'DynCond' )
        ( sign = 'I' option = 'EQ' low = 'DynamicCondition' )
        ( sign = 'I' option = 'EQ' low = 'Else' )
        ( sign = 'I' option = 'EQ' low = 'ElseIf' )
        ( sign = 'I' option = 'EQ' low = 'Exit' )
        ( sign = 'I' option = 'EQ' low = 'ExitFromSql' )
        ( sign = 'I' option = 'EQ' low = 'ExitFromStepLoop' )
        ( sign = 'I' option = 'EQ' low = 'FCall' )
        ( sign = 'I' option = 'EQ' low = 'Form' )
        ( sign = 'I' option = 'EQ' low = 'Function' )
        ( sign = 'I' option = 'EQ' low = 'FunctionPool' )
        ( sign = 'I' option = 'EQ' low = 'GetBadi' )
        ( sign = 'I' option = 'EQ' low = 'If' )
        ( sign = 'I' option = 'EQ' low = 'IfFound' )
        ( sign = 'I' option = 'EQ' low = 'InsertDbtab' )
        ( sign = 'I' option = 'EQ' low = 'Interface' )
        ( sign = 'I' option = 'EQ' low = 'InterfaceCompId' )
        ( sign = 'I' option = 'EQ' low = 'InterfaceDeferred' )
        ( sign = 'I' option = 'EQ' low = 'InterfaceLoad' )
        ( sign = 'I' option = 'EQ' low = 'InterfacePool' )
        ( sign = 'I' option = 'EQ' low = 'Interfaces' )
        ( sign = 'I' option = 'EQ' low = 'LoopDbtab' )
        ( sign = 'I' option = 'EQ' low = 'MCall' )
        ( sign = 'I' option = 'EQ' low = 'MCallTableSelect' )
        ( sign = 'I' option = 'EQ' low = 'MacroCall' )
        ( sign = 'I' option = 'EQ' low = 'Message' )
        ( sign = 'I' option = 'EQ' low = 'MessageId' )
        ( sign = 'I' option = 'EQ' low = 'MessageInto' )
        ( sign = 'I' option = 'EQ' low = 'MessagesInto' )
        ( sign = 'I' option = 'EQ' low = 'MessagingChannels' )
        ( sign = 'I' option = 'EQ' low = 'MethodImpl' )
        ( sign = 'I' option = 'EQ' low = 'Methods' )
        ( sign = 'I' option = 'EQ' low = 'ModifyDbtab' )
        ( sign = 'I' option = 'EQ' low = 'MsgClass' )
        ( sign = 'I' option = 'EQ' low = 'OnExitCommand' )
        ( sign = 'I' option = 'EQ' low = 'QueryClass' )
        ( sign = 'I' option = 'EQ' low = 'ReadDbtab' )
        ( sign = 'I' option = 'EQ' low = 'RenameClass' )
        ( sign = 'I' option = 'EQ' low = 'Report' )
        ( sign = 'I' option = 'EQ' low = 'Return' )
        ( sign = 'I' option = 'EQ' low = 'Returncode' )
        ( sign = 'I' option = 'EQ' low = 'RfcTable' )
        ( sign = 'I' option = 'EQ' low = 'SetUserCommand' )
        ( sign = 'I' option = 'EQ' low = 'SimpleCase' )
        ( sign = 'I' option = 'EQ' low = 'Switch' )
        ( sign = 'I' option = 'EQ' low = 'SystemCall' )
        ( sign = 'I' option = 'EQ' low = 'SystemExit' )
        ( sign = 'I' option = 'EQ' low = 'Table' )
        ( sign = 'I' option = 'EQ' low = 'TableFunctionImplementation' )
        ( sign = 'I' option = 'EQ' low = 'TableNode' )
        ( sign = 'I' option = 'EQ' low = 'TableSelect' )
        ( sign = 'I' option = 'EQ' low = 'Tables' )
        ( sign = 'I' option = 'EQ' low = 'Times' )
        ( sign = 'I' option = 'EQ' low = 'ToClass' )
        ( sign = 'I' option = 'EQ' low = 'TraceTable' )
        ( sign = 'I' option = 'EQ' low = 'TypePool' )
        ( sign = 'I' option = 'EQ' low = 'TypePools' )
        ( sign = 'I' option = 'EQ' low = 'Types' )
        ( sign = 'I' option = 'EQ' low = 'UpdateDbtab' )
        ( sign = 'I' option = 'EQ' low = 'User' )
        ( sign = 'I' option = 'EQ' low = 'UserCommand' )
        ( sign = 'I' option = 'EQ' low = 'UsingMessage' )
        ( sign = 'I' option = 'EQ' low = 'VerificationMessage' )
        ( sign = 'I' option = 'EQ' low = 'When' )
        ( sign = 'I' option = 'EQ' low = 'Where' )
        ( sign = 'I' option = 'EQ' low = 'WhereClause' )
        ( sign = 'I' option = 'EQ' low = 'While' )
        ( sign = 'I' option = 'EQ' low = 'WithSelectionTable' )
        ( sign = 'I' option = 'EQ' low = 'uCall' )
        ( sign = 'I' option = 'EQ' low = 'EndOf' )
        ( sign = 'I' option = 'EQ' low = 'LoopDbtab' )
        ( sign = 'I' option = 'EQ' low = 'LoopItab' )
        ( sign = 'I' option = 'EQ' low = 'LoopScreen' )
        ( sign = 'I' option = 'EQ' low = 'SelectLoop' )
        ( sign = 'I' option = 'EQ' low = 'StepLoop' )
        ( sign = 'I' option = 'EQ' low = 'WithLoop' )
        ( sign = 'I' option = 'EQ' low = 'Perform' )
        ( sign = 'I' option = 'EQ' low = 'SelectionScreen' )
        ( sign = 'I' option = 'EQ' low = 'SelectLoop' )
        ( sign = 'I' option = 'EQ' low = 'SelScreen' )
        ( sign = 'I' option = 'EQ' low = 'SelScreenBlock' )
        ( sign = 'I' option = 'EQ' low = 'SelScreenTabBlock' )
      )
    ).

  ENDMETHOD.
ENDCLASS.
