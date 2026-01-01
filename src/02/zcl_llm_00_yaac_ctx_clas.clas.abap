CLASS zcl_llm_00_yaac_ctx_clas DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE .

  PUBLIC SECTION.

    TYPES string_t TYPE zif_llm_00_types=>string_t .
    TYPES:
      tt_incl TYPE STANDARD TABLE OF syrepid WITH DEFAULT KEY .

    METHODS get_dep_deep_list
      IMPORTING
        !iv_       TYPE eu_lname DEFAULT 'ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC'
      RETURNING
        VALUE(rt_) TYPE tt_incl .
    CLASS-METHODS get_src
      IMPORTING
        !iv_               TYPE seoclskey-clsname DEFAULT 'ZCL_OAI_01_CONTEXT'
      EXPORTING
        !et_test           TYPE string_t
        !ev_test           TYPE string
        !ev_desc           TYPE string
        !ev_public         TYPE string
        !ev_definition     TYPE string
        !ev_implementation TYPE string
      RETURNING
        VALUE(rt_)         TYPE string_t .
    CLASS-METHODS get_incl_deep
      IMPORTING
        !iv_        TYPE eu_lname DEFAULT 'ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC'
      EXPORTING
        !es_node_db TYPE zllm_00_node
      RETURNING
        VALUE(rt_)  TYPE string_t .
    CLASS-METHODS get_node_clas
      IMPORTING
        !iv_       TYPE string DEFAULT 'ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC'
      RETURNING
        VALUE(rt_) TYPE zcl_llm_00_cgi=>tt_edge .
    CLASS-METHODS get_node_deep
      IMPORTING
        !iv_       TYPE string DEFAULT 'ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC'
      RETURNING
        VALUE(rs_) TYPE zllm_00_node .
    CLASS-METHODS get_src_deep
      IMPORTING
        !iv_       TYPE eu_lname DEFAULT 'ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC'
      RETURNING
        VALUE(rt_) TYPE string_t .
    CLASS-METHODS get_node_deep_local
      IMPORTING
        !iv_       TYPE string DEFAULT 'ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC'
      RETURNING
        VALUE(rs_) TYPE zllm_00_node .
    CLASS-METHODS get_src_deep_local
      IMPORTING
        !iv_       TYPE eu_lname DEFAULT 'ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC'
      RETURNING
        VALUE(rt_) TYPE string_t .
    CLASS-METHODS get_doc
      IMPORTING
        !iv_       TYPE string
      RETURNING
        VALUE(rv_) TYPE string .
    METHODS scan_for_ext_dat_deps .
    CLASS-METHODS new
      IMPORTING
        !is_       TYPE zcl_llm_00_yaac_ctx=>ts_ctx_type
        !iv_main   TYPE syrepid
        !iv_incl   TYPE syrepid
      RETURNING
        VALUE(ro_) TYPE REF TO zcl_llm_00_yaac_ctx_clas .
    METHODS scan_for_ext_src_deps
      RETURNING
        VALUE(rt_) TYPE wbcrossgtt .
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



CLASS ZCL_LLM_00_YAAC_CTX_CLAS IMPLEMENTATION.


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

*    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
*          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
*          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.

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
    DATA(ls_ctx) = zcl_llm_00_yaac_ctx=>get_context_type( CONV #( iv_ ) ).
    DATA(lv_) = ls_ctx-m-enclosing_obj_name.
    DATA(lv_type) = ls_ctx-m-enclosing_object.

    SELECT SINGLE *
      FROM vseoclass
      WHERE clsname = @lv_ AND
            langu   = @sy-langu
      INTO @DATA(ls_vseoclass).

    IF ls_vseoclass IS NOT INITIAL.
      DATA(lv_desc) = |"~ Class: { lv_ } Description: { ls_vseoclass-descript }.| && zif_col=>n.
    ENDIF.
*--------------------------------------------------------------------*
    DATA(lt_doc) = zcl_llm_00_yaac_ctx_docu=>get_documentation(
      iv_name = CONV #( lv_ )
      iv_type = CONV #( lv_type )
    ).
*--------------------------------------------------------------------*
    DATA: lt_tp       TYPE SORTED TABLE OF textpool WITH UNIQUE KEY id key.
    DATA: lv_id TYPE sy-repid.
    lv_id = iv_.
    READ TEXTPOOL lv_id INTO lt_tp LANGUAGE sy-langu.
    DATA: lt_ TYPE string_t.
    IF lt_tp IS NOT INITIAL.
      APPEND |"$. region    Texts for prog: { lv_ }\{| TO lt_.
      LOOP AT lt_tp REFERENCE INTO DATA(lr_tp) WHERE id NE 'S'.
        APPEND |"~ { lr_tp->key }: { lr_tp->entry } \| ({ lr_tp->id })| TO lt_.
      ENDLOOP.
      APPEND |"$. endregion Texts for prog: { lv_ }\}| TO lt_.
      APPEND `` TO lt_.
      DATA(lv_prog_texts) = zcl_llm=>tab_to_string( lt_ ) && zif_col=>n.
    ENDIF.
*--------------------------------------------------------------------*
    rv_ = lv_desc && lv_prog_texts && zcl_llm=>tab_to_string( lt_doc ).

  ENDMETHOD.


  METHOD get_incl_deep.
    " Incl Obj:     METH / GET_SRC
    " Incl Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Include:             ZCL_LLM_00_YAAC_CTX_CLAS======CM005
    " Main:                ZCL_LLM_00_YAAC_CTX_CLAS======CP
*DA	SY
*DA	SY\DA:SUBRC
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IT_
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IV_PATTERN
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:ET_TEST
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:EV_DESC
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:IV_
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:RT_
*ME	CL_OO_INCLUDE_NAMING\ME:GET_INSTANCE_BY_CIFKEY
*ME	IF_OO_CLASS_INCL_NAMING\ME:GET_ALL_METHOD_INCLUDES
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC_OF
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

*    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
*          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
*          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.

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
          "APPEND LINES OF get_src( CONV #( lv_class ) ) TO rt_.
          "APPEND LINES OF get_include( CONV #( lv_class ) ) TO rt_.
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

    CASE lo_cif->clstype.
      WHEN seoc_clstype_interface.
        lo_int ?= lo_cif.
        "no callgraph from interface
        RETURN.
      WHEN seoc_clstype_class.
        lo_cls ?= lo_cif.
        DATA lt_def_int TYPE string_t.
        IF lv_interface IS NOT INITIAL.
          rt_ = get_incl_deep( |{ lv_interface }\\ME:{ lv_interface_method }| ). "?
          RETURN.
        ENDIF.

        CALL METHOD lo_cls->get_include_by_mtdname(
          EXPORTING
            mtdname  = CONV #( lv_method )
          RECEIVING
            progname = DATA(lv_include)
          EXCEPTIONS
            OTHERS   = 4
        ).
        IF sy-subrc = 0.
          APPEND lv_include TO rt_.
        ENDIF.
    ENDCASE.

  ENDMETHOD.


  METHOD get_node_clas.
*copied from get_incl_deep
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
*    rs_-node = iv_.
*
*    "$. region    {
*    " Using Regular Expressions to differentiate the cases
*    DATA:
*      lv_class            TYPE string,
*      lv_method           TYPE string,
*      lv_local_type       TYPE string,
*      lv_interface        TYPE string,
*      lv_interface_method TYPE string,
*      lv_tail             TYPE string.
*
*    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
*          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
*          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.
*
*    TYPES: BEGIN OF ts_case,
*             pattern TYPE string,
*             case    TYPE string,
*           END OF ts_case.
*    TYPES: tt_case TYPE STANDARD TABLE OF ts_case WITH KEY pattern.
*    DATA(lt_case) = VALUE tt_case(
*        ( pattern = '*\TY:*\IN:*\ME:*' case = 'CASE1' )
*        ( pattern = '*\IN:*\ME:*'      case = 'CASE2' )
*        ( pattern = '*\ME:*'           case = 'CASE3' )
*        ( pattern = '*'                case = 'CLASS' )
*    ).
*
*    LOOP AT lt_case REFERENCE INTO DATA(lr_case).
*      IF iv_ CP lr_case->pattern.
*        DATA(lv_case) = lr_case->case.
*        EXIT. "fro,
*      ENDIF.
*    ENDLOOP.
*
*    CASE lv_case.
*      WHEN 'CASE1'.
*        SPLIT iv_     AT '\TY:' INTO lv_class      lv_tail.
*        SPLIT lv_tail AT '\IN:' INTO lv_local_type lv_tail.
*        SPLIT lv_tail AT '\ME:' INTO lv_interface  lv_method.
*        "APPEND LINES OF get_src_deep_local( iv_ ) TO rt_.
*        rs_ = get_node_deep_local( iv_ ).
*        RETURN.
*      WHEN 'CASE2'.
*        SPLIT iv_     AT '\IN:' INTO lv_class     lv_tail.
*        SPLIT lv_tail AT '\ME:' INTO lv_interface lv_interface_method.
*        lv_method = |{ lv_interface }~{ lv_interface_method } |.
*      WHEN 'CASE3'.
*        SPLIT iv_ AT '\ME:' INTO lv_class lv_method.
*      WHEN 'CLASS'.
*        IF iv_ NP '*\*'.
*          lv_class = iv_.
*          "APPEND LINES OF get_src( CONV #( lv_class ) ) TO rt_.
*          "APPEND LINES OF get_include( CONV #( lv_class ) ) TO rt_.
*        ENDIF.
*        RETURN.
*      WHEN OTHERS.
*    ENDCASE.

    DATA:
      lo_cif TYPE REF TO if_oo_clif_incl_naming,
      lo_cls TYPE REF TO if_oo_class_incl_naming,
      lo_int TYPE REF TO if_oo_interface_incl_naming.

*    DATA(lv_) = CONV seoclsname( lv_class ).
    SPLIT iv_ AT `\` INTO DATA(lv_class) DATA(lv_tail).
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

    CASE lo_cif->clstype.
      WHEN seoc_clstype_interface.
        lo_int ?= lo_cif.
        "no callgraph from interface
        "but potentially use-graph
        RETURN.
      WHEN seoc_clstype_class.
        lo_cls ?= lo_cif.

        CALL METHOD lo_cls->get_all_method_includes
          RECEIVING
            methods_w_include           = DATA(lt_includes) " List of Methods With Implementation Includes
          EXCEPTIONS
            internal_class_not_existing = 1.                 " Class is Not Registered with TMDIR
        IF sy-subrc NE 0.
          RETURN.
        ENDIF.

        LOOP AT lt_includes REFERENCE INTO DATA(lr_inc).
          APPEND VALUE #(
*            sign   = 'I'
*            option = 'EQ'
            from    = `ME.` && lr_inc->cpdkey-clsname && `\ME:` && lr_inc->cpdkey-cpdname
          ) TO rt_.
        ENDLOOP.
*--------------------------------------------------------------------*

*        DATA(ls_cts_node) = zcl_llm_00_yaac_ctx=>get_ctx_node( rs_-include ).
*        MOVE-CORRESPONDING ls_cts_node TO rs_.
*
*
*        CALL FUNCTION 'RS_PROGNAME_DECIDER'
*          EXPORTING
*            include            = rs_-include
*          IMPORTING
*            object             = rs_-obj_type
*            obj_name           = rs_-obj_name
*            enclosing_object   = rs_-encl_obj_type
*            enclosing_obj_name = rs_-encl_obj_name
*          EXCEPTIONS
*            not_decideable     = 1.
*        IF sy-subrc NE 0.
*          RETURN.
*        ENDIF.
*        SELECT SINGLE devclass
*          FROM tadir
*          WHERE object   = @rs_-encl_obj_type and
*                obj_name = @rs_-encl_obj_name
*          INTO @rs_-devclass.
    ENDCASE.

  ENDMETHOD.


  METHOD get_node_deep.
*copied from get_incl_deep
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
    rs_-node = iv_.

    "$. region    {
    " Using Regular Expressions to differentiate the cases
    DATA:
      lv_class            TYPE string,
      lv_method           TYPE string,
      lv_local_type       TYPE string,
      lv_interface        TYPE string,
      lv_interface_method TYPE string,
      lv_tail             TYPE string.

*    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
*          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
*          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.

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
        "APPEND LINES OF get_src_deep_local( iv_ ) TO rt_.
        rs_ = get_node_deep_local( iv_ ).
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
          "APPEND LINES OF get_src( CONV #( lv_class ) ) TO rt_.
          "APPEND LINES OF get_include( CONV #( lv_class ) ) TO rt_.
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

    CASE lo_cif->clstype.
      WHEN seoc_clstype_interface.
        lo_int ?= lo_cif.
        "no callgraph from interface
        "but potentially use-graph
        rs_-include = lo_int->public_section.
        DATA(ls_cts_node) = zcl_llm_00_yaac_ctx=>get_ctx_node( rs_-include ).
        MOVE-CORRESPONDING ls_cts_node TO rs_.
        RETURN.
      WHEN seoc_clstype_class.
        lo_cls ?= lo_cif.
        DATA lt_def_int TYPE string_t.
        IF lv_interface IS NOT INITIAL.
          rs_ = get_node_deep( |{ lv_interface }\\ME:{ lv_interface_method }| ). "?
          RETURN.
        ENDIF.

        CALL METHOD lo_cls->get_include_by_mtdname(
          EXPORTING
            mtdname  = CONV #( lv_method )
          RECEIVING
            progname = rs_-include
          EXCEPTIONS
            OTHERS   = 4
        ).
        IF sy-subrc NE 0.
          RETURN.
        ENDIF.
*--------------------------------------------------------------------*
        ls_cts_node = zcl_llm_00_yaac_ctx=>get_ctx_node( rs_-include ).
        MOVE-CORRESPONDING ls_cts_node TO rs_.
*
*
*        CALL FUNCTION 'RS_PROGNAME_DECIDER'
*          EXPORTING
*            include            = rs_-include
*          IMPORTING
*            object             = rs_-obj_type
*            obj_name           = rs_-obj_name
*            enclosing_object   = rs_-encl_obj_type
*            enclosing_obj_name = rs_-encl_obj_name
*          EXCEPTIONS
*            not_decideable     = 1.
*        IF sy-subrc NE 0.
*          RETURN.
*        ENDIF.
*        SELECT SINGLE devclass
*          FROM tadir
*          WHERE object   = @rs_-encl_obj_type and
*                obj_name = @rs_-encl_obj_name
*          INTO @rs_-devclass.
    ENDCASE.

  ENDMETHOD.


  METHOD get_node_deep_local.
    "$. region    {
    " Using Regular Expressions to differentiate the cases
    DATA:
      lv_class            TYPE string,
      lv_method           TYPE string,
      lv_local_type       TYPE string,
      lv_interface        TYPE string,
      lv_interface_method TYPE string,
      lv_tail             TYPE string.

*    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
*          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
*          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.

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
*        APPEND LINES OF get_src_of( lo_int->public_section ) TO rt_.
        "@todo: extract method def from section
        rs_-include = lo_int->public_section.
        RETURN.

      WHEN seoc_clstype_class.
        lo_cls ?= lo_cif.
        "Append lines of source code from various sections of the class
*        APPEND LINES OF get_src_of( lo_cls->class_pool ) TO rt_.

*        APPEND LINES OF get_src_of( lo_cls->locals_old        ) TO rt_.
*        APPEND LINES OF get_src_of( lo_cls->locals_def        ) TO rt_.
        rs_-include = lo_cls->locals_imp.
        RETURN.
    ENDCASE.

  ENDMETHOD.


  METHOD get_src.
    " Incl Obj:     METH / GET_SRC
    " Incl Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Include:             ZCL_LLM_00_YAAC_CTX_CLAS======CM005
    " Main:                ZCL_LLM_00_YAAC_CTX_CLAS======CP
*DA	SY
*DA	SY\DA:SUBRC
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IT_
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IV_PATTERN
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:ET_TEST
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:EV_DESC
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:IV_
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:RT_
*ME	CL_OO_INCLUDE_NAMING\ME:GET_INSTANCE_BY_CIFKEY
*ME	IF_OO_CLASS_INCL_NAMING\ME:GET_ALL_METHOD_INCLUDES
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC_OF

    DATA:
      lo_cif TYPE REF TO if_oo_clif_incl_naming,
      lo_cls TYPE REF TO if_oo_class_incl_naming,
      lo_int TYPE REF TO if_oo_interface_incl_naming.

    DATA(lv_) = iv_.

    DATA(ls_) = VALUE seoclskey( clsname = lv_ ).

    CALL METHOD cl_oo_include_naming=>get_instance_by_cifkey
      EXPORTING
        cifkey = ls_
      RECEIVING
        cifref = lo_cif
      EXCEPTIONS
        OTHERS = 1.
    IF sy-subrc <> 0.
      " Return an error message if the class cannot be found
      "APPEND |Class { iv_ } not found| TO rt_.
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

      WHEN seoc_clstype_class.
        lo_cls ?= lo_cif.
        "Append lines of source code from various sections of the class
*        APPEND LINES OF get_src_of( lo_cls->class_pool ) TO rt_.

        APPEND LINES OF get_src_of( lo_cls->locals_old        ) TO rt_.
        APPEND LINES OF get_src_of( lo_cls->locals_def        ) TO rt_.
        APPEND LINES OF get_src_of( lo_cls->locals_imp        ) TO rt_.

        APPEND LINES OF get_src_of( lo_cls->macros            ) TO rt_.

        rt_ = filter_out_technical_comments(
          it_        = rt_
          iv_pattern = '*"*'
        ).

        APPEND LINES OF get_src_of( lo_cls->public_section    ) TO rt_.
        APPEND LINES OF get_src_of( lo_cls->protected_section ) TO rt_.
        APPEND LINES OF get_src_of( lo_cls->private_section   ) TO rt_.

*        APPEND LINES OF get_src_of( lo_cls->type_dep         ) TO rt_. "?
        IF et_test IS REQUESTED.
          APPEND LINES OF get_src_of( lo_cls->tests           ) TO et_test. "?
        ENDIF.
        IF ev_test IS REQUESTED.
          data(lt_test) = get_src_of( lo_cls->tests           ).
          ev_test = zcl_llm=>tab_to_string( lt_test ).
        ENDIF.
        IF ev_desc IS REQUESTED.
*           APPEND LINES OF get_src_of( lo_cls->tests           ) TO et_test. "?
          "ev_desc = get_doc( lv_ ).
          ev_desc = get_doc( CONV #( lo_cls->class_pool ) ).
        ENDIF.

* inject enhanced data:

*
        IF rt_ IS NOT INITIAL.
          APPEND `ENDCLASS. ` TO rt_.
          APPEND || TO rt_.
          APPEND |CLASS { lv_ } IMPLEMENTATION.| TO rt_.
        ENDIF.
* method implementation
        "adjust below code as above:
        " Append lines of source code from all method includes
        DATA(lt_include) = lo_cls->get_all_method_includes( ).
        LOOP AT lt_include REFERENCE INTO DATA(lr_include).
          APPEND LINES OF get_src_of( lr_include->incname ) TO rt_.
        ENDLOOP.
        IF rt_ IS NOT INITIAL.
          APPEND `ENDCLASS. ` TO rt_.
        ENDIF.
*--------------------------------------------------------------------*
        IF ev_public IS REQUESTED.
          DATA(lt_public) = get_src_of( lo_int->public_section ).
          ev_public = zcl_llm=>tab_to_string( lt_public ).
        ENDIF.

        IF ev_definition IS REQUESTED.
          lt_public          = get_src_of( lo_cls->public_section ).
          DATA(lt_protected) = get_src_of( lo_cls->protected_section ).
          DATA(lt_private)  = get_src_of( lo_cls->private_section ).
          ev_definition = zcl_llm=>tab_to_string( lt_public    ) && zif_llm=>cr_lf &&
                          zcl_llm=>tab_to_string( lt_protected ) && zif_llm=>cr_lf &&
                          zcl_llm=>tab_to_string( lt_private   ) && zif_llm=>cr_lf.
        ENDIF.
        IF ev_implementation IS REQUESTED.
          DATA lt_impl TYPE zcl_llm=>string_t.
          LOOP AT lt_include REFERENCE INTO lr_include.
            APPEND LINES OF get_src_of( lr_include->incname ) TO lt_impl.
          ENDLOOP.
          ev_implementation = zcl_llm=>tab_to_string( lt_impl ).
        ENDIF.

    ENDCASE.

  ENDMETHOD.


  METHOD get_src_deep.
    " Incl Obj:     METH / GET_SRC
    " Incl Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Include:             ZCL_LLM_00_YAAC_CTX_CLAS======CM005
    " Main:                ZCL_LLM_00_YAAC_CTX_CLAS======CP
*DA	SY
*DA	SY\DA:SUBRC
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IT_
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IV_PATTERN
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:ET_TEST
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:EV_DESC
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:IV_
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:RT_
*ME	CL_OO_INCLUDE_NAMING\ME:GET_INSTANCE_BY_CIFKEY
*ME	IF_OO_CLASS_INCL_NAMING\ME:GET_ALL_METHOD_INCLUDES
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC_OF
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

*    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
*          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
*          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.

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
            it_       = lt_def_int
            iv_method = lv_interface_method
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
    " Incl Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Include:             ZCL_LLM_00_YAAC_CTX_CLAS======CM005
    " Main:                ZCL_LLM_00_YAAC_CTX_CLAS======CP
*DA	SY
*DA	SY\DA:SUBRC
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IT_
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS\DA:IV_PATTERN
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:ET_TEST
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:EV_DESC
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:IV_
*DA	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC\DA:RT_
*ME	CL_OO_INCLUDE_NAMING\ME:GET_INSTANCE_BY_CIFKEY
*ME	IF_OO_CLASS_INCL_NAMING\ME:GET_ALL_METHOD_INCLUDES
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:FILTER_OUT_TECHNICAL_COMMENTS
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_DOC
*ME	ZCL_LLM_00_YAAC_CTX_CLAS\ME:GET_SRC_OF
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

*    DATA: lv_case1 TYPE string VALUE `Z.*\\TY:.*\\IN:.*\\ME:.*`,
*          lv_case2 TYPE string VALUE `Z.*\\IN:.*\\ME:.*`,
*          lv_case3 TYPE string VALUE `Z.*\\ME:.*`.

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


  METHOD scan_for_ext_dat_deps.
  ENDMETHOD.


  METHOD scan_for_ext_src_deps.

    " Incl Obj:     METH / SCAN_FOR_EXT_SRC_DEPS
    " Incl Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Obj:     CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Main Enc Obj: CLAS / ZCL_LLM_00_YAAC_CTX_CLAS
    " Include:             ZCL_LLM_00_YAAC_CTX_CLAS======CM00F
    " Main:                ZCL_LLM_00_YAAC_CTX_CLAS======CP

    TYPES: ttr_name TYPE RANGE OF wbcrossgt-name.
    DATA(ltr_name) = VALUE ttr_name(
"     ( sign = 'I' option = 'NP' low = |{ ms_-i-enclosing_obj_name }*| )
      ( sign = 'I' option = 'NP' low = |{ ms_-i-enclosing_obj_name }\\ME:{ ms_-i-obj_name }*| )
    ).

    SELECT *
      FROM wbcrossgt
      WHERE include = @mv_incl AND
            otype   = 'ME' AND
            name    IN @ltr_name
      INTO TABLE @rt_.

*    LOOP AT lt_ REFERENCE INTO DATA(lr_).
*      SPLIT lr_->name AT '\' INTO lr_->name DATA(lv_tail).
*    ENDLOOP.

  ENDMETHOD.
ENDCLASS.
