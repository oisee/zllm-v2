class ZCL_LLM_00_ES definition
  public
  final
  create public .

public section.

  types TY_E type ZCL_LLM_00_CGI=>TS_E-FROM .
  types TT_EDGE type ZCL_LLM_00_CGI=>TT_E .
  types TTR_EDGE type ZCL_LLM_00_CGI=>TTR_E .

  class-methods NEW
    importing
      !IT_ type TT_EDGE optional
    returning
      value(RO_) type ref to ZCL_LLM_00_ES .
  methods LEAF
    importing
      !IT_ type TT_EDGE
    returning
      value(RTR_) type TTR_EDGE .
  methods NODE
    importing
      !IT_ type TT_EDGE
    returning
      value(RTR_) type TTR_EDGE .
  methods TRIM
    importing
      !IT_ type TT_EDGE
      !IV_NO_REC type SAP_BOOL default 'X'
    returning
      value(RT_) type TT_EDGE .
  methods TRIM_PROTECTING
    importing
      !IT_ type TT_EDGE
      !ITR_ type TTR_EDGE
      !IV_NO_REC type SAP_BOOL default 'X'
    returning
      value(RT_) type TT_EDGE .
  methods SUPERTRIM_PROTECTING
    importing
      !IT_ type TT_EDGE
      !ITR_ type TTR_EDGE
      !IV_NO_REC type SAP_BOOL default 'X'
    returning
      value(RT_) type TT_EDGE .
  methods NO_RECURSION
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods ROOT
    importing
      !IT_ type TT_EDGE
    returning
      value(RTR_) type TTR_EDGE .
  class-methods RANGE_FROM
    importing
      !IT_ type TT_EDGE
    returning
      value(RTR_) type TTR_EDGE .
  class-methods RANGE_TO
    importing
      !IT_ type TT_EDGE
    returning
      value(RTR_) type TTR_EDGE .
  class-methods COMPRESS
    importing
      !ITR_ type TTR_EDGE
    returning
      value(RTR_) type TTR_EDGE .
  methods NEXT
    importing
      !IT_ type TT_EDGE
    returning
      value(RT_) type TT_EDGE .
  methods FOLD
    importing
      !IT_ type TT_EDGE
      !ITR_ type TTR_EDGE
      !IV_ type TY_E
    changing
      !CT_ type TT_EDGE
    returning
      value(RT_) type TT_EDGE .
  class-methods SUPERFOLD_PROTECTING
    importing
      !ITR_ type TTR_EDGE
      !IT_ type TT_EDGE
      !IV_ type TY_E
    returning
      value(RT_) type TT_EDGE .
  class-methods EXCLUDE_ALL_GUID
    returning
      value(RTR_) type TTR_EDGE .
  PROTECTED SECTION.
private section.

  data MT_ type TT_EDGE .
  data MTR_PROCESSED_PROTECTED type TTR_EDGE .

  methods _FOLD_PROTECTING_BAK
    importing
      !ITR_ type TTR_EDGE
      !IV_ type TY_E
      !IT_ type TT_EDGE
      !IT_ALL type TT_EDGE optional
    returning
      value(RT_) type TT_EDGE .
  methods FOLD_PROTECTING
    importing
      !ITR_ type TTR_EDGE
      !IV_ type TY_E
      !IT_ type TT_EDGE
      !IT_ALL type TT_EDGE optional
    returning
      value(RT_) type TT_EDGE .
ENDCLASS.



CLASS ZCL_LLM_00_ES IMPLEMENTATION.


  METHOD compress.
    rtr_ = itr_.
    SORT rtr_.
    DELETE ADJACENT DUPLICATES FROM rtr_.
    IF rtr_ IS INITIAL.
*     corresponding #( zcl_col_000_tvarvc=>get_exclude_all( ) ).
      rtr_ = exclude_all_guid( ).
    ENDIF.
  ENDMETHOD.


  METHOD exclude_all_guid.
*    rtr_ = VALUE #(
*      ( sign = 'E' option = 'CP' low = '*' )
*    ).
  ENDMETHOD.


  METHOD fold.
    DATA(ltr_node) = node( it_ ).
    LOOP AT ct_ REFERENCE INTO DATA(lr_) WHERE to IN itr_ AND from IN ltr_node AND from NOT IN itr_.
      APPEND VALUE #(
        from = iv_
        to  = lr_->to
      ) TO rt_.
      CLEAR lr_->to.
    ENDLOOP.
  ENDMETHOD.


  METHOD fold_protecting.
    IF it_all IS SUPPLIED.
      mt_ = it_all.
    ENDIF.
    IF mt_ IS INITIAL.
      RETURN.
    ENDIF.
    IF it_ IS INITIAL.
      RETURN.
    ENDIF.
    rt_ = mt_.
*--------------------------------------------------------------------*
    DATA(ltr_leaf) = leaf( it_ ).
    DATA(ltr_node) = node( it_ ).
    IF ltr_node IS INITIAL OR
       ltr_node = exclude_all_guid( ).
      RETURN.
    ENDIF.
    DELETE ltr_node WHERE low NE iv_.
    DATA(lt_root) = it_.
    DELETE lt_root WHERE from NOT IN ltr_node.
    IF lt_root IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_next) = next( lt_root ).
    DATA(lt_shortcut) = me->fold(
      EXPORTING
        it_  = lt_next
        itr_ = itr_
        iv_  = iv_
      CHANGING
        ct_  = mt_
    ).
    APPEND LINES OF lt_shortcut TO mt_.

    DELETE lt_next WHERE from IN itr_ AND from NE iv_.

    IF lt_next IS INITIAL.
      RETURN.
    ENDIF.
    fold_protecting(
      EXPORTING
        itr_   = itr_
        iv_    = iv_     " root to start
        it_    = lt_next " input list
    ).
*--------------------------------------------------------------------*
* everything is fold for iv_.
* iterate through others:
    APPEND VALUE #(
      sign = 'I'
      option = 'EQ'
      low = iv_
    ) TO mtr_processed_protected.
    DATA(lt_rest) = mt_.
    DELETE lt_rest WHERE from IN mtr_processed_protected.
    DELETE lt_rest WHERE from NOT IN itr_.
    DATA(ltr_node_rest) = node( lt_rest ).
    LOOP AT lt_rest REFERENCE INTO DATA(lr_rest) WHERE from IN ltr_node_rest.
      fold_protecting(
        EXPORTING
          itr_   = itr_
          iv_    = lr_rest->from  " root to start
          it_    = lt_rest
      ).
      APPEND VALUE #(
        sign = 'I'
        option = 'EQ'
        low = lr_rest->from
      ) TO mtr_processed_protected.
      mtr_processed_protected = compress( mtr_processed_protected ).
    ENDLOOP.
*--------------------------------------------------------------------*
*   trim nodes from empty "TO"
*--------------------------------------------------------------------*
    rt_ = mt_.
  ENDMETHOD.


  METHOD leaf.
    rtr_ = VALUE ttr_edge( FOR ls_ IN it_ WHERE ( to IS INITIAL )
      ( sign = 'I' option = 'EQ' low = ls_-from )
    ).
    DATA(ltr_node) = node( it_ ).
    DATA(ltr_to)   = range_to( it_ ).

    APPEND LINES OF ltr_to TO rtr_.
    DELETE rtr_ WHERE low IN ltr_node.

    rtr_ = compress( rtr_ ).

  ENDMETHOD.


  METHOD new.
    ro_ = NEW zcl_llm_00_es( ).
    ro_->mt_ = it_.
  ENDMETHOD.


  METHOD next.
    DATA(ltr_to) = range_to( it_ ).
    LOOP AT mt_ REFERENCE INTO DATA(lr_) WHERE from IN ltr_to.
      APPEND lr_->* TO rt_.
    ENDLOOP.
  ENDMETHOD.


  METHOD node.
    rtr_ = VALUE ttr_edge( FOR ls_ IN it_ WHERE ( to IS NOT INITIAL )
      ( sign = 'I' option = 'EQ' low = ls_-from )
    ).
    rtr_ = compress( rtr_ ).

  ENDMETHOD.


  METHOD no_recursion.
    LOOP AT it_ REFERENCE INTO DATA(lr_).
      IF lr_->from NE lr_->to.
        APPEND lr_->* TO rt_.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD range_from.
    rtr_ = VALUE ttr_edge( FOR ls_ IN it_ WHERE ( from IS NOT INITIAL )
      ( sign = 'I' option = 'EQ' low = ls_-from )
    ).

    SORT rtr_ BY low.
    DELETE ADJACENT DUPLICATES FROM rtr_ COMPARING low.
  ENDMETHOD.


  METHOD range_to.
    rtr_ = VALUE ttr_edge( FOR ls_ IN it_ WHERE ( to IS NOT INITIAL )
      ( sign = 'I' option = 'EQ' low = ls_-to )
    ).

    SORT rtr_ BY low.
    DELETE ADJACENT DUPLICATES FROM rtr_ COMPARING low.
  ENDMETHOD.


  METHOD root.
*   rtr_ = range_from( it_ ).
    rtr_ = node( it_ ).
    DATA(ltr_to) = range_to( it_ ).
    DELETE rtr_ WHERE low IN ltr_to. "delete all entries that have incoming calls

    rtr_ = compress( rtr_ ).
  ENDMETHOD.


  METHOD superfold_protecting.
    IF it_ IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lo_) = new( ).
    rt_ = it_.
    rt_ = lo_->fold_protecting(
      itr_   = itr_
      iv_    = iv_
      it_    = it_
      it_all = rt_
    ).

    rt_ = lo_->supertrim_protecting(
      it_       = rt_
      itr_      = itr_
      iv_no_rec = ' '
    ).

  ENDMETHOD.


  METHOD supertrim_protecting.
    rt_ = it_.
    DATA(lv_lines_trimmed) = 0.
    DATA(lv_lines) = lines( rt_ ).

    WHILE lv_lines_trimmed < lv_lines.
      lv_lines = lines( rt_ ).
      rt_ = me->trim_protecting(
              it_       = rt_
              itr_      = itr_
              iv_no_rec = iv_no_rec
      ).
      lv_lines_trimmed = lines( rt_ ).
    ENDWHILE.

  ENDMETHOD.


  METHOD trim.
    IF iv_no_rec = abap_true.
      rt_ = no_recursion( it_ ).
    ELSE.
      rt_ = it_.
    ENDIF.
    DATA(ltr_leaf) = leaf( rt_ ).
    DATA(ltr_node) = node( rt_ ).
*--------------------------------------------------------------------*
*   trim nodes from empty "TO"
    DELETE rt_ WHERE
      from IN ltr_node  AND
      to IS INITIAL.
*--------------------------------------------------------------------*
    DELETE rt_ WHERE
      from IN ltr_leaf AND
      to IS INITIAL.
*--------------------------------------------------------------------*
    LOOP AT rt_ REFERENCE INTO DATA(lr_) WHERE to IN ltr_leaf.
      CLEAR lr_->to.
    ENDLOOP.
*--------------------------------------------------------------------*
*   trim nodes from empty "TO"
    DATA(ltr_node_new) = node( rt_ ).
    DELETE rt_ WHERE
      from IN ltr_node_new   AND
      to IS INITIAL.

    SORT rt_ BY from to.
    DELETE ADJACENT DUPLICATES FROM rt_ COMPARING from to.

  ENDMETHOD.


  METHOD trim_protecting.
    IF iv_no_rec = abap_true.
      rt_ = no_recursion( it_ ).
    ELSE.
      rt_ = it_.
    ENDIF.
    DATA(ltr_leaf) = leaf( rt_ ).
    DATA(ltr_node) = node( rt_ ).
*--------------------------------------------------------------------*
*   trim nodes from empty "TO"
    DELETE rt_ WHERE
      from IN ltr_node  AND
      to IS INITIAL     AND from NOT IN itr_.
*--------------------------------------------------------------------*
    DELETE rt_ WHERE
      from IN ltr_leaf AND
      to IS INITIAL    AND from NOT IN itr_.
*--------------------------------------------------------------------*
    LOOP AT rt_ REFERENCE INTO DATA(lr_) WHERE to IN ltr_leaf AND to NOT IN itr_.
      CLEAR lr_->to.
    ENDLOOP.
*--------------------------------------------------------------------*
*   trim nodes from empty "TO"
    DATA(ltr_node_new) = node( rt_ ).
    DELETE rt_ WHERE
      from IN ltr_node_new   AND
      to IS INITIAL          AND from NOT IN itr_.

    SORT rt_ BY from to.
    DELETE ADJACENT DUPLICATES FROM rt_ COMPARING from to.

  ENDMETHOD.


  METHOD _fold_protecting_bak.
    IF it_all IS SUPPLIED.
      mt_ = it_all.
    ENDIF.
    IF mt_ IS INITIAL.
      RETURN.
    ENDIF.
    IF it_ IS INITIAL.
      RETURN.
    ENDIF.
    rt_ = mt_.
*--------------------------------------------------------------------*
    DATA(ltr_leaf) = leaf( it_ ).
    DATA(ltr_node) = node( it_ ).
*    DELETE ltr_node WHERE low NE iv_.
    IF ltr_node IS INITIAL.
      RETURN.
    ENDIF.
*--------------------------------------------------------------------*
    DATA(ltr_to) = range_to( it_ ).
    DELETE ltr_to WHERE low NOT IN itr_.
    IF ltr_to IS NOT INITIAL. "we found some node to shortcut!
      DATA: lt_shortcut LIKE mt_.
      LOOP AT mt_ REFERENCE INTO DATA(lr_) WHERE to IN ltr_to AND from IN ltr_node.
*        CLEAR lr_->to.
        APPEND VALUE #(
          from = iv_
          to  = lr_->to
        ) TO lt_shortcut. "add shortcut
        "@todo add path
        CLEAR lr_->to."
      ENDLOOP.
      APPEND LINES OF lt_shortcut TO mt_.
    ENDIF.

    DATA:lt_ LIKE it_.
    LOOP AT it_ REFERENCE INTO lr_ WHERE to IS NOT INITIAL.
      APPEND VALUE #(
        from = lr_->to
      ) TO lt_.
    ENDLOOP.
    SORT lt_ BY from.
    DELETE ADJACENT DUPLICATES FROM lt_ COMPARING from.
    IF lt_ IS INITIAL.
      RETURN.
    ENDIF.
    fold_protecting(
      EXPORTING
        itr_   = itr_
        iv_    = iv_    " root to start
        it_    = lt_    " input list
    ).
*--------------------------------------------------------------------*
* everything is fold for iv_.
* iterate through others:
*    DATA(lt_rest) = mt_.
*    DELETE lt_rest WHERE from = iv_.
*    DELETE lt_rest WHERE from NOT IN itr_.
*    LOOP AT lt_rest REFERENCE INTO DATA(lr_rest) WHERE from IN ltr_node.
*      fold_protecting(
*        EXPORTING
*          itr_   = itr_
*          iv_    = lr_rest->from  " root to start
*          it_    = lt_rest
*      ).
*    ENDLOOP.
*--------------------------------------------------------------------*
*   trim nodes from empty "TO"
*--------------------------------------------------------------------*
    rt_ = mt_.
  ENDMETHOD.
ENDCLASS.
