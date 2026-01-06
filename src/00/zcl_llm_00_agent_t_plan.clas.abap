CLASS zcl_llm_00_agent_t_plan DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PUBLIC SECTION.
    "! Set the session for plan tracking
    METHODS set_session
      IMPORTING io_ TYPE REF TO zif_llm_00_session.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    DATA mo_session TYPE REF TO zif_llm_00_session.

ENDCLASS.

CLASS zcl_llm_00_agent_t_plan IMPLEMENTATION.

  METHOD set_session.
    mo_session = io_.
  ENDMETHOD.

  METHOD get_name.
    rv_ = 'write_plan'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Create or update the investigation plan. ' &&
          'Use this BEFORE starting investigation to plan your approach. ' &&
          'Each item has: content (what to do), activeForm (present continuous), status. ' &&
          'Status: pending, in_progress, completed, blocked. ' &&
          'Keep exactly ONE item in_progress at a time. ' &&
          'Mark items completed IMMEDIATELY after finishing.'.
  ENDMETHOD.

  METHOD define_params.
    " Define nested array structure for plan items
    " items: [{content, activeForm, status}, ...]
    add_param( iv_name = 'items'
               iv_desc = 'Array of plan items. Each item: {content: string (imperative, e.g. "Search for classes"), activeForm: string (e.g. "Searching for classes"), status: pending|in_progress|completed|blocked}'
               iv_type = 'array' ).
  ENDMETHOD.

  METHOD execute.
    DATA lt_items TYPE zif_llm_00_session=>tt_plan_items.
    DATA lv_items_json TYPE string.

    " Get items parameter
    lv_items_json = get_arg( 'items' ).
    IF lv_items_json IS INITIAL.
      fail( 'Items array is required' ).
      RETURN.
    ENDIF.

    " Parse JSON array of items
    TYPES: BEGIN OF ts_item_input,
             content     TYPE string,
             activeform  TYPE string,
             active_form TYPE string,
             status      TYPE string,
             notes       TYPE string,
           END OF ts_item_input.
    TYPES tt_items_input TYPE STANDARD TABLE OF ts_item_input WITH EMPTY KEY.
    DATA lt_input TYPE tt_items_input.

    TRY.
        zcl_llm_00_json=>from_json(
          EXPORTING json = lv_items_json
          CHANGING  data = lt_input ).
      CATCH cx_root INTO DATA(lx_err).
        fail( |Invalid JSON: { lx_err->get_text( ) }| ).
        RETURN.
    ENDTRY.

    " Convert to plan items
    DATA lv_idx TYPE i.
    DATA lv_in_progress TYPE i.
    LOOP AT lt_input INTO DATA(ls_in).
      lv_idx = lv_idx + 1.
      DATA ls_item TYPE zif_llm_00_session=>ts_plan_item.
      CLEAR ls_item.
      ls_item-item_id = lv_idx.
      ls_item-content = ls_in-content.
      " Support both camelCase and snake_case
      IF ls_in-activeform IS NOT INITIAL.
        ls_item-active_form = ls_in-activeform.
      ELSE.
        ls_item-active_form = ls_in-active_form.
      ENDIF.
      ls_item-status = ls_in-status.
      ls_item-notes = ls_in-notes.

      " Default status to pending
      IF ls_item-status IS INITIAL.
        ls_item-status = zif_llm_00_session=>c_plan_pending.
      ENDIF.

      " Track in_progress count
      IF ls_item-status = zif_llm_00_session=>c_plan_in_progress.
        lv_in_progress = lv_in_progress + 1.
        GET TIME STAMP FIELD ls_item-started_at.
      ENDIF.
      IF ls_item-status = zif_llm_00_session=>c_plan_completed.
        GET TIME STAMP FIELD ls_item-ended_at.
      ENDIF.

      APPEND ls_item TO lt_items.
    ENDLOOP.

    " Validate: exactly one in_progress
    IF lv_in_progress > 1.
      fail( |Only ONE item should be in_progress at a time (found { lv_in_progress })| ).
      RETURN.
    ENDIF.

    " Update session if bound
    IF mo_session IS BOUND.
      mo_session->set_plan( lt_items ).
    ENDIF.

    " Build response showing plan status
    DATA lv_completed TYPE i.
    DATA lv_pending TYPE i.
    DATA lv_blocked TYPE i.
    LOOP AT lt_items INTO DATA(ls_).
      CASE ls_-status.
        WHEN zif_llm_00_session=>c_plan_completed.
          lv_completed = lv_completed + 1.
        WHEN zif_llm_00_session=>c_plan_pending.
          lv_pending = lv_pending + 1.
        WHEN zif_llm_00_session=>c_plan_blocked.
          lv_blocked = lv_blocked + 1.
      ENDCASE.
    ENDLOOP.

    DATA(lv_total) = lines( lt_items ).
    rv_ = |Plan updated: { lv_total } items | &&
          |(completed:{ lv_completed } in_progress:{ lv_in_progress } pending:{ lv_pending }|.
    IF lv_blocked > 0.
      rv_ = rv_ && | blocked:{ lv_blocked }|.
    ENDIF.
    rv_ = rv_ && `)`.

    " Show current task
    IF lv_in_progress = 1.
      LOOP AT lt_items INTO ls_ WHERE status = zif_llm_00_session=>c_plan_in_progress.
        rv_ = rv_ && | Current: { ls_-active_form }|.
        EXIT.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
