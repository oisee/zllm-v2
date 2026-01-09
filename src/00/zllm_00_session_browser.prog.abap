*&---------------------------------------------------------------------*
*& Report ZLLM_00_SESSION_BROWSER
*& Research Agent Session Browser - ALV based session management
*&---------------------------------------------------------------------*
REPORT zllm_00_session_browser.

TABLES: sscrfields.

* Function keys for selection screen
SELECTION-SCREEN FUNCTION KEY 1.
SELECTION-SCREEN FUNCTION KEY 2.
SELECTION-SCREEN FUNCTION KEY 3.

* Selection screen definition
SELECTION-SCREEN BEGIN OF BLOCK b10 WITH FRAME TITLE TEXT-b10.
  PARAMETERS: p_max TYPE i DEFAULT 100.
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
             session_id TYPE string,
             created_at TYPE d,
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
    METHODS view_session IMPORTING iv_session_id TYPE string RAISING zcx_s.
    METHODS continue_session IMPORTING iv_session_id TYPE string.
    METHODS export_session IMPORTING iv_session_id TYPE string RAISING zcx_s.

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
    " Ultra-fast list - DB read only, no JSON parsing
    " Status/question loaded on-demand when viewing session
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lt_sessions) = lo_store->list_fast( iv_max = p_max ).

    LOOP AT lt_sessions INTO DATA(ls_s).
      APPEND VALUE #(
        session_id = ls_s-session_id
        created_at = CONV d( ls_s-created_at )
      ) TO rt_.
    ENDLOOP.
  ENDMETHOD.

  METHOD show_alv.
    DATA(lt_cat) = VALUE lvc_t_fcat(
      ( fieldname = 'SESSION_ID' coltext = 'Session ID' col_pos = 1 outputlen = 50 hotspot = 'X' )
      ( fieldname = 'CREATED_AT' coltext = 'Created'    col_pos = 2 outputlen = 12 )
    ).

    DATA(lt_toolbar) = VALUE ttb_button(
      ( function = 'ZASK'      icon = icon_create       text = 'New Question' quickinfo = 'Start new investigation' )
      ( function = 'ZSEP00'    butn_type = 3 )
      ( function = 'ZREFRESH'  icon = icon_refresh      text = 'Refresh'  quickinfo = 'Refresh list' )
      ( function = 'ZSEP01'    butn_type = 3 )
      ( function = 'ZVIEW'     icon = icon_display      text = 'View'     quickinfo = 'View session details' )
      ( function = 'ZHTML'     icon = icon_htm          text = 'as HTML'  quickinfo = 'Export as HTML' )
      ( function = 'ZMARKDOWN' icon = icon_text_act     text = 'Markdown' quickinfo = 'Show raw markdown' )
      ( function = 'ZSEP02'    butn_type = 3 )
      ( function = 'ZCONTINUE' icon = icon_next_object  text = 'Continue' quickinfo = 'Continue paused session' )
      ( function = 'ZSEP03'    butn_type = 3 )
      ( function = 'ZDOCS'     icon = icon_list         text = 'Documents' quickinfo = 'View documents for session' )
      ( function = 'ZSEP04'    butn_type = 3 )
      ( function = 'ZDELETE'   icon = icon_delete       text = 'Delete'   quickinfo = 'Delete selected session' )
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
        view_session( lr_row->session_id ).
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
      WHEN 'SESSION_ID'.
        TRY.
            view_session( lr_row->session_id ).
          CATCH zcx_s INTO DATA(lx_err).
            mo_log->add( lx_err ).
        ENDTRY.
    ENDCASE.
  ENDMETHOD.

  METHOD on_toolbar.
  ENDMETHOD.

  METHOD on_user_command.
    mo_alv->get_grid( )->get_selected_rows( IMPORTING et_index_rows = DATA(lt_sel) ).

    TRY.
        CASE e_ucomm.
          WHEN 'ZASK'.
            " Show popup question editor
            DATA lt_ask TYPE TABLE OF char255.
            CALL FUNCTION 'TERM_CONTROL_EDIT'
              EXPORTING
                titel          = 'Enter Your Investigation Question'
                langu          = sy-langu
              TABLES
                textlines      = lt_ask
              EXCEPTIONS
                user_cancelled = 1
                OTHERS         = 2.

            IF sy-subrc = 0 AND lt_ask IS NOT INITIAL.
              DATA lv_ask_q TYPE string.
              LOOP AT lt_ask INTO DATA(lv_askline).
                IF lv_ask_q IS INITIAL.
                  lv_ask_q = lv_askline.
                ELSE.
                  lv_ask_q = lv_ask_q && cl_abap_char_utilities=>newline && lv_askline.
                ENDIF.
              ENDLOOP.

              SUBMIT zllm_00_research_demo
                WITH p_mode  = 'RUN'
                WITH p_quest = lv_ask_q
                AND RETURN.

              " Refresh after return
              mt_alv = get_data( ).
              mo_alv->get_grid( )->refresh_table_display( ).
            ENDIF.

          WHEN 'ZREFRESH'.
            mt_alv = get_data( ).
            mo_alv->get_grid( )->refresh_table_display( ).

          WHEN 'ZVIEW' OR 'ZHTML'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a session first' TYPE 'I'.
              RETURN.
            ENDIF.
            DATA(lr_row) = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
            IF lr_row IS NOT BOUND.
              RETURN.
            ENDIF.
            view_session( lr_row->session_id ).

          WHEN 'ZMARKDOWN'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a session first' TYPE 'I'.
              RETURN.
            ENDIF.
            lr_row = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
            IF lr_row IS NOT BOUND.
              RETURN.
            ENDIF.
            export_session( lr_row->session_id ).

          WHEN 'ZCONTINUE'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a session first' TYPE 'I'.
              RETURN.
            ENDIF.
            lr_row = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
            IF lr_row IS NOT BOUND.
              RETURN.
            ENDIF.
            " Load session to check status
            DATA(lo_sess) = zcl_llm_00_session_store=>get_instance( )->load( lr_row->session_id ).
            IF lo_sess IS NOT BOUND.
              MESSAGE 'Session not found' TYPE 'I'.
              RETURN.
            ENDIF.
            IF lo_sess->get_status( ) <> 'PAUSED'.
              MESSAGE 'Only PAUSED sessions can be continued' TYPE 'I'.
              RETURN.
            ENDIF.
            continue_session( lr_row->session_id ).

          WHEN 'ZDOCS'.
            IF lt_sel IS INITIAL.
              " No selection - just go to doc browser
              SUBMIT zllm_00_doc_browser VIA SELECTION-SCREEN AND RETURN.
            ELSE.
              lr_row = REF #( mt_alv[ lt_sel[ 1 ]-index ] OPTIONAL ).
              IF lr_row IS BOUND.
                " Go to doc browser with session filter
                SUBMIT zllm_00_doc_browser
                  WITH p_scope  = 'SESSION'
                  WITH s_sessid = lr_row->session_id
                  VIA SELECTION-SCREEN AND RETURN.
              ENDIF.
            ENDIF.

          WHEN 'ZDELETE'.
            IF lt_sel IS INITIAL.
              MESSAGE 'Select a session first' TYPE 'I'.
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
                titlebar              = 'Delete Session'
                text_question         = |Delete session { lr_row->session_id }?|
                text_button_1         = 'Yes'
                text_button_2         = 'No'
                default_button        = '2'
                display_cancel_button = ' '
              IMPORTING
                answer                = lv_answer.

            IF lv_answer = '1'.
              DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
              lo_store->delete( lr_row->session_id ).
              mt_alv = get_data( ).
              mo_alv->get_grid( )->refresh_table_display( ).
              MESSAGE 'Session deleted' TYPE 'S'.
            ENDIF.

        ENDCASE.
      CATCH zcx_s INTO DATA(lx_err).
        mo_log->add( lx_err ).
        mo_log->display( ).
    ENDTRY.
  ENDMETHOD.

  METHOD view_session.
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( iv_session_id ).
    IF lo_session IS NOT BOUND.
      MESSAGE 'Session not found' TYPE 'I'.
      RETURN.
    ENDIF.

    DATA(lv_md) = lo_session->to_markdown( ).
    DATA(lv_html) = zcl_llm_00_markdown=>new( )->text( lv_md ).
    cl_demo_output=>set_mode( cl_demo_output=>html_mode ).
    cl_demo_output=>display_html( lv_html ).
  ENDMETHOD.

  METHOD export_session.
    DATA(lo_store) = zcl_llm_00_session_store=>get_instance( ).
    DATA(lo_session) = lo_store->load( iv_session_id ).
    IF lo_session IS NOT BOUND.
      MESSAGE 'Session not found' TYPE 'I'.
      RETURN.
    ENDIF.

    DATA(lv_md) = lo_session->to_markdown( ).
    cl_demo_output=>set_mode( cl_demo_output=>text_mode ).
    cl_demo_output=>display( lv_md ).
  ENDMETHOD.

  METHOD continue_session.
    " Launch research demo in CONTINUE mode with this session
    SUBMIT zllm_00_research_demo
      WITH p_mode   = 'CONTINUE'
      WITH p_sessid = iv_session_id
      AND RETURN.

    " Refresh after return
    mt_alv = get_data( ).
    mo_alv->get_grid( )->refresh_table_display( ).
  ENDMETHOD.

  METHOD on_f4_layout.
    rv_ = cl_salv_layout_service=>f4_layouts(
      s_key    = VALUE #( report = sy-repid handle = '0100' )
      restrict = if_salv_c_layout=>restrict_none )-layout.
  ENDMETHOD.
ENDCLASS.

*----------------------------------------------------------------------*
INITIALIZATION.
  sscrfields-functxt_01 = '@15@New Investigation'.
  sscrfields-functxt_02 = '@4D@Documents'.
  sscrfields-functxt_03 = '@0V@Quick Ask'.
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
      " Show popup question editor before launching investigation
      DATA lt_text TYPE TABLE OF char255.
      DATA lv_title TYPE string VALUE 'Enter Your Investigation Question'.

      " Show text editor popup
      CALL FUNCTION 'TERM_CONTROL_EDIT'
        EXPORTING
          titel          = CONV sy-title( lv_title )
          langu          = sy-langu
        TABLES
          textlines      = lt_text
        EXCEPTIONS
          user_cancelled = 1
          OTHERS         = 2.

      IF sy-subrc = 0 AND lt_text IS NOT INITIAL.
        " Concatenate lines into single question string
        DATA lv_question TYPE string.
        LOOP AT lt_text INTO DATA(lv_line).
          IF lv_question IS INITIAL.
            lv_question = lv_line.
          ELSE.
            lv_question = lv_question && cl_abap_char_utilities=>newline && lv_line.
          ENDIF.
        ENDLOOP.

        " Launch research demo with question
        SUBMIT zllm_00_research_demo
          WITH p_mode  = 'RUN'
          WITH p_quest = lv_question
          AND RETURN.
      ELSEIF sy-subrc = 0.
        " Empty question - just open selection screen
        SUBMIT zllm_00_research_demo VIA SELECTION-SCREEN AND RETURN.
      ENDIF.
      " If cancelled (sy-subrc = 1), do nothing

    WHEN 'FC02'.
      " Navigate to document browser
      SUBMIT zllm_00_doc_browser VIA SELECTION-SCREEN AND RETURN.

    WHEN 'FC03'.
      " Quick Ask - popup editor then run immediately
      DATA lt_quick TYPE TABLE OF char255.

      CALL FUNCTION 'TERM_CONTROL_EDIT'
        EXPORTING
          titel          = 'Quick Investigation Question'
          langu          = sy-langu
        TABLES
          textlines      = lt_quick
        EXCEPTIONS
          user_cancelled = 1
          OTHERS         = 2.

      IF sy-subrc = 0 AND lt_quick IS NOT INITIAL.
        DATA lv_quick_q TYPE string.
        LOOP AT lt_quick INTO DATA(lv_qline).
          IF lv_quick_q IS INITIAL.
            lv_quick_q = lv_qline.
          ELSE.
            lv_quick_q = lv_quick_q && cl_abap_char_utilities=>newline && lv_qline.
          ENDIF.
        ENDLOOP.

        " Run directly without selection screen
        SUBMIT zllm_00_research_demo
          WITH p_mode  = 'RUN'
          WITH p_quest = lv_quick_q
          AND RETURN.
      ENDIF.
  ENDCASE.
