CLASS zcl_llm_00_yaac_parser_enh DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES:
      completion_results TYPE STANDARD TABLE OF scc_completion WITH DEFAULT KEY .
    TYPES:
      BEGIN OF ts_completion_value,
        kind       TYPE scc_kind,
        identifier TYPE scc_identifier,
        valuetext  TYPE scc_valueliteral,
      END   OF ts_completion_value .
    TYPES:
      tt_completion_value TYPE SORTED TABLE OF ts_completion_value
                                    WITH UNIQUE KEY kind identifier .
    TYPES:
      BEGIN OF ts_max_items,
        prefix_len TYPE i,
        max_main   TYPE i,
        max_second TYPE i,
      END   OF ts_max_items .
    TYPES:
      tt_max_items TYPE SORTED TABLE OF ts_max_items
                                 WITH UNIQUE KEY prefix_len .
    TYPES:
      BEGIN OF t_user_settings,
        keywords_lower_case   TYPE abap_bool,
        identifier_lower_case TYPE abap_bool,
        func_default_actparam TYPE abap_bool,
        func_without_others   TYPE abap_bool,
        meth_default_actparam TYPE abap_bool,
        meth_without_others   TYPE abap_bool,
        meth_with_try         TYPE abap_bool,
        meth_func_call        TYPE abap_bool,
        with_descr            TYPE abap_bool,
        line_size             TYPE i,
      END   OF t_user_settings .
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
    CLASS-METHODS calculate_completion_results
      IMPORTING
        VALUE(ypos)          TYPE i
        VALUE(xpos)          TYPE i
        VALUE(beg_ypos)      TYPE i
        VALUE(beg_xpos)      TYPE i
        !sourceline          TYPE string
        !includename         TYPE syrepid
        !mainprogname        TYPE syrepid OPTIONAL
        !real_ypos           TYPE i DEFAULT -1
        !real_xpos           TYPE i DEFAULT -1
        !real_beg_xpos       TYPE i DEFAULT -1
        !dialog_allowed      TYPE abap_bool DEFAULT abap_false
        !with_f4search_items TYPE abap_bool DEFAULT abap_true
      CHANGING
        !incl_source         TYPE sourcetable OPTIONAL
        !compl_result        TYPE completion_results OPTIONAL
        !compl_values        TYPE tt_completion_value OPTIONAL
      EXCEPTIONS
        skip .
    CLASS-METHODS calculate_quickinfo_result
      IMPORTING
        VALUE(kind)       TYPE i
        VALUE(identifier) TYPE string
      EXPORTING
        !help_text        TYPE string
        !success          TYPE abap_bool .
    CLASS-METHODS calculate_insertion_result
      IMPORTING
        VALUE(kind)       TYPE i
        VALUE(identifier) TYPE string
        VALUE(pattern)    TYPE abap_bool DEFAULT abap_false
        !settings         TYPE t_user_settings
        !dialog_allowed   TYPE abap_bool DEFAULT abap_false
      EXPORTING
        !compl_text       TYPE rswsourcet
        VALUE(beg_xpos)   TYPE i
        VALUE(success)    TYPE abap_bool .
    CLASS-METHODS calculate_element_info
      IMPORTING
        VALUE(ypos)     TYPE i
        VALUE(xpos)     TYPE i
        VALUE(beg_ypos) TYPE i
        VALUE(beg_xpos) TYPE i
        !sourceline     TYPE string
        !includename    TYPE syrepid
        !mainprogname   TYPE syrepid OPTIONAL
      EXPORTING
        !element        TYPE REF TO cl_abap_cc_prog_object
      CHANGING
        !incl_source    TYPE sourcetable OPTIONAL
      EXCEPTIONS
        empty_mainprog
        scan_error
        invalid_position
        source_not_included
        incomplete_result .
    CLASS-METHODS is_active
      RETURNING
        VALUE(rv_) TYPE sap_bool .
    CLASS-METHODS get_normed_source
      IMPORTING
        !mainsource       TYPE sourcetable
        !statement        TYPE string OPTIONAL
        VALUE(beg_ypos)   TYPE i OPTIONAL
        VALUE(beg_xpos)   TYPE i OPTIONAL
        VALUE(compl_ypos) TYPE i
        VALUE(compl_xpos) TYPE i
      EXPORTING
        !normed_source    TYPE string
        VALUE(ypos)       TYPE i
        VALUE(xpos)       TYPE i
      CHANGING
        !includesource    TYPE sourcetable
        !m_inclname       TYPE syrepid
        !m_mainprog       TYPE syrepid
        !m_repl_source    TYPE sreptab
      EXCEPTIONS
        empty_mainprog
        scan_error
        invalid_position
        source_not_included .
    CLASS-METHODS get_new_yaac
      RETURNING
        VALUE(ro_) TYPE REF TO zif_llm_00_yaac_ae .
    CLASS-METHODS is_normed_source_active
      RETURNING
        VALUE(rv_) TYPE sap_bool .
  PROTECTED SECTION.

    CLASS-DATA go_ TYPE REF TO zif_llm_00_yaac_ae .
    DATA mo_ TYPE REF TO zif_llm_00_yaac_ae .
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_LLM_00_YAAC_PARSER_ENH IMPLEMENTATION.


  METHOD calculate_completion_results.
    IF NOT is_active( ).
      RETURN.
    ENDIF.

    IF go_ IS NOT BOUND.
      go_ = get_new_yaac( ).
    ENDIF.
    go_->completion(
      EXPORTING
        ypos                = ypos
        xpos                = xpos
        beg_ypos            = beg_ypos
        beg_xpos            = beg_xpos
        sourceline          = sourceline
        includename         = includename
        mainprogname        = mainprogname
        real_ypos           = real_ypos
        real_xpos           = real_xpos
        real_beg_xpos       = real_beg_xpos
        dialog_allowed      = dialog_allowed
        with_f4search_items = with_f4search_items
      CHANGING
        compl_result        = compl_result
        compl_values        = compl_values
        incl_source         = incl_source
      EXCEPTIONS
        skip                = 1
        OTHERS              = 2
    ).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

  ENDMETHOD.


  METHOD calculate_element_info.
    IF NOT is_active( ).
      RETURN.
    ENDIF.
** calculate completion position for current statement
*    DATA compl_ypos TYPE i.
*    DATA compl_xpos TYPE i.
*
*    compl_ypos = ypos - beg_ypos + 1.
*    IF compl_ypos = 1.
*      compl_xpos = xpos - beg_xpos + 1.
*    ELSE.
*      compl_xpos = xpos.
*    ENDIF.
*
** call short-cut code completion
** in order to deliver a quick result for all argument position in statements
** that refers only to repositories like function module repository or
** messages
*    DATA symbtab_needed TYPE abap_bool VALUE abap_true.
*
*    IF incl_source IS NOT SUPPLIED.
*      get_completion_result(
*        EXPORTING
*          program       = space
*          prog_src      = sourceline
*          row           = compl_ypos
*          column        = compl_xpos
*          mode          = c_compl_mode-codeinfo
*        IMPORTING
*          compl_result  = m_compl_result
*          extern_reqs   = m_repos_requests
*          symtab_needed = symbtab_needed
*      ).
*    ENDIF.
*
*    IF symbtab_needed = abap_true OR m_texts IS INITIAL.
*      IF incl_source IS NOT SUPPLIED.
*        RAISE incomplete_result.
*      ELSE.
**     detailed analysis necessary since completion position refers to symbol table
*        DATA: read_prog_properties TYPE abap_bool VALUE abap_false,
*              newmainprog          TYPE syrepid.
*
*        IF includename IS INITIAL.
**       edit control has no include name => must be WebDynpro, BSP or something else
*          IF m_inclname IS INITIAL.
**         pseudo main source was not yet provided => build up context
*            IF m_context_provider IS NOT INITIAL.
*              m_context_provider->get_context(
*                IMPORTING
*                  includename   = m_inclname
*                  contextsource = m_mainsrc
*              ).
*            ENDIF.
*          ENDIF.
*        ELSEIF m_mainprog IS INITIAL      OR
*               m_mainprog <> mainprogname OR
*               m_inclname <> includename.
**       read properties of mainprogram if still undetermined or
**                                      include/program has changed
*          m_inclname = includename.
*
*          DATA mainprogs TYPE TABLE OF progname.
*
*          IF mainprogname IS SUPPLIED AND
*             mainprogname IS NOT INITIAL.
*            newmainprog = mainprogname.
*          ELSE.
**         RS_GET_MAINPROGRAMS is wrong/inefficient for type-pools, interface-pools
*            IF includename(3) = '%_C'.
*              newmainprog = includename.
*            ELSEIF includename+30(2) = 'IU'.
*              CONCATENATE includename(31) 'P' INTO newmainprog.
*            ELSE.
*              CALL FUNCTION 'RS_GET_MAINPROGRAMS'
*                EXPORTING
*                  dialog       = space
*                  name         = includename
*                TABLES
*                  mainprograms = mainprogs
*                EXCEPTIONS
*                  OTHERS       = 1.
*              IF sy-subrc <> 0 OR lines( mainprogs ) = 0.
**           main program cannot be determined
**           => run completion just on current include
*                newmainprog = includename.
*              ELSE.
*                newmainprog = mainprogs[ 1 ].
*              ENDIF.
*            ENDIF.
*          ENDIF.
*          read_prog_properties = abap_true.
*          IF m_mainprog IS NOT INITIAL AND m_mainprog <> newmainprog.
*            internal_reset( ).
*          ENDIF.
*          m_mainprog = newmainprog.
*        ELSE.
**       validate main program is up-to-date by checking timestamp
**       TODO
*        ENDIF.
*
**     read program properties
*        IF read_prog_properties = abap_true.
*          CLEAR: m_srcdate, m_srctime, m_ccimp_required, m_texts, m_message_id.
*
*          DATA: lastdate TYPE d,
*                lasttime TYPE t.
**       select I and A entry, take maximum
*          SELECT subc udat utime rload FROM reposrc
*                 INTO (m_progtype, lastdate, lasttime, m_masterlang)
*                 WHERE progname = m_mainprog.
*            IF lastdate > m_srcdate.
*              m_srcdate = lastdate.
*            ENDIF.
*            IF lasttime > m_srctime.
*              m_srctime = lasttime.
*            ENDIF.
*          ENDSELECT.
*
*          IF m_mainprog <> m_inclname.
**         read source of main program
*            READ REPORT m_mainprog INTO m_mainsrc.
*          ENDIF.
**       compose main program
*          me->compose_includes(
*            EXPORTING
*              programtype = m_progtype
*              mainprogram = m_mainprog
*            CHANGING
*              include     = m_inclname
*              source      = m_mainsrc
*          ).
*        ENDIF. " main program determined
*
**     for source-based class builder or AiE class source ...
*        IF m_progtype = progtype_class AND m_inclname+30 = 'CS' AND
*           m_ccimp_required = abap_true.
**       ... add INCLUDE statement for CCIMP include
*          DATA(implstart) = get_implementation_start( incl_source ).
*          IF implstart > 0.
*            ASSIGN incl_source[ implstart - 1 ] TO FIELD-SYMBOL(<implline>).
*            <implline> = |{ <implline> } INCLUDE { m_inclname(30) }CCIMP.|.
*          ENDIF.
*        ENDIF.
*
**     compose single source code
*        get_normed_source(
*          EXPORTING
*            mainsource          = m_mainsrc
*            statement           = sourceline
*            beg_ypos            = beg_ypos
*            beg_xpos            = beg_xpos
*            compl_ypos          = ypos
*            compl_xpos          = xpos
*          IMPORTING
*            normed_source       = DATA(normed_source)
*            ypos                = compl_ypos
*            xpos                = compl_xpos
*          CHANGING
*            includesource       = incl_source
*          EXCEPTIONS
*            empty_mainprog      = 1
*            scan_error          = 2
*            invalid_position    = 3
*            source_not_included = 4
*        ).
*
*        IF sy-subrc = 0.
**       call detailed code completion
*          get_completion_result(
*            EXPORTING
*              program      = m_mainprog
*              prog_src     = normed_source
*              row          = compl_ypos
*              column       = compl_xpos
*              mode         = c_compl_mode-codeinfo
*            IMPORTING
*              compl_result = m_compl_result
*              extern_reqs  = m_repos_requests
*          ).
*
**       set begin of expression
*          DATA(prev_space_pos) = find( val = sourceline sub = ` ` occ = -1 ).
*          IF prev_space_pos >= 0.
*            m_beg_token_xpos = compl_xpos - ( strlen( sourceline ) - prev_space_pos ) + 1.
*          ELSE.
*            m_beg_token_xpos = m_beg_xpos.
*          ENDIF.
*        ENDIF.
*      ENDIF.
*    ENDIF.
*
** add entries from repositories
*    get_repository_result( NEW cl_abap_cc_repository_info( ) ).
*
** read result
*    LOOP AT m_compl_result ASSIGNING FIELD-SYMBOL(<found_progobj>).
*      AT NEW kind.
*        IF strlen( <found_progobj>-identifier ) = <found_progobj>-prefixlength OR
*           <found_progobj>-identifier+<found_progobj>-prefixlength(1) CA '<>-=~*'.
**       create element object model
*          element = get_element_info(
*                      kind       = CONV i( <found_progobj>-kind )
*                      identifier = CONV string( <found_progobj>-identifier )
*                    ).
*          RETURN.
*        ENDIF.
*      ENDAT.
*    ENDLOOP.

  ENDMETHOD.


  METHOD calculate_insertion_result.
    IF NOT is_active( ).
      RETURN.
    ENDIF.
    IF go_ IS NOT BOUND.
      go_  = get_new_yaac( ).
    ENDIF.
    go_->insertion(
      EXPORTING
        kind           = kind
        identifier     = identifier
        pattern        = pattern
        settings       = settings
        dialog_allowed = dialog_allowed
      IMPORTING
        compl_text     = compl_text
        beg_xpos       = beg_xpos
        success        = success
    ).
    RETURN.
*    success = abap_true.
*    DATA sycontext TYPE i.
** init success state
*    success = abap_false.
*    CLEAR compl_text.
*
** find entry in result set
*    READ TABLE m_compl_result WITH TABLE KEY  ##WARN_OK
*                                kind       = kind
*                                identifier = identifier
*                              INTO DATA(compl_item).
*
*    IF sy-subrc <> 0 OR compl_item-grade = 2. " not found or insert is not allowed
*      RETURN.
*    ENDIF.
*
** handle F4 request
*    IF compl_item-is_meta = sccmp_f4_meta.
**   find corresponding completion request
*      ASSIGN m_repos_requests[ compl_item-prop1 ] TO FIELD-SYMBOL(<request>).
*      IF sy-subrc = 0 AND dialog_allowed = abap_true.
*        m_repository->call_f4_help(
*                        EXPORTING
*                          role   = compl_item-role
*                          prefix = <request>-prefix
*                        IMPORTING
*                          result = compl_item-identifier
*                        EXCEPTIONS
*                          OTHERS = 1 ).
*
*        IF sy-subrc <> 0.
*          RETURN. " request canceled
*        ENDIF.
*        identifier = compl_item-identifier.
*        compl_item-prefixlength = strlen( <request>-prefix ).
*        compl_item-syntcntxt = <request>-syntcntxt.
*      ELSE.
*        RETURN. " not found or no dialog possible
*      ENDIF.
*    ENDIF.
*
** create insertion pattern
*    sycontext = compl_item-syntcntxt.
*    beg_xpos = m_xpos - compl_item-prefixlength.
*
*    IF sycontext <> sccmp_cxt_none AND
*       ( compl_item-is_meta = sccmp_insert_meta OR pattern = abap_true ).
*
**   adapt begin column for method calls as expression
*      IF sycontext = sccmp_cxt_call_meth_func AND
*         m_beg_token_xpos > 0.
*        m_beg_xpos = m_beg_token_xpos.
*      ENDIF.
*
**   get details from symbol table
*      cl_abap_parser=>get_completion_details(
*      EXPORTING
*        kind        = kind
*        identifier  = identifier
*        maxgrade    = 3             " 2nd Level Needed to get Constants
*      IMPORTING
*        fullname    = DATA(fullname)
*        shorttext   = DATA(shorttext)
*        pattern     = sycontext
*        depentities = DATA(details) ).
*
**   get short text according fullname
*      lcl_short_text=>get_text(
*        EXPORTING fullname  = fullname
*        IMPORTING shorttext = DATA(l_shorttext) ).
*      shorttext = l_shorttext.
*
**   identifiers are passed in upper case from kernel
*      IF sycontext <> sccmp_cxt_call_function AND
*         kind      <> sccmp_cat_keyword       AND
*         settings-identifier_lower_case = abap_true.
*        TRANSLATE identifier TO LOWER CASE.
*      ENDIF.
*
*      DATA method_name TYPE string.
*      CASE sycontext.
*        WHEN sccmp_cxt_create_object OR
*             sccmp_cxt_create_new_object.
*          method_name = 'METHOD_FORMATTING'.
*        WHEN sccmp_cxt_create_new OR
*             sccmp_cxt_create_value.
*          method_name = 'VALUE_FORMATTING'.
*        WHEN sccmp_cxt_call_meth_stat_long OR
*             sccmp_cxt_call_meth_stat_short OR
*             sccmp_cxt_call_meth_dyna OR
*             sccmp_cxt_call_meth_func.
*          IF kind = sccmp_cat_method.
*            method_name = 'METHOD_FORMATTING'.
*          ENDIF.
*        WHEN sccmp_cxt_raise_event.
*          method_name = 'EVENT_FORMATTING'.
*        WHEN sccmp_cxt_raise_exception.
*          method_name = 'EXCEPTION_FORMATTING'.
*        WHEN sccmp_cxt_call_function.
*          method_name = 'FUNCTION_FORMATTING'.
*        WHEN sccmp_cxt_perform.
*          method_name = 'FORM_FORMATTING'.
*        WHEN sccmp_cxt_textelement_literal.
*          ASSIGN details[ 1 ] TO FIELD-SYMBOL(<details>).
*          IF <details> IS ASSIGNED.
*            read_textelement( EXPORTING textid = <details>-identifier
*                              IMPORTING value = DATA(textvalue) ).
*            IF textvalue IS NOT INITIAL.
*              beg_xpos = beg_xpos - strlen( <details>-valuetext ) - 1.
*              compl_text = VALUE #( ( textvalue && '(' && identifier && ')' ) ).
*            ENDIF.
*          ENDIF.
*        WHEN sccmp_cxt_call_db_procedure.
*          method_name = 'DB_PROCEDURE_FORMATTING'.
*      ENDCASE.
*
*      IF method_name IS NOT INITIAL.
*        TRY.
*            CALL METHOD lcl_enhanced_code_insertion=>(method_name)
*              EXPORTING
*                call_type  = sycontext
*                datatype   = kind
*                patternkey = identifier
*                shorttext  = shorttext
*                fullname   = fullname
*                beg_xpos   = m_beg_xpos
*                details    = details
*                settings   = settings
*              CHANGING
*                compl_text = compl_text.
*          CATCH cx_sy_dyn_call_error.                   "#EC NO_HANDLER
*        ENDTRY.
*      ENDIF.
*    ENDIF.
*
** handle insert pattern for keyword dialogs
*    IF dialog_allowed = abap_true AND compl_item-kind = sccmp_cat_keyword.
*      CASE compl_item-identifier.
*        WHEN 'TYPES'.
*          CALL FUNCTION 'SRCC_TYPE_DIALOG'
*            IMPORTING
*              source = compl_text.
*        WHEN 'MESSAGE'.
*          CALL FUNCTION 'SRCC_MESSAGE_DIALOG'
*            IMPORTING
*              source = compl_text.
*        WHEN 'WRITE' OR 'WRITE /'.
*          CALL FUNCTION 'CREATE_WRITE_STATEMENT'
*            TABLES
*              buffer    = compl_text
*            EXCEPTIONS
*              cancelled = 0.
*      ENDCASE.
*    ENDIF.
*
** handle simple identifier insert or insert of keywords
*    IF compl_text IS INITIAL.
*      IF compl_item-kind = sccmp_cat_keyword.
**     simple keyword
*        IF settings-keywords_lower_case = abap_true.
*          TRANSLATE compl_item-identifier TO LOWER CASE.
*        ENDIF.
*      ELSE.
**     handle rest (simple identifiers)
*        IF settings-identifier_lower_case = abap_true AND
*           compl_item-kind <> sccmp_cat_function. " function module name remains in upper case
*          TRANSLATE compl_item-identifier TO LOWER CASE.
*        ENDIF.
*      ENDIF.
**   add to result
*      APPEND compl_item-identifier TO compl_text.
*    ENDIF.
*
** set success
*    success = abap_true.

  ENDMETHOD.


  METHOD calculate_quickinfo_result.
    IF NOT is_active( ).
      RETURN.
    ENDIF.

    IF go_ IS NOT BOUND.
      go_ = get_new_yaac( ).
    ENDIF.
    go_->quickinfo(
      EXPORTING
        kind       = kind       " Namespace of Completion Entity
        identifier = identifier " Name of Completion Entry
      IMPORTING
        help_text  = help_text  " Quick Info Text
        success    = success    " Text filled?
    ).
** init success state
*    success = abap_false.
*    CLEAR help_text.
*
*    TRY.
*        DATA(compl_item) = m_compl_result[ kind = kind identifier = identifier ] ##WARN_OK.
*      CATCH cx_sy_itab_line_not_found.
*        RETURN.  " entry not found
*    ENDTRY.
*
*    IF compl_item-is_meta = sccmp_true.
**   fill quick info for F4 search meta entry
*      DATA(len) = strlen( compl_item-identifier ) - 5.
*      IF len > 0.
*        help_text = |\\b { TEXT-300 }:\\b0 { TEXT-301 }| &
*                    | { compl_item-identifier+1(len) }|.
*      ENDIF.
*    ELSE.
**   get details of entitiy from symbol table
*      cl_abap_parser=>get_completion_details(
*        EXPORTING
*          maxgrade    = 6
*          kind        = kind
*          identifier  = identifier
*        IMPORTING
*          shorttext   = DATA(infotext)
*          fullname    = DATA(fullname)
*          depentities = DATA(l_details)
*      ).
*
**   get short text according fullname
*      lcl_short_text=>get_text(
*        EXPORTING fullname  = fullname
*        IMPORTING shorttext = DATA(l_shorttext)
*      ).
*      infotext = l_shorttext.
*
**   current completion entry is first entry in details table
**   => re-read for up-to-date properties
*      FIELD-SYMBOLS <complitem> TYPE scc_detailed_completion-completion.
*      ASSIGN l_details[ 1 ] TO FIELD-SYMBOL(<details>).
*      IF sy-subrc = 0.
*        ASSIGN <details>-completion TO <complitem>.
*      ELSE.
*        ASSIGN compl_item TO <complitem>.
*      ENDIF.
*
*      DATA method_name TYPE string.
*      CASE kind.
*        WHEN sccmp_cat_method.
*          method_name = 'METHOD_FORMATTING'.
*        WHEN sccmp_cat_field.
*          method_name = 'FIELD_FORMATTING'.
*        WHEN sccmp_cat_type.
*          method_name = 'TYPE_FORMATTING'.
*        WHEN sccmp_cat_event.
*          method_name = 'EVENT_FORMATTING'.
*        WHEN sccmp_cat_form.
*          method_name = 'FORM_FORMATTING'.
*        WHEN sccmp_cat_function.
*          method_name = 'FUNCTION_FORMATTING'.
*        WHEN sccmp_cat_exception.
*          method_name = 'EXCEPTION_FORMATTING'.
*        WHEN sccmp_cat_value.
*          method_name = 'TEXTELEMENT_FORMATTING'.
*          IF <details> IS ASSIGNED.
*            read_textelement( EXPORTING textid = <details>-identifier
*                              IMPORTING translation = DATA(textvalue)
*                                        length = DATA(length) ).
*            IF textvalue IS NOT INITIAL.
*              <details>-valuetext = textvalue.
*            ENDIF.
*            ASSIGN l_details[ 2 ] TO FIELD-SYMBOL(<typedetails>).
*            IF sy-subrc = 0.
*              <typedetails>-prop2 = length.
*            ENDIF.
*          ENDIF.
*        WHEN sccmp_cat_message.
*          method_name = 'MESSAGE_FORMATTING'.
*          ASSIGN compl_item TO <complitem>.
*          read_message_properties( EXPORTING message = <complitem>
*                                   IMPORTING shorttext = infotext
*                                             entry = DATA(entry) ).
*          l_details = VALUE #( ( entry ) ).
*        WHEN sccmp_cat_db_procedure.
*          method_name = 'DB_PROCEDURE_FORMATTING'.
*        WHEN sccmp_cat_keyword.
*          method_name = 'KEYWORD_FORMATTING'.
*        WHEN OTHERS.
*          CLEAR method_name.
*      ENDCASE.
*
*      IF method_name IS NOT INITIAL.
*        TRY.
**         fill quick info for entity
*            CALL METHOD lcl_enhanced_quick_info=>(method_name)
*              EXPORTING
*                compl_item = <complitem>
*                shorttext  = infotext
*                fullname   = fullname
*                details    = l_details
*              CHANGING
*                help_text  = help_text.
*          CATCH cx_sy_dyn_call_error.                   "#EC NO_HANDLER
*        ENDTRY.
*        IF compl_item-is_meta = sccmp_insert_meta.
*          CONCATENATE '\b'
*           'Insert Pattern for'(600)
*           cl_abap_char_utilities=>newline
*           help_text INTO help_text.
*        ENDIF.
*      ENDIF.
*
*    ENDIF.
*
** set success
*    success = abap_true.

  ENDMETHOD.


  METHOD class_constructor.
    IF NOT is_active( ).
      RETURN.
    ENDIF.

    IF go_ IS NOT BOUND.
      go_ = zcl_llm_00_yaac=>new( ).
    ENDIF.
  ENDMETHOD.


  METHOD get_new_yaac.

    ro_ = zcl_llm_00_yaac=>new( ).

  ENDMETHOD.


  METHOD get_normed_source.

* cut input source
    DATA srcline TYPE string.
    SUBTRACT 1 FROM beg_xpos.
*  IF beg_ypos BETWEEN 1 AND lines( includesource ).
*    ASSIGN includesource[ beg_ypos ] TO FIELD-SYMBOL(<line>).
*    IF beg_xpos > 0 AND strlen( <line> ) >= beg_xpos.
*      srcline = <line>(beg_xpos).
*    ENDIF.
*    DELETE includesource FROM beg_ypos.
*    APPEND srcline TO includesource.
*  ENDIF.

* tokenize program source
    DATA: l_statements TYPE STANDARD TABLE OF sstmnt INITIAL SIZE 1000,
          l_tokens     TYPE STANDARD TABLE OF stokes INITIAL SIZE 3000,
          l_levels     TYPE STANDARD TABLE OF slevel,
          l_stmtendidx TYPE i,
          l_nlcnt      TYPE i,
          l_nlreq      TYPE i VALUE 1. " at least for leading dot

    FIELD-SYMBOLS:
          <scantoken>  LIKE LINE OF l_tokens.

**********************************************************************
* The kernel-defined SCAN additions WITH DECLARATIONS and WITH BLOCKS
* replace the former ABAP-defined filter (KEYWORDS FROM).
* The list of DECLARATIVE and BLOCK-BUILDING statements has to be
* maintained in ab_jscan().
**********************************************************************

    IF mainsource IS INITIAL.
*   scan current include
      SCAN ABAP-SOURCE  includesource
                TOKENS      INTO         l_tokens
                STATEMENTS  INTO         l_statements
                INCLUDE     PROGRAM FROM m_inclname
                FRAME       PROGRAM FROM m_mainprog
                WITH COMMENTS
                WITH DECLARATIONS
                WITH BLOCKS
                WITH INCLUDES.

      IF sy-subrc >= 4. " reject serious scanning errors
        RAISE scan_error.
      ENDIF.
      l_stmtendidx = lines( l_statements ).

    ELSE.
*   scan frame program and replace current include within

*   set replacing source
      DATA(edit_include_tab) = VALUE sreptab(
        ( LINES OF m_repl_source )
        ( name = m_inclname source = REF #( includesource ) ) ).

      SCAN ABAP-SOURCE  mainsource
                TOKENS      INTO l_tokens
                LEVELS      INTO l_levels
                STATEMENTS  INTO l_statements
                REPLACING   edit_include_tab
                INCLUDE PROGRAM FROM m_mainprog
                FRAME   PROGRAM FROM m_mainprog
                WITH COMMENTS
                WITH DECLARATIONS
                WITH BLOCKS
                WITH INCLUDES.

      IF sy-subrc >= 2. " reject empty include
        RAISE scan_error.
      ENDIF.

*   determine last statement of current include
      TRY.
          l_stmtendidx = l_levels[ name = m_inclname type = 'P' ]-to.
        CATCH cx_sy_itab_line_not_found.
          RAISE source_not_included.
      ENDTRY.

    ENDIF.

* assemble program source code
    normed_source = '.'. "c_stmt_terminator. " enable foremost ABAP doc comment
    LOOP AT l_statements ASSIGNING FIELD-SYMBOL(<statement>) TO l_stmtendidx.
      l_nlreq = 1.
      CASE <statement>-type.
        WHEN scan_stmnt_type-include. " skip include statements

        WHEN scan_stmnt_type-comment.
          LOOP AT l_tokens ASSIGNING <scantoken> FROM <statement>-from TO <statement>-to.
            IF strlen( <scantoken>-str ) < 2 OR <scantoken>-str(2) <> '"!'.
*           condense non-ABAP-Doc comments to newline
              CONCATENATE normed_source cl_abap_char_utilities=>newline INTO normed_source.
            ELSE.
              CONCATENATE normed_source <scantoken>-str cl_abap_char_utilities=>newline INTO normed_source.
            ENDIF.
            ADD 1 TO l_nlcnt.
            l_nlreq = 0.
          ENDLOOP.

        WHEN scan_stmnt_type-comment_in_stmnt.
*       support ABAPC doc in chained statements (SCAN does not indicate this, thus take all)
          LOOP AT l_tokens ASSIGNING <scantoken> FROM <statement>-from TO <statement>-to.
            IF strlen( <scantoken>-str ) >= 2 AND <scantoken>-str(2) = '"!'.
              CONCATENATE normed_source <scantoken>-str cl_abap_char_utilities=>newline INTO normed_source.
              ADD 1 TO l_nlcnt.
              l_nlreq = 0.
            ENDIF.
          ENDLOOP.

        WHEN OTHERS.
          LOOP AT l_tokens ASSIGNING <scantoken> FROM <statement>-from TO <statement>-to
                                                 WHERE type <> scan_token_type-comment.
*         skip string template literals with control characters
            IF <scantoken>-type = 'S' AND <scantoken>-str CA |\r\n\t|.
              CONTINUE.
            ENDIF.
            CONCATENATE normed_source <scantoken>-str INTO normed_source SEPARATED BY space.
          ENDLOOP.
          CONCATENATE normed_source '.' INTO normed_source. "c_stmt_terminator INTO normed_source.
      ENDCASE.
    ENDLOOP.

* new completion position is end of input string
    ypos = compl_ypos - beg_ypos + 1 + l_nlcnt + l_nlreq. " extra +1 for newline between normed src and stmnt
    IF compl_ypos = beg_ypos.
      xpos = compl_xpos - beg_xpos.                  " statement in same line; blanks at the beginning skipped
    ELSE.
      xpos = compl_xpos.                             " several lines; blanks kept
    ENDIF.

* append current statement
    IF l_nlreq = 1.
      CONCATENATE normed_source cl_abap_char_utilities=>newline statement INTO normed_source.
    ELSE.
      CONCATENATE normed_source statement INTO normed_source.
    ENDIF.

  ENDMETHOD.


  METHOD is_active.
    DATA(lo_tvarvc) = zcl_llm_00_tvarvc=>new_for_postfix( CONV #( sy-uname ) ).
    rv_ = lo_tvarvc->p( 'ZYAAC'  ).
  ENDMETHOD.


  METHOD is_normed_source_active.
    DATA(lo_tvarvc) = zcl_llm_00_tvarvc=>new_for_postfix( CONV #( sy-uname ) ).
    rv_ = lo_tvarvc->p( 'ZYAAC_NS'  ).
  ENDMETHOD.
ENDCLASS.
