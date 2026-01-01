CLASS zcl_llm_00_code_unit DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.
    TYPES: string_t TYPE zif_llm=>string_t.

    TYPES:
      BEGIN OF ts_next_token,
        index TYPE i,
        token TYPE stokesx,
      END OF ts_next_token .
    TYPES:
      BEGIN OF ts_statement_edges,
        start TYPE ts_next_token,
        end   TYPE ts_next_token,
      END OF ts_statement_edges .
    TYPES:
      BEGIN OF ts_coord,
        s_row TYPE i,
        s_col TYPE i,
        e_row TYPE i,
        e_col TYPE i,
      END OF ts_coord .
    TYPES:
      BEGIN OF ts_pre_cut,
        start       TYPE string,
        end         TYPE string,
        txt         TYPE string,
*        head              TYPE string_t,
*        cut               TYPE string_t,
*        tail              TYPE string_t,
        head_len    TYPE i,
        cut_len     TYPE i,
        tail_len    TYPE i,
        start_token TYPE i,
        end_token   TYPE i,
        coord       TYPE ts_coord,
        frame_coord TYPE ts_coord,
        frame_start TYPE string,
        frame_end   TYPE string,
        frame_txt   TYPE string,
      END OF ts_pre_cut .
    TYPES:
      tt_pre_cut TYPE STANDARD TABLE OF ts_pre_cut WITH KEY start end .
    TYPES:
      BEGIN OF ts_cut,
        head  TYPE string_t,
        cut   TYPE string_t,
        tail  TYPE string_t,
        coord TYPE ts_coord,
      END OF ts_cut .
    TYPES:
      ttr_string TYPE RANGE OF string .
    TYPES:
      ttr_token TYPE RANGE OF text50 .
    TYPES:
      ttr_name TYPE RANGE OF string .
    TYPES:
      ttr_index TYPE RANGE OF i .
    TYPES:
      BEGIN OF ts_scan_res,
        t_level     TYPE slevel_tab,
        t_statement TYPE sstmnt_tab,
        t_token     TYPE stokesx_tab,
        t_node      TYPE cl_abap_syntax_tree=>t_nodeinfotab,
        o_tree      TYPE REF TO cl_abap_syntax_tree,
      END OF ts_scan_res .
    TYPES:
      BEGIN OF ts_token_res,
        tr_name       TYPE ttr_name,
        tr_name_index TYPE ttr_index,
*       t_filter TYPE cl_abap_syntax_tree=>t_name_filter,
      END OF ts_token_res .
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

    CLASS-DATA gv_pad TYPE string .

    METHODS constructor
      IMPORTING
        !it_ TYPE string_t .
    CLASS-METHODS class_constructor .
    METHODS cut_src
      IMPORTING
        !is_coord  TYPE ts_coord
      RETURNING
        VALUE(rs_) TYPE ts_cut .
    METHODS get_all_pre_cuts_within_frame
      IMPORTING
        !iv_start       TYPE string
        !iv_end         TYPE string
        !iv_frame_start TYPE string
        !iv_frame_end   TYPE string
        !iv_incl_edges  TYPE sap_bool DEFAULT abap_false
        !iv_frame_txt   TYPE string
      RETURNING
        VALUE(rt_)      TYPE tt_pre_cut .
    METHODS get_all_pre_cuts
      IMPORTING
        !iv_start      TYPE string
        !iv_end        TYPE string
        !iv_incl_edges TYPE sap_bool DEFAULT abap_false
      RETURNING
        VALUE(rt_)     TYPE tt_pre_cut .
    METHODS cut
      IMPORTING
        !iv_start      TYPE string
        !iv_end        TYPE string
        !iv_from       TYPE i DEFAULT 1
        !iv_incl_edges TYPE sap_bool DEFAULT abap_false
      RETURNING
        VALUE(rs_)     TYPE ts_cut .
    CLASS-METHODS new_from_string
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_code_unit .
    CLASS-METHODS new
      IMPORTING
        !it_       TYPE string_t
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_code_unit .
    METHODS pre_cut
      IMPORTING
        !iv_start      TYPE string
        !iv_end        TYPE string
        !iv_from       TYPE i DEFAULT 1
        !iv_incl_edges TYPE sap_bool DEFAULT abap_false
      EXPORTING
        !es_           TYPE ts_pre_cut
      RETURNING
        VALUE(rv_)     TYPE sap_bool .
    METHODS cut_src_with_frame
      IMPORTING
        !is_coord       TYPE ts_coord
        !is_coord_frame TYPE ts_coord
      RETURNING
        VALUE(rs_)      TYPE ts_cut .
    CLASS-METHODS comment
      IMPORTING
        !iv_               TYPE string
        !iv_comment_prefix TYPE string DEFAULT `"~ `
      RETURNING
        VALUE(rv_)         TYPE string .
  PROTECTED SECTION.
private section.

  data MS_ type TS_SCAN_RES .
  data MT_ type STRING_T .
  data MV_SRC_LINES type I .

  methods COMPRESS
    importing
      !IT_ type STRING_T optional
    preferred parameter IT_
    returning
      value(RT_) type STRING_T .
  class-methods CUT_COUNT
    importing
      !ITR_TOKEN_TEXT type TTR_STRING optional
      !IT_ type STRING_T
      !IV_TOKEN_START type STRING
      !IV_TOKEN_END type STRING
    returning
      value(RV_) type I .
  methods FILTER
    importing
      !ITR_TOKEN_TEXT type TTR_STRING optional
      !IT_ type STRING_T
      !ITR_TOKEN type TTR_TOKEN
    returning
      value(RT_) type STRING_T .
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
  methods GET_CURRENT_TOKEN_PAIR
    importing
      !IV_ type I
    returning
      value(RS_) type TS_TOKEN_PAIR .
  methods GET_CURRENT_STATEMENT
    importing
      !IV_ type I
    returning
      value(RS_) type SSTMNT .
  methods STATEMENT_TO_STRING
    importing
      !IS_ type SSTMNT
    returning
      value(RV_) type STRING .
  methods STATEMENT_TO_STRING_WITH_TERM
    importing
      !IS_ type SSTMNT
    returning
      value(RT_) type STRING_T .
  methods NEXT_TOKEN
    importing
      !IV_ type STRING
      !IV_FROM type I default 1
      !IV_DEPTH type I default 9999
    returning
      value(RS_) type TS_NEXT_TOKEN .
  methods NEXT_STATEMENT
    importing
      !IV_ type STRING
      !IV_FROM type I default 1     "from token
      !IV_DEPTH type I default 9999
    returning
      value(RS_) type SSTMNT .
  methods NEXT_STATEMENT_EDGES
    importing
      !IV_ type STRING
      !IV_FROM type I default 1     "from token
      !IV_DEPTH type I default 9999
    returning
      value(RS_) type TS_STATEMENT_EDGES .
  methods AFTER_STATEMENT
    importing
      !IV_ type I
    returning
      value(RS_) type TS_NEXT_TOKEN .
  methods BEFORE_STATEMENT
    importing
      !IV_ type I
    returning
      value(RS_) type TS_NEXT_TOKEN .
ENDCLASS.



CLASS ZCL_LLM_00_CODE_UNIT IMPLEMENTATION.


  METHOD after_statement.
    DATA(lr_) = REF #( ms_-t_token[ iv_ + 1 ] OPTIONAL ).
    IF lr_ IS NOT BOUND.
      RETURN.
    ENDIF.
    rs_-index = iv_ + 1.
    rs_-token = lr_->*.
  ENDMETHOD.


  METHOD before_statement.

    DATA(lr_) = REF #( ms_-t_token[ iv_ - 1 ] OPTIONAL ).
    IF lr_ IS NOT BOUND.
      lr_ = REF #( ms_-t_token[ iv_ ] OPTIONAL ).
      IF lr_ IS NOT BOUND.
        RETURN.
      ENDIF.
      rs_-index = iv_ .
      rs_-token = lr_->*.
      RETURN.
    ENDIF.
    rs_-index = iv_ - 1.
    rs_-token = lr_->*.
  ENDMETHOD.


  METHOD class_constructor.
    gv_pad = `    `. "len 4
    DO 8 TIMES.
      gv_pad = gv_pad && gv_pad.
    ENDDO.
  ENDMETHOD.


  METHOD comment.

    DATA(lt_) = zcl_llm=>string_to_tab( iv_ ).
    LOOP AT lt_ REFERENCE INTO DATA(lr_).
      DATA(lv_) = condense( lr_->* ).
      IF lv_ IS INITIAL.
        CONTINUE.
      ENDIF.
      IF lv_+0(1) = '"' OR lv_+0(1) = '*'.
        CONTINUE. "already a comment
      ENDIF.
      lr_->* = iv_comment_prefix && lr_->*. "comment line
    ENDLOOP.

    rv_ = zcl_llm=>tab_to_string( lt_ ).

  ENDMETHOD.


  METHOD compress.
    LOOP AT ms_-t_statement REFERENCE INTO DATA(lr_statement).
      APPEND statement_to_string( lr_statement->* ) TO rt_.
      "APPEND LINES OF statement_to_string_with_term( is_ = lr_statement->* it_token = ls_-t_token ) TO rt_.
    ENDLOOP.
  ENDMETHOD.


  METHOD constructor.
    mt_ = it_.
    mv_src_lines = lines( mt_ ).

    ms_ = scan( mt_ ).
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

    DATA:ls_pre_cut TYPE ts_pre_cut.
    IF pre_cut(
      EXPORTING
        iv_start      = iv_start
        iv_end        = iv_end
        iv_from       = iv_from
        iv_incl_edges = iv_incl_edges
      IMPORTING
        es_           = ls_pre_cut
    ) NE abap_true.
      RETURN.
    ENDIF.

    rs_ = me->cut_src( ls_pre_cut-coord ).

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
*    rs_ = CORRESPONDING #( zcl_llm_00_src=>cut_src(
*      mt_      = mt_
*      is_coord = is_coord
*    ) ).
    "~ Initial method description: Splits the source code into head, cut, and tail segments based on provided coordinates.
    "  Cut the source code into three parts: head, cut, and tail based on the coordinates
    "~ This method is designed to segment source code into three parts (head, cut, tail) based on specified coordinates,
    "~ facilitating operations like extraction or modification within these segments.
    "~ Inputs include the source code as a table and coordinates for segmentation; outputs are the segmented parts of the code.
    "~ The method ensures that segmentation respects the logical structure of the code by adjusting boundaries to valid positions,
    "~ avoiding partial line cuts.

*   rs_-head = mt_.

    DATA(ls_coord) = is_coord. " local copy to adjust
    DATA(lv_rows)  = lines( mt_ ).                          "~ Determines the total number of rows in the input table to guide further processing.
    DATA(lv_first_row) = mt_[ 1 ].
    DATA(lv_last_row)  = mt_[ lv_rows ].

    IF ls_coord-s_row < 1.
      RETURN.
    ENDIF.

    IF ls_coord-e_row < 1.
      RETURN.
    ENDIF.

    IF ls_coord-s_row > lv_rows.
      RETURN.
    ENDIF.
    IF ls_coord-e_row > lv_rows.
      ls_coord-e_row = lv_rows.
      ls_coord-e_col = strlen( lv_last_row ).
    ENDIF.
*--------------------------------------------------------------------*
    IF ls_coord-s_col < 0.
      ls_coord-s_col = 0.
    ENDIF.

    IF ls_coord-e_row > lv_rows.
      ls_coord-e_row = lv_rows.
    ENDIF.

    DATA(lv_first_cut_row) = mt_[ ls_coord-s_row ].
    DATA(lv_last_cut_row)  = mt_[ ls_coord-e_row ].

    IF ls_coord-s_col > strlen( lv_first_cut_row ).
      ls_coord-s_col = 0.
      ADD 1 TO ls_coord-s_row.
      IF ls_coord-s_row > ls_coord-e_row.
        RETURN.
      ENDIF.
    ENDIF.

*--------------------------------------------------------------------*
    IF ls_coord-e_col > strlen( lv_last_cut_row ).
      ls_coord-e_col = strlen( lv_last_cut_row ).
    ENDIF.
*--------------------------------------------------------------------*
    CLEAR  rs_-head.
    APPEND LINES OF mt_ FROM 1              TO ls_coord-s_row TO rs_-head.
    APPEND LINES OF mt_ FROM ls_coord-s_row TO ls_coord-e_row TO rs_-cut.
    APPEND LINES OF mt_ FROM ls_coord-e_row TO lv_rows        TO rs_-tail.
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


  METHOD cut_src_with_frame.
*  data(ls_frame) = cut_src( is_coord_frame ).

*    IF is_coord-s_row < is_coord_frame-s_row.
*      RETURN.
*    ENDIF.
*    IF is_coord-e_row > is_coord_frame-e_row.
*      RETURN.
*    ENDIF.
*
*    DATA(ls_coord) = is_coord.
*
*    ls_coord-s_row = is_coord-s_row - is_coord_frame-s_row.
*    ls_coord-e_row = is_coord-e_row - is_coord_frame-s_row.

    rs_ = me->cut_src( is_coord ).

    IF is_coord_frame IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
*   DATA(ls_frame) = me->cut_src( is_coord_frame ).
    DATA(ls_cut)   = me->cut_src( is_coord ).
    IF ls_cut IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_head_end) = is_coord_frame-s_row - 1.
    IF lv_head_end < 1.
      RETURN.
    ENDIF.

    DELETE rs_-head FROM 1 TO is_coord_frame-s_row - 1.

    DATA(lv_tail_diff) = is_coord_frame-e_row - is_coord-e_row - 1.
    DATA(lv_lines_tail) = lines( rs_-tail ).
    DATA(lv_tail_frame_start) = lv_lines_tail - lv_tail_diff.
    IF lv_tail_frame_start < 1.
      RETURN.
    ENDIF.

    DELETE rs_-tail FROM lv_tail_frame_start.


  ENDMETHOD.


  METHOD filter.
    DATA(ls_all) = convert_token_to_index( itr_ = itr_token io_tree = ms_-o_tree ).

    LOOP AT ms_-t_node REFERENCE INTO DATA(lr_node) WHERE name_index IN ls_all-tr_name_index.
      DATA(lv_node_name) = cl_abap_syntax_tree=>g_astnames[ lr_node->name_index ]-name.
      DATA(lv_tabix)     = sy-tabix.
      DATA(ls_token)     = get_current_token_pair( lv_tabix ).
      DATA(ls_statement) = get_current_statement(  ls_token-head_idx ).
      IF ls_token-tail-str IN itr_token_text.
        APPEND statement_to_string( ls_statement ) TO rt_.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_all_pre_cuts.

    DATA: ls_ LIKE LINE OF rt_.
    DATA(lv_current) = 1.
    WHILE pre_cut(
            EXPORTING
              iv_start      = iv_start " Opening TOKEN (KeyWord)
              iv_end        = iv_end   " Ending TOKEN (can be the same)
              iv_from       = lv_current
              iv_incl_edges = iv_incl_edges
            IMPORTING
              es_      = ls_
          ) = abap_true.
      lv_current = ls_-end_token.
      APPEND ls_ TO rt_.
    ENDWHILE.

  ENDMETHOD.


  METHOD get_all_pre_cuts_within_frame.

    DATA: ls_ LIKE LINE OF rt_.
    DATA(lv_current) = 1.
    WHILE pre_cut(
            EXPORTING
              iv_start      = iv_start " Opening TOKEN (KeyWord)
              iv_end        = iv_end   " Ending TOKEN (can be the same)
              iv_from       = lv_current
              iv_incl_edges = iv_incl_edges
            IMPORTING
              es_      = ls_
          ) = abap_true.
      lv_current = ls_-end_token.
      ls_-frame_start = iv_frame_start.
      ls_-frame_end   = iv_frame_end.
      ls_-frame_txt   = iv_frame_txt.
      APPEND ls_ TO rt_.
    ENDWHILE.
*--------------------------------------------------------------------*
*
*    DATA:ls_frame TYPE ts_pre_cut.
*    IF me->pre_cut(
*        EXPORTING iv_start = iv_frame_start iv_end   = iv_frame_end
*        IMPORTING es_      = ls_frame
*      ) NE abap_true.
*      RETURN.
*    ENDIF.
*
*    DATA: ls_ LIKE LINE OF rt_.
*    DATA(lv_current) = ls_frame-start_token.
*    WHILE pre_cut(
*            EXPORTING
*              iv_start = iv_start " Opening TOKEN (KeyWord)
*              iv_end   = iv_end   " Ending TOKEN (can be the same)
*              iv_from  = lv_current
*            IMPORTING
*              es_      = ls_
*          ) = abap_true.
*      IF ls_-end_token > ls_frame-end_token.
*        RETURN.
*      ENDIF.
*      lv_current = ls_-end_token.
*      ls_-frame_coord = ls_frame-coord.
*      ls_-frame_start = iv_frame_start.
*      ls_-frame_end   = iv_frame_end.
*      APPEND ls_ TO rt_.
*    ENDWHILE.

  ENDMETHOD.


  METHOD get_current_statement.
    LOOP AT ms_-t_statement INTO rs_ WHERE from <= iv_ AND to >= iv_.
      RETURN.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_current_token_pair.
    DATA(lv_lines) = lines( ms_-t_node ).
    LOOP AT ms_-t_node FROM iv_ TO lv_lines REFERENCE INTO DATA(lr_node).
      IF rs_-head IS INITIAL.
        rs_-head = VALUE #( ms_-t_token[ lr_node->token_index ] OPTIONAL ).
        rs_-head_idx = lr_node->token_index.
      ENDIF.
      IF lr_node->token_index = 0.
        CONTINUE.
      ENDIF.
      rs_-tail = VALUE #( ms_-t_token[ lr_node->token_index ] OPTIONAL ).
      rs_-tail_idx = lr_node->token_index.
      RETURN.
    ENDLOOP.
  ENDMETHOD.


  METHOD new.
    ro_ = NEW zcl_llm_00_code_unit( it_ ).
  ENDMETHOD.


  METHOD new_from_string.
    ro_ = NEW zcl_llm_00_code_unit( zcl_llm=>string_to_tab( iv_ ) ).
  ENDMETHOD.


  METHOD next_statement.

    DATA(ls_token) = me->next_token(
      iv_      = iv_
      iv_from  = iv_from
      iv_depth = iv_depth
    ).

    IF ls_token-index IS INITIAL.
      RETURN. "token not found
    ENDIF.

    rs_ = get_current_statement( ls_token-index ).

  ENDMETHOD.


  METHOD next_statement_edges.
    DATA(ls_) = next_statement(
                  iv_      = iv_
                  iv_from  = iv_from
                  iv_depth = iv_depth
                ).
    IF ls_ IS INITIAL.
      RETURN.
    ENDIF.
    rs_-start-index = ls_-from.
    rs_-start-token = ms_-t_token[ ls_-from ].
    rs_-end-index = ls_-to.
    rs_-end-token = ms_-t_token[ ls_-to ].
  ENDMETHOD.


  METHOD next_token.
    LOOP AT ms_-t_token REFERENCE INTO DATA(lr_token) FROM iv_from WHERE str = iv_.
      "data(lr_node) = ref #( ms_-t_node[ token_index = sy-tabix ] OPTIONAL ).
      DATA(lv_tabix) = sy-tabix.
      IF line_exists( ms_-t_node[ token_index = lv_tabix ] ).
        CONTINUE.
      ENDIF.

      LOOP AT ms_-t_node REFERENCE INTO DATA(lr_node) WHERE token_index > lv_tabix.
        DATA(lv_depth) = lr_node->depth.
        EXIT.
      ENDLOOP.

      IF lv_depth > iv_depth.
        CONTINUE.
      ENDIF.
*--------------------------------------------------------------------*
      rs_-index = lv_tabix.
      rs_-token = lr_token->*.
      RETURN.
    ENDLOOP.
  ENDMETHOD.


  METHOD pre_cut.
    DATA: ls_ LIKE es_.
    DATA(ls_coord) = VALUE ts_coord( ).

    DATA(ls_start_edges) = next_statement_edges(
      iv_     = iv_start
      iv_from = iv_from
    ).

    IF ls_start_edges IS INITIAL.
      RETURN. "statement not found
    ENDIF.

    LOOP AT ms_-t_node REFERENCE INTO DATA(lr_node) WHERE token_index > ls_start_edges-start-index.
      DATA(lv_depth) = lr_node->depth.
      EXIT.
    ENDLOOP.

    ls_-txt = VALUE #( ms_-t_token[ ls_start_edges-start-index + 1 ]-str OPTIONAL ).

    IF iv_start = iv_end.
      DATA(lv_incl_edges) = abap_true.
      DATA(ls_end_edges)  = ls_start_edges.
      ls_coord-s_row = ls_start_edges-start-token-row.
      ls_coord-s_col = ls_start_edges-start-token-col.
      DATA(ls_last) =  after_statement( ls_end_edges-end-index ).
      IF ls_last IS NOT INITIAL.
        ls_coord-e_row = ls_last-token-row." ls_end_edges-end-token-row.
        ls_coord-e_col = ls_last-token-col."ls_end_edges-end-token-col.
      ELSE.
        ls_coord-e_row = ls_end_edges-end-token-row.
        ls_coord-e_col = ls_end_edges-end-token-col.
      ENDIF.
      DATA(lv_start_token) = ls_start_edges-start-index.
      DATA(lv_end_token)   = ls_end_edges-end-index.
*--------------------------------------------------------------------*
      ls_-coord    = ls_coord.
      ls_-start    = iv_start.
      ls_-end      = iv_end.
      ls_-head_len = ls_coord-s_row                     ."lines( ls_-head[] ).
      ls_-cut_len  = ls_coord-e_row - ls_coord-s_row + 1."lines( ls_-cut[]  ).
      ls_-tail_len = mv_src_lines   - ls_coord-e_row + 1."lines( ls_-tail[] ).
      ls_-start_token = lv_start_token.
      ls_-end_token   = lv_end_token.
      IF es_ IS REQUESTED.
        es_ = ls_.
      ENDIF.
      rv_ = abap_true.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    lv_incl_edges = iv_incl_edges.
    ls_start_edges-end = after_statement( ls_start_edges-end-index ).

    ls_end_edges = next_statement_edges(
      iv_      = iv_end
      iv_from  = ls_start_edges-end-index
      iv_depth = lv_depth
    ).
*   ls_end_edges-start = before_statement( ls_end_edges-start-index ).

    IF ls_end_edges IS INITIAL.
      RETURN. "statement not found
    ENDIF.

*--------------------------------------------------------------------*
    IF lv_incl_edges = abap_true.
      ls_coord-s_row = ls_start_edges-start-token-row.
      ls_coord-s_col = ls_start_edges-start-token-col.
      DATA(ls_last_s)     = get_current_statement( ls_end_edges-end-index + 1 ).
      IF ls_last_s IS NOT INITIAL.
        DATA(ls_last_token) = ms_-t_token[ ls_last_s-from ].
        ls_coord-e_row = ls_last_token-row. "ls_last-token-row." ls_end_edges-end-token-row.
        ls_coord-e_col = ls_last_token-col. "ls_last-token-col."ls_end_edges-end-token-col.
      ELSE.
        ls_coord-e_row = ls_end_edges-end-token-row.
        ls_coord-e_col = ls_end_edges-end-token-col.
      ENDIF.
      lv_start_token = ls_start_edges-start-index.
      lv_end_token   = ls_end_edges-end-index.
    ELSE.
      ls_coord-s_row = ls_start_edges-end-token-row.
      ls_coord-s_col = ls_start_edges-end-token-col.
      ls_coord-e_row = ls_end_edges-start-token-row.
      ls_coord-e_col = ls_end_edges-start-token-col.
      lv_start_token = ls_start_edges-end-index.
      lv_end_token   = ls_end_edges-start-index.
    ENDIF.
*--------------------------------------------------------------------*
    ls_-coord    = ls_coord.
    ls_-start    = iv_start.
    ls_-end      = iv_end.
    ls_-head_len = ls_coord-s_row                     ."lines( ls_-head[] ).
    ls_-cut_len  = ls_coord-e_row - ls_coord-s_row + 1."lines( ls_-cut[]  ).
    ls_-tail_len = mv_src_lines   - ls_coord-e_row + 1."lines( ls_-tail[] ).
    ls_-start_token = lv_start_token.
    ls_-end_token   = lv_end_token.

    IF es_ IS REQUESTED.
      es_ = ls_.
    ENDIF.
    rv_ = abap_true.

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


  METHOD statement_to_string.
    LOOP AT ms_-t_token REFERENCE INTO DATA(lr_token) FROM is_-from TO is_-to.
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
      DATA(ls_token) = ms_-t_token[ is_-from ].
      lv_pad = substring( val = gv_pad len = ls_-coloncol ).
    ENDIF.

    DATA: lv_ TYPE string.
    LOOP AT ms_-t_token REFERENCE INTO DATA(lr_token) FROM ls_-from TO ls_-to.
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
ENDCLASS.
