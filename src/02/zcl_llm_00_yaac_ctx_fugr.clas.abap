class ZCL_LLM_00_YAAC_CTX_FUGR definition
  public
  final
  create private .

public section.

  types STRING_T type ZIF_LLM_00_TYPES=>STRING_T .
  types:
    tt_incl TYPE STANDARD TABLE OF syrepid WITH DEFAULT KEY .

  class-methods GET_CALL
    importing
      !IV_ type PROGNAME
    returning
      value(RT_) type STRING_T .
  methods GET_DEP_DEEP_LIST
    importing
      !IV_ type EU_LNAME default 'zcl_llm_00_yaac_ctx_fugr\ME:GET_DOC'
    returning
      value(RT_) type TT_INCL .
  class-methods GET_NODE_DEEP
    importing
      !IV_ type STRING default 'FKK_SAMPLE_1911'
    returning
      value(RS_) type ZLLM_00_NODE .
  class-methods GET_SRC
    importing
      !IV_ type TLIBG-AREA default 'ZCOL_003'
    exporting
      !EV_DESC type STRING
    returning
      value(RT_) type STRING_T .
  class-methods GET_SRC_DEEP
    importing
      !IV_ type EU_LNAME default 'zcl_llm_00_yaac_ctx_fugr\ME:GET_DOC'
    returning
      value(RT_) type STRING_T .
  class-methods GET_SRC_DEEP_LOCAL
    importing
      !IV_ type EU_LNAME default 'zcl_llm_00_yaac_ctx_fugr\ME:GET_DOC'
    returning
      value(RT_) type STRING_T .
  class-methods GET_DOC
    importing
      !IV_ type SEOCLSKEY-CLSNAME
    returning
      value(RV_) type STRING .
  methods SCAN_FOR_EXT_DAT_DEPS .
  class-methods NEW
    importing
      !IS_ type ZCL_LLM_00_YAAC_CTX=>TS_CTX_TYPE
      !IV_MAIN type SYREPID
      !IV_INCL type SYREPID
    returning
      value(RO_) type ref to ZCL_LLM_00_YAAC_CTX_FUGR .
  methods SCAN_FOR_CALLGRAPH
    importing
      !IT_ type STRING_T
    returning
      value(RT_) type WBCROSSGTT .
  class-methods GET_SRC_FM
    importing
      !IV_ type STRING default 'ZCOL_130_FQE_1911'
    exporting
      !EV_DESC type STRING
      !ET_CALL type STRING_T
    returning
      value(RT_) type STRING_T .
  class-methods FM_TO_INCLUDE
    importing
      !IV_ type STRING
    exporting
      !EV_PNAME type PROGNAME
    returning
      value(RV_) type PROGNAME .
  class-methods GET_FM_CALLGRAPH
    importing
      !IV_ type STRING
    returning
      value(RT_) type STRING_T .
  class-methods GET_FM_CALLGRAPH_T
    importing
      !IT_ type STRING_T
    returning
      value(RT_) type STRING_T .
  PROTECTED SECTION.
  PRIVATE SECTION.

    DATA ms_ TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type .
    DATA mv_main TYPE syrepid .
    DATA mv_incl TYPE syrepid .

    CLASS-METHODS get_src_of
      IMPORTING
        !iv_       TYPE programm
      RETURNING
        VALUE(rt_) TYPE string_t .
    CLASS-METHODS filter_out_technical_comments
      IMPORTING
        !it_        TYPE string_t
        !iv_pattern TYPE string
      RETURNING
        VALUE(rt_)  TYPE string_t .
    METHODS constructor
      IMPORTING
        !is_     TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type
        !iv_main TYPE syrepid
        !iv_incl TYPE syrepid .
    CLASS-METHODS filter_by_method
      IMPORTING
        !it_       TYPE string_t
        !iv_method TYPE string
      RETURNING
        VALUE(rt_) TYPE string_t .
ENDCLASS.



CLASS ZCL_LLM_00_YAAC_CTX_FUGR IMPLEMENTATION.


  METHOD constructor.
    mv_main = iv_main.
    mv_incl = iv_incl.
    ms_     = is_    .
  ENDMETHOD.


  METHOD filter_by_method.

    DATA(lo_) = zcl_llm_00_git_source=>new(
      it_              = it_
      itr_token_all    = VALUE #(
        ( sign = 'I' option = 'EQ' low = 'Methods' )
        ( sign = 'I' option = 'EQ' low = 'ClassMethods' )
      )
    ).

    rt_ = lo_->filter( iv_method ).

  ENDMETHOD.


  METHOD filter_out_technical_comments.
    " Input: it_ - Table of source code lines
    "        iv_ - Pattern to identify technical comments
    " Output: Filtered table of source code lines without technical comments
    LOOP AT it_ INTO DATA(lv_line) WHERE NOT ( table_line CS iv_pattern ).
      APPEND lv_line TO rt_.
    ENDLOOP.
  ENDMETHOD.


  METHOD fm_to_include.

    DATA lv_functab   TYPE suni_functab.
    DATA lv_namespace TYPE rs38l-namespace.
    DATA lv_pname     TYPE tfdir-pname.
    DATA lv_funcname  TYPE rs38l-name.
    DATA lv_group     TYPE rs38l-area.
    DATA lv_include   TYPE rs38l-include.

    lv_funcname = iv_.

    CALL FUNCTION 'FUNCTION_INCLUDE_INFO'
      IMPORTING
        functab             = lv_functab
        namespace           = lv_namespace
        pname               = lv_pname
      CHANGING
        funcname            = lv_funcname
        group               = lv_group
        include             = lv_include
      EXCEPTIONS
        function_not_exists = 1
        include_not_exists  = 2
        group_not_exists    = 3
        no_selections       = 4
        no_function_include = 5.

    rv_ = lv_include.

    IF ev_pname IS REQUESTED.
      ev_pname = lv_pname.
    ENDIF.

  ENDMETHOD.


  METHOD get_call.

    SELECT *
      FROM cross
      WHERE include = @iv_
       "and type    = 'F'
      INTO TABLE @DATA(lt_).

    LOOP AT lt_ REFERENCE INTO DATA(lr_) WHERE type = 'F'.
      APPEND lr_->name TO rt_.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_dep_deep_list.
    "$. region    {
    " Using Regular Expressions to differentiate the cases
    DATA:
      lv_class            TYPE string,
      lv_method           TYPE string,
      lv_local_type       TYPE string,
      lv_interface        TYPE string,
      lv_interface_method TYPE string,
      lv_tail             TYPE string.

    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.

    TYPES: BEGIN OF ts_case,
             pattern TYPE string,
             case    TYPE string,
           END OF ts_case.
    TYPES: tt_case TYPE STANDARD TABLE OF ts_case WITH KEY pattern.
    DATA(lt_case) = VALUE tt_case(
        ( pattern = '*\TY:*\IN:*\ME:*' case = 'CASE1' )
        ( pattern = '*\IN:*\ME:*'      case = 'CASE2' )
        ( pattern = '*\ME:*'           case = 'CASE3' )
        ( pattern = '*'                case = 'CLASS' )
    ).

    LOOP AT lt_case REFERENCE INTO DATA(lr_case).
      IF iv_ CP lr_case->pattern.
        DATA(lv_case) = lr_case->case.
        EXIT. "fro,
      ENDIF.
    ENDLOOP.

    CASE lv_case.
      WHEN 'CASE1'.
        SPLIT iv_     AT '\TY:' INTO lv_class      lv_tail.
        SPLIT lv_tail AT '\IN:' INTO lv_local_type lv_tail.
        SPLIT lv_tail AT '\ME:' INTO lv_interface  lv_method.
*       APPEND LINES OF get_src_deep_local( iv_ ) TO rt_.
        RETURN.
      WHEN 'CASE2'.
        SPLIT iv_     AT '\IN:' INTO lv_class     lv_tail.
        SPLIT lv_tail AT '\ME:' INTO lv_interface lv_interface_method.
        lv_method = |{ lv_interface }~{ lv_interface_method } |.
      WHEN 'CASE3'.
        SPLIT iv_ AT '\ME:' INTO lv_class lv_method.
      WHEN 'CLASS'.
        IF iv_ NP '*\*'.
          lv_class = iv_.
*         APPEND LINES OF get_src( CONV #( lv_class ) ) TO rt_.
        ENDIF.
        RETURN.
      WHEN OTHERS.
    ENDCASE.

    DATA:
      lo_cif TYPE REF TO if_oo_clif_incl_naming,
      lo_cls TYPE REF TO if_oo_class_incl_naming,
      lo_int TYPE REF TO if_oo_interface_incl_naming.


    DATA(ls_) = VALUE seoclskey( clsname = CONV #( lv_class ) ).

    CALL METHOD cl_oo_include_naming=>get_instance_by_cifkey
      EXPORTING
        cifkey = ls_
      RECEIVING
        cifref = lo_cif
      EXCEPTIONS
        OTHERS = 1.
    IF sy-subrc <> 0.
      " Return an error message if the class cannot be found
      " APPEND |Class { iv_ } not found| TO rt_.
      RETURN.
    ENDIF.

*POOL                     ZCL_LLM_00_YAAC_CTX===========CP
*PUBLIC_SECTION           ZCL_LLM_00_YAAC_CTX===========CU
*LOCALS_OLD               ZCL_LLM_00_YAAC_CTX===========CL
*LOCALS_DEF               ZCL_LLM_00_YAAC_CTX===========CCDEF
*LOCALS_IMP               ZCL_LLM_00_YAAC_CTX===========CCIMP
*MACROS                   ZCL_LLM_00_YAAC_CTX===========CCMAC
*TESTS                    ZCL_LLM_00_YAAC_CTX===========CCAU
*MAIN_SOURCE              ZCL_LLM_00_YAAC_CTX===========CS
*PROTECTED_SECTION        ZCL_LLM_00_YAAC_CTX===========CO
*PRIVATE_SECTION          ZCL_LLM_00_YAAC_CTX===========CI
*TYPE_DEP                 ZCL_LLM_00_YAAC_CTX===========CT

    "read all src of lo_cls into rt_ in the order:

    CASE lo_cif->clstype.
      WHEN seoc_clstype_interface.
        lo_int ?= lo_cif.
*       APPEND LINES OF get_src_of( lo_int->interface_pool ) TO rt_.
        APPEND lo_int->public_section TO rt_.
        "@todo: extract method def from section

      WHEN seoc_clstype_class.
        lo_cls ?= lo_cif.
        "Append lines of source code from various sections of the class
*        APPEND LINES OF get_src_of( lo_cls->class_pool ) TO rt_.

*        APPEND LINES OF get_src_of( lo_cls->locals_old        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->locals_def        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->locals_imp        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->macros            ) TO rt_.
*        rt_ = filter_out_technical_comments(
*          it_        = rt_
*          iv_pattern = '*"*'
*        ).
        IF lv_interface IS NOT INITIAL.
          APPEND LINES OF get_dep_deep_list( |{ lv_interface }\\ME:{ lv_interface_method }| ) TO rt_.
*       ELSE.
        ENDIF.
        APPEND lo_cls->public_section    TO rt_.
        APPEND lo_cls->protected_section TO rt_.
        APPEND lo_cls->private_section   TO rt_.
*       ENDIF.

* inject enhanced data:
* method implementation
        "adjust below code as above:
        " Append lines of source code from all method includes
        DATA(lv_include) = lo_cls->get_include_by_mtdname( CONV #( lv_method ) ).
        APPEND lv_include  TO rt_.
    ENDCASE.

  ENDMETHOD.


  METHOD get_doc.

    DATA: ls_dokil          TYPE dokil,
          lv_title          TYPE dsyst-doktitle,
          lv_head           TYPE thead,
          lv_object_type    TYPE string,
          lv_document_class TYPE dokil-id,
          lv_object_name    TYPE string.

    DATA lt_ TYPE string_t.

    SELECT SINGLE *
       FROM dokil
       INTO ls_dokil
       WHERE id = 'CL'
         AND object = iv_
         AND langu = sy-langu.
    IF sy-subrc IS INITIAL.
* Return documentation for SAP object
      CALL FUNCTION 'DOCU_READ'
        EXPORTING
          id       = ls_dokil-id
          langu    = ls_dokil-langu
          object   = ls_dokil-object
          typ      = ls_dokil-typ
          version  = ls_dokil-version
        IMPORTING
          doktitle = lv_title
          head     = lv_head
        TABLES
          line     = lt_.
    ENDIF.
    LOOP AT lt_ REFERENCE INTO DATA(lr_).
      IF sy-tabix = 1.
        rv_ = lr_->*.
        CONTINUE.
      ENDIF.
      " Concatenate the documentation lines into a single string
      " with newline characters for readability
      rv_ = rv_ && zif_col=>n && lr_->*.
    ENDLOOP.


*    DATA: lv_name  TYPE ddobjname,
*          ls_dd01v TYPE dd01t,
*          lt_dd01v TYPE TABLE OF dd01t,
*          lv_text  TYPE string.
*
*    CLEAR: ev_object_text_singl, ev_object_text_multi.
*    SELECT * FROM dd01t INTO TABLE lt_dd01v WHERE domname = gv_obj_name.
*
*    IF sy-subrc = 0.
*      READ TABLE lt_dd01v INTO ls_dd01v WITH KEY ddlanguage = sy-langu.
*      IF sy-subrc = 0.
*        MESSAGE i101(zdoc_abap_doc) WITH ls_dd01v-ddlanguage ls_dd01v-ddtext INTO ev_object_text_singl.
*      ENDIF.
*      LOOP AT lt_dd01v INTO ls_dd01v.
*        MESSAGE i101(zdoc_abap_doc) WITH ls_dd01v-ddlanguage ls_dd01v-ddtext INTO lv_text.
*        IF strlen( ev_object_text_multi ) > 0.
*          CONCATENATE ev_object_text_multi cl_abap_char_utilities=>newline lv_text INTO ev_object_text_multi.
*        ELSE.
*          ev_object_text_multi = lv_text.
*        ENDIF.
*      ENDLOOP.
*    ENDIF.

  ENDMETHOD.


  METHOD get_fm_callgraph.

    DATA(lv_incl) = fm_to_include( iv_ ).
    IF lv_incl IS INITIAL.
      RETURN.
    ENDIF.

    SELECT *
      FROM cross
      WHERE include = @lv_incl
       "and type    = 'F'
      INTO TABLE @DATA(lt_).

    LOOP AT lt_ REFERENCE INTO DATA(lr_) WHERE type = 'F'.
      APPEND lr_->name TO rt_.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_fm_callgraph_t.

* please generate the code according to this pseudocode:
*fun callgraph(in[] from, to, procecced):
*	range_from[] = range( from[] and procecced ne 'X' )
*
*	procees( range_from[] ) -> out[] from, to, procecced
*
*	delete out[] where to in range_from[]

*" Create a range table for the input parameter 'from' where 'procecced' is not equal to 'X'
*DATA(range_from) = VALUE #( FOR wa IN from WHERE ( procecced NE 'X' ) ( wa ) ).
*
*" Call the process method on the range_from table and assign the output to a new table
*DATA(out) = process( range_from ).
*
*" Delete entries from the 'out' table where 'to' is in the 'range_from' table
*DELETE out WHERE to IN range_from.
*

    "data:lt_incl TYPE STANDARD TABLE OF progname.
    DATA:ltr_incl TYPE RANGE OF progname.
    LOOP AT it_ REFERENCE INTO DATA(lr_).
      DATA(lv_incl) = fm_to_include( lr_->* ).
      IF lv_incl IS INITIAL.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( sign = 'I' option = 'EQ' low = lv_incl ) TO ltr_incl.
    ENDLOOP.

    IF ltr_incl IS INITIAL.
      RETURN.
    ENDIF.

    SELECT *
      FROM cross
      WHERE include IN @ltr_incl
        AND type    = 'F'
      INTO TABLE @DATA(lt_cross).

    LOOP AT lt_cross REFERENCE INTO DATA(lr_cross).
      APPEND lr_cross->name TO rt_.
    ENDLOOP.

  ENDMETHOD.


  METHOD get_node_deep.
    DATA lv_functab   TYPE suni_functab.
    DATA lv_namespace TYPE rs38l-namespace.
    DATA lv_pname     TYPE tfdir-pname.
    DATA lv_funcname  TYPE rs38l-name.
    DATA lv_group     TYPE rs38l-area.
    DATA lv_include   TYPE rs38l-include.

    lv_funcname = iv_.

    CALL FUNCTION 'FUNCTION_INCLUDE_INFO'
      IMPORTING
        functab             = lv_functab
        namespace           = lv_namespace
        pname               = lv_pname
      CHANGING
        funcname            = lv_funcname
        group               = lv_group
        include             = lv_include
      EXCEPTIONS
        function_not_exists = 1
        include_not_exists  = 2
        group_not_exists    = 3
        no_selections       = 4
        no_function_include = 5.

    DATA(ls_ctx_node) = zcl_llm_00_yaac_ctx=>get_ctx_node(
      iv_          = lv_include
      iv_namespase = CONV #( lv_namespace )
    ).
    MOVE-CORRESPONDING ls_ctx_node TO rs_.

  ENDMETHOD.


  METHOD get_src.
    "DATA AREA      TYPE RS38L-AREA.
    "DATA R3STATE   TYPE D010SINF-R3STATE.
    DATA lt_ptlibg    TYPE STANDARD TABLE OF tlibg.
    DATA lt_ptlibt    TYPE STANDARD TABLE OF tlibt.
    DATA lt_ptrdir    TYPE STANDARD TABLE OF trdir.
    DATA lt_psource   TYPE STANDARD TABLE OF abaptxt255.
    DATA lt_vsmodisrc TYPE STANDARD TABLE OF smodisrc.
    DATA lt_vsmodilog TYPE STANDARD TABLE OF smodilog.

    CALL FUNCTION 'FUGR_GET_OBJECT'
      EXPORTING
        area              = iv_
*       R3STATE           = 'A'
      TABLES
        ptlibg            = lt_ptlibg
        ptlibt            = lt_ptlibt
        ptrdir            = lt_ptrdir
        psource           = lt_psource
        vsmodisrc         = lt_vsmodisrc
        vsmodilog         = lt_vsmodilog
      EXCEPTIONS
        fugr_not_exist    = 1
        version_not_found = 2.


    IF sy-subrc NE 0.
      RETURN.
    ENDIF.

    DATA(lr_ptrdir) = REF #( lt_ptrdir[ 1 ] OPTIONAL ).
    IF lr_ptrdir IS NOT BOUND.
      RETURN.
    ENDIF.

    LOOP AT lt_ptlibt REFERENCE INTO DATA(lr_ptlibt).
      APPEND |"~ Function Group: { lr_ptlibt->area }, { lr_ptlibt->areat } | TO rt_.
    ENDLOOP.

*DATA FUNCTION_POOL TYPE TLIBG-AREA.
    DATA lt_functab       TYPE STANDARD TABLE OF rs38l_incl.

    CALL FUNCTION 'RS_FUNCTION_POOL_CONTENTS'
      EXPORTING
        function_pool           = iv_
      TABLES
        functab                 = lt_functab
      EXCEPTIONS
        function_pool_not_found = 1
        OTHERS                  = 2.


*DATA PROGRAM                TYPE SYREPID.
*DATA WITH_INACTIVE_INCLS    TYPE ABAP_BOOL.
*DATA WITH_RESERVED_INCLUDES TYPE SYINPUT.
*DATA WITH_CLASS_INCLUDES    TYPE ABAP_BOOL.
    DATA: lt_include TYPE STANDARD TABLE OF syrepid.

* Get all includes
    CALL FUNCTION 'RS_GET_ALL_INCLUDES'
      EXPORTING
        program      = lr_ptrdir->name
      TABLES
        includetab   = lt_include
      EXCEPTIONS
        not_existent = 1
        no_program   = 2
        OTHERS       = 3.

    LOOP AT lt_include REFERENCE INTO DATA(lr_include).
      APPEND LINES OF get_src_of( lr_include->* ) TO rt_.
    ENDLOOP.

    IF ev_desc IS REQUESTED.
      ev_desc = zcl_llm_00_yaac_ctx_prog=>get_doc( CONV #( lr_ptrdir->name ) ).
    ENDIF.

*    data(lv_) = m

  ENDMETHOD.


  METHOD get_src_deep.
    " Incl Obj:     METH / GET_SRC
    " Incl Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Include:             zcl_llm_00_yaac_ctx_fugr======CM005
    " Main:                zcl_llm_00_yaac_ctx_fugr======CP
*DA	SY
*DA	SY\DA:SUBRC
*DA	zcl_llm_00_yaac_ctx_fugr\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IT_
*DA	zcl_llm_00_yaac_ctx_fugr\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IV_PATTERN
*DA	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC\DA:ET_TEST
*DA	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC\DA:EV_DESC
*DA	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC\DA:IV_
*DA	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC\DA:RT_
*ME	CL_OO_INCLUDE_NAMING\ME:GET_INSTANCE_BY_CIFKEY
*ME	IF_OO_CLASS_INCL_NAMING\ME:GET_ALL_METHOD_INCLUDES
*ME	zcl_llm_00_yaac_ctx_fugr\ME:FILTER_OUT_TECHNICAL_COMMENTS
*ME	zcl_llm_00_yaac_ctx_fugr\ME:GET_DOC
*ME	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC_OF
* z*\ty:*\in*\me:*
*ZCL_MARKDOWN==================CP\TY:LCL_STRING_ARRAY\IN:LIF_VALUE_TYPE\ME:COPY
* z*\in*\me:*
*ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE
*ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE
* z*\me:*
*ZABSTRACT_CLASS\ME:DEBIT
*ZBOT_CL_JSON\ME:CONSTRUCTOR


*there are 3 cases:
*1 z*\ty:*\in*\me:*
*ZCL_MARKDOWN==================CP\TY:LCL_STRING_ARRAY\IN:LIF_VALUE_TYPE\ME:COPY
*
*2 z*\in*\me:*
*ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE
*ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE
*
*3  z*\me:*
*ZABSTRACT_CLASS\ME:DEBIT
*ZBOT_CL_JSON\ME:CONSTRUCTOR
*
*how to differenciate them with regext in abap code?

    "$. region    {
    " Using Regular Expressions to differentiate the cases
    DATA:
      lv_class            TYPE string,
      lv_method           TYPE string,
      lv_local_type       TYPE string,
      lv_interface        TYPE string,
      lv_interface_method TYPE string,
      lv_tail             TYPE string.

    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.

    TYPES: BEGIN OF ts_case,
             pattern TYPE string,
             case    TYPE string,
           END OF ts_case.
    TYPES: tt_case TYPE STANDARD TABLE OF ts_case WITH KEY pattern.
    DATA(lt_case) = VALUE tt_case(
        ( pattern = '*\TY:*\IN:*\ME:*' case = 'CASE1' )
        ( pattern = '*\IN:*\ME:*'      case = 'CASE2' )
        ( pattern = '*\ME:*'           case = 'CASE3' )
        ( pattern = '*'                case = 'CLASS' )
    ).

    LOOP AT lt_case REFERENCE INTO DATA(lr_case).
      IF iv_ CP lr_case->pattern.
        DATA(lv_case) = lr_case->case.
        EXIT. "fro,
      ENDIF.
    ENDLOOP.

    CASE lv_case.
      WHEN 'CASE1'.
        SPLIT iv_     AT '\TY:' INTO lv_class      lv_tail.
        SPLIT lv_tail AT '\IN:' INTO lv_local_type lv_tail.
        SPLIT lv_tail AT '\ME:' INTO lv_interface  lv_method.
        APPEND LINES OF get_src_deep_local( iv_ ) TO rt_.
        RETURN.
      WHEN 'CASE2'.
        SPLIT iv_     AT '\IN:' INTO lv_class     lv_tail.
        SPLIT lv_tail AT '\ME:' INTO lv_interface lv_interface_method.
        lv_method = |{ lv_interface }~{ lv_interface_method } |.
      WHEN 'CASE3'.
        SPLIT iv_ AT '\ME:' INTO lv_class lv_method.
      WHEN 'CLASS'.
        IF iv_ NP '*\*'.
          lv_class = iv_.
          APPEND LINES OF get_src( CONV #( lv_class ) ) TO rt_.
        ENDIF.
        RETURN.
      WHEN OTHERS.
    ENDCASE.

    DATA:
      lo_cif TYPE REF TO if_oo_clif_incl_naming,
      lo_cls TYPE REF TO if_oo_class_incl_naming,
      lo_int TYPE REF TO if_oo_interface_incl_naming.

*    DATA(lv_) = CONV seoclsname( lv_class ).

    DATA(ls_) = VALUE seoclskey( clsname = CONV #( lv_class ) ).

    CALL METHOD cl_oo_include_naming=>get_instance_by_cifkey
      EXPORTING
        cifkey = ls_
      RECEIVING
        cifref = lo_cif
      EXCEPTIONS
        OTHERS = 1.
    IF sy-subrc <> 0.
      " Return an error message if the class cannot be found
      " APPEND |Class { iv_ } not found| TO rt_.
      RETURN.
    ENDIF.

*POOL                     ZCL_LLM_00_YAAC_CTX===========CP
*PUBLIC_SECTION           ZCL_LLM_00_YAAC_CTX===========CU
*LOCALS_OLD               ZCL_LLM_00_YAAC_CTX===========CL
*LOCALS_DEF               ZCL_LLM_00_YAAC_CTX===========CCDEF
*LOCALS_IMP               ZCL_LLM_00_YAAC_CTX===========CCIMP
*MACROS                   ZCL_LLM_00_YAAC_CTX===========CCMAC
*TESTS                    ZCL_LLM_00_YAAC_CTX===========CCAU
*MAIN_SOURCE              ZCL_LLM_00_YAAC_CTX===========CS
*PROTECTED_SECTION        ZCL_LLM_00_YAAC_CTX===========CO
*PRIVATE_SECTION          ZCL_LLM_00_YAAC_CTX===========CI
*TYPE_DEP                 ZCL_LLM_00_YAAC_CTX===========CT

    "read all src of lo_cls into rt_ in the order:

    CASE lo_cif->clstype.
      WHEN seoc_clstype_interface.
        lo_int ?= lo_cif.
*       APPEND LINES OF get_src_of( lo_int->interface_pool ) TO rt_.
        APPEND LINES OF get_src_of( lo_int->public_section ) TO rt_.
        "@todo: extract method def from section
        rt_ = filter_by_method(
          it_       = rt_
          iv_method = lv_method
        ).

      WHEN seoc_clstype_class.
        lo_cls ?= lo_cif.
        "Append lines of source code from various sections of the class
*        APPEND LINES OF get_src_of( lo_cls->class_pool ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->locals_old        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->locals_def        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->locals_imp        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->macros            ) TO rt_.
*        rt_ = filter_out_technical_comments(
*          it_        = rt_
*          iv_pattern = '*"*'
*        ).
        DATA lt_def_int TYPE string_t.
        IF lv_interface IS NOT INITIAL.
          APPEND LINES OF get_src_deep( |{ lv_interface }\\ME:{ lv_interface_method }| ) TO lt_def_int.
          lt_def_int = filter_by_method(
            it_        = lt_def_int
            iv_method  = lv_interface_method
          ).
        ENDIF.
*       ELSE.
        DATA lt_def_cls TYPE string_t.
        APPEND LINES OF get_src_of( lo_cls->public_section    ) TO lt_def_cls.
        APPEND LINES OF get_src_of( lo_cls->protected_section ) TO lt_def_cls.
        APPEND LINES OF get_src_of( lo_cls->private_section   ) TO lt_def_cls.
        lt_def_cls = filter_by_method(
          it_       = lt_def_cls
          iv_method = lv_method
        ).
*       ENDIF.

* inject enhanced data:
*        IF rt_ IS NOT INITIAL.
*          APPEND || TO rt_.
*        ENDIF.
* method implementation
        "adjust below code as above:
        " Append lines of source code from all method includes
        "APPEND |CLASS { lv_class } IMPLEMENTATION. " | TO rt_.
        "       APPEND | " method { lv_method } of class { lv_class }. | TO rt_.
        APPEND | " { iv_ } | TO rt_.
        LOOP AT lt_def_int REFERENCE INTO DATA(lr_def).
          IF sy-tabix = 1.
            APPEND | " definition from dependency interface: | TO rt_.
          ENDIF.
          APPEND |" { lr_def->* } | TO rt_.
        ENDLOOP.
        LOOP AT lt_def_cls REFERENCE INTO lr_def.
          IF sy-tabix = 1.
            APPEND | " definition from dependency class: | TO rt_.
          ENDIF.
          APPEND |" { lr_def->* } | TO rt_.
        ENDLOOP.
        CALL METHOD lo_cls->get_include_by_mtdname(
          EXPORTING
            mtdname  = CONV #( lv_method )
          RECEIVING
            progname = DATA(lv_include)
          EXCEPTIONS
            OTHERS   = 4
        ).
        IF sy-subrc = 0.
          APPEND LINES OF zcl_llm_00_src=>compress( get_src_of( lv_include ) ) TO rt_.
        ENDIF.
*        rt_ = zcl_llm_00_src=>compress( rt_ ).
*        IF rt_ IS NOT INITIAL.
        "APPEND `ENDCLASS. ` TO rt_.
*        ENDIF.
    ENDCASE.

  ENDMETHOD.


  METHOD get_src_deep_local.
    " Incl Obj:     METH / GET_SRC
    " Incl Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Include:             zcl_llm_00_yaac_ctx_fugr======CM005
    " Main:                zcl_llm_00_yaac_ctx_fugr======CP
*DA	SY
*DA	SY\DA:SUBRC
*DA	zcl_llm_00_yaac_ctx_fugr\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IT_
*DA	zcl_llm_00_yaac_ctx_fugr\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IV_PATTERN
*DA	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC\DA:ET_TEST
*DA	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC\DA:EV_DESC
*DA	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC\DA:IV_
*DA	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC\DA:RT_
*ME	CL_OO_INCLUDE_NAMING\ME:GET_INSTANCE_BY_CIFKEY
*ME	IF_OO_CLASS_INCL_NAMING\ME:GET_ALL_METHOD_INCLUDES
*ME	zcl_llm_00_yaac_ctx_fugr\ME:FILTER_OUT_TECHNICAL_COMMENTS
*ME	zcl_llm_00_yaac_ctx_fugr\ME:GET_DOC
*ME	zcl_llm_00_yaac_ctx_fugr\ME:GET_SRC_OF
* z*\ty:*\in*\me:*
*ZCL_MARKDOWN==================CP\TY:LCL_STRING_ARRAY\IN:LIF_VALUE_TYPE\ME:COPY
* z*\in*\me:*
*ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE
*ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE
* z*\me:*
*ZABSTRACT_CLASS\ME:DEBIT
*ZBOT_CL_JSON\ME:CONSTRUCTOR


*there are 3 cases:
*1 z*\ty:*\in*\me:*
*ZCL_MARKDOWN==================CP\TY:LCL_STRING_ARRAY\IN:LIF_VALUE_TYPE\ME:COPY
*
*2 z*\in*\me:*
*ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE
*ZCL_ABAPGIT_AJSON\IN:ZIF_ABAPGIT_AJSON\ME:ARRAY_TO_STRING_TABLE
*
*3  z*\me:*
*ZABSTRACT_CLASS\ME:DEBIT
*ZBOT_CL_JSON\ME:CONSTRUCTOR
*
*how to differenciate them with regext in abap code?

    "$. region    {
    " Using Regular Expressions to differentiate the cases
    DATA:
      lv_class            TYPE string,
      lv_method           TYPE string,
      lv_local_type       TYPE string,
      lv_interface        TYPE string,
      lv_interface_method TYPE string,
      lv_tail             TYPE string.

    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.

    TYPES: BEGIN OF ts_case,
             pattern TYPE string,
             case    TYPE string,
           END OF ts_case.
    TYPES: tt_case TYPE STANDARD TABLE OF ts_case WITH KEY pattern.
    DATA(lt_case) = VALUE tt_case(
        ( pattern = '*\TY:*\IN:*\ME:*' case = 'CASE1' )
        ( pattern = '*\IN:*\ME:*'      case = 'CASE2' )
        ( pattern = '*\ME:*'           case = 'CASE3' )
    ).


    LOOP AT lt_case REFERENCE INTO DATA(lr_case).
      IF iv_ CP lr_case->pattern.
        DATA(lv_case) = lr_case->case.
        EXIT. "fro,
      ENDIF.
    ENDLOOP.

    CASE lv_case.
      WHEN 'CASE1'.
        SPLIT iv_     AT '\TY:' INTO lv_class      lv_tail.
        SPLIT lv_tail AT '\IN:' INTO lv_local_type lv_tail.
        SPLIT lv_tail AT '\ME:' INTO lv_interface  lv_method.
      WHEN 'CASE2'.
        SPLIT iv_     AT '\IN:' INTO lv_class     lv_tail.
        SPLIT lv_tail AT '\ME:' INTO lv_interface lv_interface_method.
        lv_method = |{ lv_interface }~{ lv_interface_method } |.
      WHEN 'CASE3'.
        SPLIT iv_ AT '\ME:' INTO lv_class lv_method.
      WHEN OTHERS.
    ENDCASE.

    DATA:
      lo_cif TYPE REF TO if_oo_clif_incl_naming,
      lo_cls TYPE REF TO if_oo_class_incl_naming,
      lo_int TYPE REF TO if_oo_interface_incl_naming.

*    DATA(lv_) = CONV seoclsname( lv_class ).

    DATA(ls_) = VALUE seoclskey( clsname = CONV #( lv_class ) ).

    CALL METHOD cl_oo_include_naming=>get_instance_by_cifkey
      EXPORTING
        cifkey = ls_
      RECEIVING
        cifref = lo_cif
      EXCEPTIONS
        OTHERS = 1.
    IF sy-subrc <> 0.
      " Return an error message if the class cannot be found
      " APPEND |Class { iv_ } not found| TO rt_.
      RETURN.
    ENDIF.

*POOL                     ZCL_LLM_00_YAAC_CTX===========CP
*PUBLIC_SECTION           ZCL_LLM_00_YAAC_CTX===========CU
*LOCALS_OLD               ZCL_LLM_00_YAAC_CTX===========CL
*LOCALS_DEF               ZCL_LLM_00_YAAC_CTX===========CCDEF
*LOCALS_IMP               ZCL_LLM_00_YAAC_CTX===========CCIMP
*MACROS                   ZCL_LLM_00_YAAC_CTX===========CCMAC
*TESTS                    ZCL_LLM_00_YAAC_CTX===========CCAU
*MAIN_SOURCE              ZCL_LLM_00_YAAC_CTX===========CS
*PROTECTED_SECTION        ZCL_LLM_00_YAAC_CTX===========CO
*PRIVATE_SECTION          ZCL_LLM_00_YAAC_CTX===========CI
*TYPE_DEP                 ZCL_LLM_00_YAAC_CTX===========CT

    "read all src of lo_cls into rt_ in the order:

    CASE lo_cif->clstype.
      WHEN seoc_clstype_interface.
        lo_int ?= lo_cif.
*       APPEND LINES OF get_src_of( lo_int->interface_pool ) TO rt_.
        APPEND LINES OF get_src_of( lo_int->public_section ) TO rt_.
        "@todo: extract method def from section

      WHEN seoc_clstype_class.
        lo_cls ?= lo_cif.
        "Append lines of source code from various sections of the class
*        APPEND LINES OF get_src_of( lo_cls->class_pool ) TO rt_.

*        APPEND LINES OF get_src_of( lo_cls->locals_old        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->locals_def        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->locals_imp        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->macros            ) TO rt_.
*        rt_ = filter_out_technical_comments(
*          it_        = rt_
*          iv_pattern = '*"*'
*        ).
        IF lv_interface IS NOT INITIAL.
          APPEND LINES OF get_src_deep( |{ lv_interface }\\ME:{ lv_interface_method }| ) TO rt_.
        ELSE.
          APPEND LINES OF get_src_of( lo_cls->public_section    ) TO rt_.
          APPEND LINES OF get_src_of( lo_cls->protected_section ) TO rt_.
          APPEND LINES OF get_src_of( lo_cls->private_section   ) TO rt_.
          IF rt_ IS NOT INITIAL.
            APPEND `ENDCLASS. ` TO rt_.
          ENDIF.
        ENDIF.

* inject enhanced data:

        IF rt_ IS NOT INITIAL.
          APPEND || TO rt_.
          APPEND |CLASS { lv_class } IMPLEMENTATION. { zif_col=>n }" partial implementation, only method: { lv_method }| TO rt_.
        ENDIF.
* method implementation
        "adjust below code as above:
        " Append lines of source code from all method includes
        DATA(lv_include) = lo_cls->get_include_by_mtdname( CONV #( lv_method ) ).
        APPEND LINES OF get_src_of( lv_include ) TO rt_.
        IF rt_ IS NOT INITIAL.
          APPEND `ENDCLASS. ` TO rt_.
        ENDIF.
    ENDCASE.

  ENDMETHOD.


  METHOD get_src_fm.

    DATA(lv_incl) = fm_to_include( iv_ ).
    IF lv_incl IS INITIAL.
      RETURN.
    ENDIF.

    rt_ = get_src_of( lv_incl  ).
*--------------------------------------------------------------------*
    IF ev_desc IS REQUESTED.
      DATA(ls_ctx) = zcl_llm_00_yaac_ctx=>get_context_type( CONV #( lv_incl ) ).
      ev_desc = zcl_llm_00_yaac_ctx_prog=>get_doc_(
        iv_name = ls_ctx-m-obj_name
        iv_type = ls_ctx-m-object
      ).
    ENDIF.

    IF et_call IS REQUESTED.
      et_call = get_call( lv_incl ).
    ENDIF.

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


  METHOD scan_for_callgraph.

    " Incl Obj:     METH / SCAN_FOR_EXT_SRC_DEPS
    " Incl Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Obj:     CLAS / zcl_llm_00_yaac_ctx_fugr
    " Main Enc Obj: CLAS / zcl_llm_00_yaac_ctx_fugr
    " Include:             zcl_llm_00_yaac_ctx_fugr======CM00F
    " Main:                zcl_llm_00_yaac_ctx_fugr======CP

*    TYPES: ttr_name TYPE RANGE OF wbcrossgt-name.
*    DATA(ltr_name) = VALUE ttr_name(
*"     ( sign = 'I' option = 'NP' low = |{ ms_-i-enclosing_obj_name }*| )
*      ( sign = 'I' option = 'NP' low = |{ ms_-i-enclosing_obj_name }\\ME:{ ms_-i-obj_name }*| )
*    ).

*    SELECT *
*      FROM wbcrossgt
*      WHERE include = @mv_incl AND
*            otype   = 'ME' AND
*            name    IN @ltr_name
*      INTO TABLE @rt_.

*    LOOP AT lt_ REFERENCE INTO DATA(lr_).
*      SPLIT lr_->name AT '\' INTO lr_->name DATA(lv_tail).
*    ENDLOOP.

  ENDMETHOD.


  METHOD scan_for_ext_dat_deps.
  ENDMETHOD.
ENDCLASS.
