*&---------------------------------------------------------------------*
*& Report ZLLM_00_DOC_BROWSER
*& Research Agent Document Browser - ALV based document management
*&---------------------------------------------------------------------*
REPORT zllm_00_doc_browser.

TABLES: sscrfields.

* Function keys for selection screen
SELECTION-SCREEN FUNCTION KEY 1.

* Selection screen definition
SELECTION-SCREEN BEGIN OF BLOCK b10 WITH FRAME TITLE TEXT-b10.
  PARAMETERS:     p_scope  TYPE char10 AS LISTBOX VISIBLE LENGTH 10 DEFAULT 'ALL'.
  SELECT-OPTIONS: s_sessid FOR ('ZLLM_00_DOCUMENT-SCOPE_ID') NO INTERVALS.
  SELECT-OPTIONS: s_name   FOR ('ZLLM_00_DOCUMENT-NAME') NO INTERVALS.
  SELECT-OPTIONS: s_type   FOR ('ZLLM_00_DOCUMENT-DOC_TYPE') NO INTERVALS.
  SELECT-OPTIONS: s_cat    FOR ('ZLLM_00_DOCUMENT-CATEGORY') NO INTERVALS.
  SELECT-OPTIONS: s_user   FOR sy-uname NO INTERVALS.
  PARAMETERS:     p_max    TYPE i DEFAULT 100.
SELECTION-SCREEN END OF BLOCK b10.

* ALV layout parameter
PARAMETERS: p_layout TYPE salv_s_layout_info-layout.

* Global variables
DATA: go_log TYPE REF TO zcl_blog.

*----------------------------------------------------------------------*
* Main Application Class
*----------------------------------------------------------------------*
CLASS lcl_app DEFINITION CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES: BEGIN OF ts_alv,
             doc_id       TYPE sysuuid_c32,
             scope        TYPE string,
             scope_id     TYPE string,
             name         TYPE string,
             doc_type     TYPE string,
             category     TYPE string,
             content_size TYPE i,
             created_by   TYPE syuname,
             created_at   TYPE timestampl,
           END OF ts_alv.
    TYPES: tt_alv TYPE TABLE OF ts_alv WITH DEFAULT KEY.

    CLASS-METHODS new
      IMPORTING io_log     TYPE REF TO zcl_blog
      RETURNING VALUE(ro_) TYPE REF TO lcl_app.

    METHODS run RAISING zcx_s.

    " Event handlers
    METHODS on_hotspot_click FOR EVENT hotspot_click OF cl_gui_alv_grid
      IMPORTING sender e_row_id e_column_id.
    METHODS on_toolbar FOR EVENT toolbar OF cl_gui_alv_grid
      IMPORTING e_object e_interactive.
    METHODS on_user_command FOR EVENT user_command OF cl_gui_alv_grid
      IMPORTING e_ucomm.
    METHODS on_double_click FOR EVENT double_click OF cl_gui_alv_grid
      IMPORTING e_row e_column es_row_no.
    METHODS on_f4_layout
      RETURNING VALUE(rv_) TYPE salv_s_layout_info-layout.

  PRIVATE SECTION.
    METHODS constructor IMPORTING io_log TYPE REF TO zcl_blog.
    METHODS get_data RETURNING VALUE(rt_) TYPE tt_alv.
    METHODS show_alv IMPORTING it_ TYPE tt_alv.
    METHODS view_document IMPORTING iv_doc_id TYPE sysuuid_c32 RAISING zcx_s.
    METHODS elevate_document IMPORTING iv_doc_id TYPE sysuuid_c32 RAISING zcx_s.
    METHODS goto_session IMPORTING iv_session_id TYPE string.

    DATA mo_log TYPE REF TO zcl_blog.
    DATA mo_alv TYPE REF TO zcl_eui_alv.
    DATA mt_alv TYPE tt_alv.
ENDCLASS.

CLASS lcl_app IMPLEMENTATION.
  METHOD new.
    ro_ = NEW #( io_log ).
  ENDMETHOD.

  METHOD constructor.
    mo_log = io_log.
  ENDMETHOD.

  METHOD run.
    mt_alv = get_data( ).
    show_alv( mt_alv ).
  ENDMETHOD.

  METHOD get_data.
    DATA(lo_store) = zcl_llm_00_doc_store=>get_instance( ).
    DATA lt_all TYPE zif_llm_00_doc_store=>tt_doc_meta.

    " Build filter
    DATA ls_filter TYPE zif_llm_00_doc_store=>ts_filter.
    IF s_name IS NOT INITIAL.
      ls_filter-name = s_name[ 1 ]-low.
    ENDIF.
    IF s_type IS NOT INITIAL.
      ls_filter-doc_type = s_type[ 1 ]-low.
    ENDIF.
    IF s_cat IS NOT INITIAL.
      ls_filter-category = s_cat[ 1 ]-low.
    ENDIF.
    IF s_user IS NOT INITIAL.
      ls_filter-created_by = s_user[ 1 ]-low.
    ENDIF.

    " Get by scope
    CASE p_scope.
      WHEN 'ALL' OR space.
        " All scopes - gather from all
        ls_filter-scope = zif_llm_00_doc_store=>c_scope_session.
        IF s_sessid IS NOT INITIAL.
          ls_filter-scope_id = s_sessid[ 1 ]-low.
        ENDIF.
        APPEND LINES OF lo_store->list( is_filter = ls_filter iv_max = p_max ) TO lt_all.

        ls_filter-scope = zif_llm_00_doc_store=>c_scope_user.
        ls_filter-scope_id = sy-uname.
        APPEND LINES OF lo_store->list( is_filter = ls_filter iv_max = p_max ) TO lt_all.

        ls_filter-scope = zif_llm_00_doc_store=>c_scope_global.
        ls_filter-scope_id = 'GLOBAL'.
        APPEND LINES OF lo_store->list( is_filter = ls_filter iv_max = p_max ) TO lt_all.

      WHEN 'SESSION'.
        ls_filter-scope = zif_llm_00_doc_store=>c_scope_session.
        IF s_sessid IS NOT INITIAL.
          ls_filter-scope_id = s_sessid[ 1 ]-low.
        ENDIF.
        lt_all = lo_store->list( is_filter = ls_filter iv_max = p_max ).

      WHEN 'USER'.
        ls_filter-scope = zif_llm_00_doc_store=>c_scope_user.
        ls_filter-scope_id = sy-uname.
        lt_all = lo_store->list( is_filter = ls_filter iv_max = p_max ).

      WHEN 'GLOBAL'.
        ls_filter-scope = zif_llm_00_doc_store=>c_scope_global.
        ls_filter-scope_id = 'GLOBAL'.
        lt_all = lo_store->list( is_filter = ls_filter iv_max = p_max ).
    ENDCASE.

    " Convert to ALV structure
    LOOP AT lt_all INTO DATA(ls_doc).
      APPEND VALUE #(
        doc_id       = ls_doc-doc_id
        scope        = ls_doc-scope
        scope_id     = ls_doc-scope_id
        name         = ls_doc-name
        doc_type     = ls_doc-doc_type
        category     = ls_doc-category
        content_size = ls_doc-content_size
        created_by   = ls_doc-created_by
        created_at   = ls_doc-created_at
      ) TO rt_.
    ENDLOOP.
  ENDMETHOD.

  METHOD show_alv.
    DATA(lt_cat) = VALUE lvc_t_fcat(
      ( fieldname = 'NAME'         coltext = 'Name'     col_pos = 1 outputlen = 40 hotspot = 'X' )
      ( fieldname = 'SCOPE'        coltext = 'Scope'    col_pos = 2 outputlen = 8 )
      ( fieldname = 'DOC_TYPE'     coltext = 'Type'     col_pos = 3 outputlen = 10 )
      ( fieldname = 'CATEGORY'     coltext = 'Category' col_pos = 4 outputlen = 12 )
      ( fieldname = 'CONTENT_SIZE' coltext = 'Size'     col_pos = 5 outputlen = 8 )
      ( fieldname = 'CREATED_BY'   coltext = 'Author'   col_pos = 6 outputlen = 12 )
      ( fieldname = 'CREATED_AT'   coltext = 'Created'  col_pos = 7 outputlen = 20 )
      ( fieldname = 'SCOPE_ID'     coltext = 'Scope ID' col_pos = 8 outputlen = 30 hotspot = 'X' )
      ( fieldname = 'DOC_ID'       coltext = 'Doc ID'   col_pos = 9 outputlen = 32 tech = 'X' )
    ).

    DATA(lt_toolbar) = VALUE ttb_button(
      ( function = 'ZREFRESH'  icon = icon_refresh   text = 'Refresh'  quickinfo = 'Refresh list' )
      ( function = 'ZSEP01'    butn_type = 3 )
      ( function = 'ZVIEW'     icon = icon_display   text = 'View'     quickinfo = 'View document content' )
      ( function = 'ZDOWNLOAD' icon = icon_export    text = 'Download' quickinfo = 'Download to local file' )
      ( function = 'ZSEP02'    butn_type = 3 )
      ( function = 'ZELEVATE'  icon = icon_overview  text = 'Elevate'  quickinfo = 'Promote to higher scope' )
      ( function = 'ZSEP03'    butn_type = 3 )
      ( function = 'ZGOSESS'   icon = icon_list      text = 'Session'  quickinfo = 'Go to source session' )
      ( function = 'ZSEP04'    butn_type = 3 )
      ( function = 'ZDELETE'   icon = icon_delete    text = 'Delete'   quickinfo = 'Delete selected document' )
    ).

    mo_alv = NEW #(
      ir_table       = REF #( mt_alv )
      it_mod_catalog = lt_cat
      it_toolbar     = lt_toolbar
      is_variant     = VALUE #(
        report  = sy-repid
        handle  = '0100'
        variant = p_layout
      )
    ).

    mo_alv->show( io_handler = me ).
  ENDMETHOD.

  METHOD on_double_click.
    TRY.
        DATA(lr_row) = REF #( mt_alv[ e_row-index ] OPTIONAL ).
        IF lr_row IS NOT BOUND.
          RETURN.
        ENDIF.
        view_document( lr_row->doc_id ).
      CATCH zcx_s INTO DATA(lx_err).
        mo_log->add( lx_err ).
    ENDTRY.
  ENDMETHOD.

  METHOD on_hotspot_click.
    DATA(lr_row) = REF #( mt_alv[ e_row_id-index ] OPTIONAL ).
    IF lr_row IS NOT BOUND.
      RETURN.
    ENDIF.

    CASE e_column_id.
      WHEN 'NAME'.
        TRY.
            view_document( lr_row->doc_id ).
          CATCH zcx_s INTO DATA(lx_err).
            mo_log->add( lx_err ).
        ENDTRY.
      WHEN 'SCOPE_ID'.
        " Navigate to session if SESSION scope
        IF lr_row->scope = 'SESSION'.
          goto_session( lr_row->scope_id ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD on_toolbar.
  ENDMETHOD.

  METHOD on_user_command.
    mo_alv->get_grid( )->get_selected_rows( IMPORTING et_index_rows = DATA(lt_sel) ).

    TRY.
        CASE e_ucomm.
          WHEN 'ZREFRESH'.
            mt_alv = get_data( ).
            mo_alv->get_grid( )->refresh_table_display( ).

          WHEN 'ZVIEW'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a document first' TYPE 'I'.
              RETURN.
            ENDIF.
            DATA(lr_row) = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
            IF lr_row IS NOT BOUND.
              RETURN.
            ENDIF.
            view_document( lr_row->doc_id ).

          WHEN 'ZDOWNLOAD'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a document first' TYPE 'I'.
              RETURN.
            ENDIF.
            lr_row = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
            IF lr_row IS NOT BOUND.
              RETURN.
            ENDIF.

            " Load and download
            DATA(lo_store) = zcl_llm_00_doc_store=>get_instance( ).
            DATA(ls_doc) = lo_store->load( lr_row->doc_id ).
            IF ls_doc-doc_id IS INITIAL.
              MESSAGE 'Document not found' TYPE 'I'.
              RETURN.
            ENDIF.

            " Determine extension
            DATA lv_ext TYPE string.
            CASE ls_doc-doc_type.
              WHEN 'markdown'. lv_ext = '.md'.
              WHEN 'json'.     lv_ext = '.json'.
              WHEN 'abap'.     lv_ext = '.abap'.
              WHEN 'csv'.      lv_ext = '.csv'.
              WHEN OTHERS.     lv_ext = '.txt'.
            ENDCASE.

            DATA lv_filename TYPE string.
            lv_filename = ls_doc-name && lv_ext.

            " Convert to xstring and download
            DATA(lv_xstring) = cl_abap_codepage=>convert_to( ls_doc-content ).
            DATA lt_solix TYPE solix_tab.
            APPEND VALUE #( line = lv_xstring ) TO lt_solix.

            cl_gui_frontend_services=>gui_download(
              EXPORTING
                bin_filesize = xstrlen( lv_xstring )
                filename     = lv_filename
                filetype     = 'BIN'
              CHANGING
                data_tab     = lt_solix
            ).
            MESSAGE |Document downloaded as { lv_filename }| TYPE 'S'.

          WHEN 'ZELEVATE'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a document first' TYPE 'I'.
              RETURN.
            ENDIF.
            lr_row = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
            IF lr_row IS NOT BOUND.
              RETURN.
            ENDIF.
            elevate_document( lr_row->doc_id ).

          WHEN 'ZGOSESS'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a document first' TYPE 'I'.
              RETURN.
            ENDIF.
            lr_row = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
            IF lr_row IS NOT BOUND.
              RETURN.
            ENDIF.
            IF lr_row->scope <> 'SESSION'.
              MESSAGE 'Only SESSION-scoped documents have a source session' TYPE 'I'.
              RETURN.
            ENDIF.
            goto_session( lr_row->scope_id ).

          WHEN 'ZDELETE'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a document first' TYPE 'I'.
              RETURN.
            ENDIF.
            lr_row = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
            IF lr_row IS NOT BOUND.
              RETURN.
            ENDIF.

            " Confirm deletion
            DATA lv_answer TYPE c LENGTH 1.
            CALL FUNCTION 'POPUP_TO_CONFIRM'
              EXPORTING
                titlebar              = 'Delete Document'
                text_question         = |Delete document "{ lr_row->name }"?|
                text_button_1         = 'Yes'
                text_button_2         = 'No'
                default_button        = '2'
                display_cancel_button = ' '
              IMPORTING
                answer                = lv_answer.

            IF lv_answer = '1'.
              lo_store = zcl_llm_00_doc_store=>get_instance( ).
              lo_store->delete( lr_row->doc_id ).
              mt_alv = get_data( ).
              mo_alv->get_grid( )->refresh_table_display( ).
              MESSAGE 'Document deleted' TYPE 'S'.
            ENDIF.

        ENDCASE.
      CATCH zcx_s INTO DATA(lx_err).
        mo_log->add( lx_err ).
        mo_log->display( ).
    ENDTRY.
  ENDMETHOD.

  METHOD view_document.
    DATA(lo_store) = zcl_llm_00_doc_store=>get_instance( ).
    DATA(ls_doc) = lo_store->load( iv_doc_id ).
    IF ls_doc-doc_id IS INITIAL.
      MESSAGE 'Document not found' TYPE 'I'.
      RETURN.
    ENDIF.

    " Build display header + content
    DATA lv_display TYPE string.
    lv_display = |# { ls_doc-name }\n\n|.
    lv_display = lv_display && |**Scope:** { ls_doc-scope } ({ ls_doc-scope_id })\n|.
    lv_display = lv_display && |**Type:** { ls_doc-doc_type }\n|.
    lv_display = lv_display && |**Category:** { ls_doc-category }\n|.
    IF ls_doc-description IS NOT INITIAL.
      lv_display = lv_display && |**Description:** { ls_doc-description }\n|.
    ENDIF.
    lv_display = lv_display && |**Created:** { ls_doc-created_at TIMESTAMP = ISO } by { ls_doc-created_by }\n|.
    lv_display = lv_display && |**Size:** { ls_doc-content_size } characters\n|.
    lv_display = lv_display && |\n---\n\n|.
    lv_display = lv_display && ls_doc-content.

    " Display as HTML (rendered markdown)
    DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( lv_display ).
    cl_demo_output=>set_mode( cl_demo_output=>html_mode ).
    cl_demo_output=>display_html( lv_html ).
  ENDMETHOD.

  METHOD elevate_document.
    DATA(lo_store) = zcl_llm_00_doc_store=>get_instance( ).
    DATA(ls_doc) = lo_store->load( iv_doc_id ).
    IF ls_doc-doc_id IS INITIAL.
      MESSAGE 'Document not found' TYPE 'I'.
      RETURN.
    ENDIF.

    " Check current scope
    IF ls_doc-scope = 'GLOBAL'.
      MESSAGE 'Document is already GLOBAL scope' TYPE 'I'.
      RETURN.
    ENDIF.

    " Determine target scope
    DATA lv_target TYPE string.
    DATA lv_answer TYPE c LENGTH 1.

    IF ls_doc-scope = 'SESSION'.
      " Can go to USER or GLOBAL
      CALL FUNCTION 'POPUP_TO_DECIDE'
        EXPORTING
          defaultoption = '1'
          textline1     = |Elevate "{ ls_doc-name }" from SESSION scope|
          textline2     = 'Choose target scope:'
          text_option1  = 'USER (personal)'
          text_option2  = 'GLOBAL (shared)'
          titel         = 'Elevate Document'
        IMPORTING
          answer        = lv_answer.

      CASE lv_answer.
        WHEN '1'. lv_target = 'USER'.
        WHEN '2'. lv_target = 'GLOBAL'.
        WHEN OTHERS. RETURN.
      ENDCASE.
    ELSE.
      " USER can only go to GLOBAL
      lv_target = 'GLOBAL'.
      CALL FUNCTION 'POPUP_TO_CONFIRM'
        EXPORTING
          titlebar              = 'Elevate to GLOBAL'
          text_question         = |Elevate "{ ls_doc-name }" to GLOBAL scope?|
          text_button_1         = 'Yes'
          text_button_2         = 'No'
          default_button        = '2'
          display_cancel_button = ' '
        IMPORTING
          answer                = lv_answer.
      IF lv_answer <> '1'.
        RETURN.
      ENDIF.
    ENDIF.

    " Perform elevation
    TRY.
        DATA(lv_new_id) = lo_store->elevate(
          iv_doc_id    = iv_doc_id
          iv_new_scope = lv_target ).
        MESSAGE |Document elevated to { lv_target } (new ID: { lv_new_id(8) }...)| TYPE 'S'.
        mt_alv = get_data( ).
        mo_alv->get_grid( )->refresh_table_display( ).
      CATCH cx_root INTO DATA(lx_err).
        MESSAGE lx_err->get_text( ) TYPE 'E'.
    ENDTRY.
  ENDMETHOD.

  METHOD goto_session.
    " Navigate to session browser with session filter
    SUBMIT zllm_00_session_browser AND RETURN.
  ENDMETHOD.

  METHOD on_f4_layout.
    rv_ = cl_salv_layout_service=>f4_layouts(
      s_key    = VALUE #( report = sy-repid handle = '0100' )
      restrict = if_salv_c_layout=>restrict_none )-layout.
  ENDMETHOD.
ENDCLASS.

*----------------------------------------------------------------------*
INITIALIZATION.
  sscrfields-functxt_01 = '@0S@Sessions'.

  " Scope listbox values
  DATA(lt_values) = VALUE vrm_values(
    ( key = 'ALL'     text = 'All Scopes' )
    ( key = 'SESSION' text = 'Session' )
    ( key = 'USER'    text = 'User' )
    ( key = 'GLOBAL'  text = 'Global' )
  ).
  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING
      id     = 'P_SCOPE'
      values = lt_values.

  go_log = zcl_blog=>new( object = 'ZCX_' auto_save = 'X' ).
  DATA(go_app) = lcl_app=>new( go_log ).

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_layout.
  p_layout = go_app->on_f4_layout( ).

AT SELECTION-SCREEN.
  CASE sy-ucomm.
    WHEN 'ONLI'.
      TRY.
          go_app->run( ).
        CATCH zcx_s INTO DATA(gx_s).
          go_log->add( gx_s ).
      ENDTRY.

      IF go_log->get_analyser( )->has_any( ) IS NOT INITIAL.
        go_log->display( ).
      ENDIF.

    WHEN 'FC01'.
      " Navigate to session browser
      SUBMIT zllm_00_session_browser VIA SELECTION-SCREEN AND RETURN.
  ENDCASE.
