CLASS zcl_llm_00_kanban_mgr DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    " Kanban columns
    CONSTANTS:
      c_col_planned TYPE string VALUE 'PLANNED',
      c_col_queued  TYPE string VALUE 'QUEUED',
      c_col_running TYPE string VALUE 'RUNNING',
      c_col_review  TYPE string VALUE 'REVIEW',
      c_col_done    TYPE string VALUE 'DONE'.

    " Row structure for matrix ALV
    TYPES: BEGIN OF ts_kanban_row,
             row_id     TYPE i,
             planned    TYPE string,
             planned_id TYPE string,
             queued     TYPE string,
             queued_id  TYPE string,
             running    TYPE string,
             running_id TYPE string,
             review     TYPE string,
             review_id  TYPE string,
             done       TYPE string,
             done_id    TYPE string,
           END OF ts_kanban_row.
    TYPES tt_kanban_row TYPE STANDARD TABLE OF ts_kanban_row WITH DEFAULT KEY.

    " Task info
    TYPES: BEGIN OF ts_task,
             task_id   TYPE string,
             question  TYPE string,
             column    TYPE string,
             position  TYPE i,
             status    TYPE string,
             findings  TYPE i,
             tools     TYPE i,
             max_tools TYPE i,
           END OF ts_task.
    TYPES tt_task TYPE STANDARD TABLE OF ts_task WITH DEFAULT KEY.

    " Constructor
    METHODS constructor
      IMPORTING
        iv_bin TYPE string DEFAULT '$ZRAY'
        iv_env TYPE string DEFAULT 'DEFAULT.env'.

    " Build matrix for ALV display
    METHODS build_board_matrix
      RETURNING VALUE(rt_board) TYPE tt_kanban_row.

    " Get all tasks
    METHODS get_all_tasks
      RETURNING VALUE(rt_tasks) TYPE tt_task.

    " Add new task
    METHODS add_task
      IMPORTING
        iv_question TYPE string
        iv_column   TYPE string DEFAULT c_col_planned
      RETURNING
        VALUE(rv_task_id) TYPE string.

    " Move task to different column
    METHODS move_task
      IMPORTING
        iv_task_id TYPE string
        iv_to      TYPE string.

    " Start task execution (synchronous)
    METHODS start_task
      IMPORTING
        iv_task_id       TYPE string
        iv_max_iterations TYPE i DEFAULT 15
      RETURNING
        VALUE(rs_result) TYPE zcl_llm_00_research_agent=>ts_result.

    " Format cell text (multi-line sticker)
    METHODS format_cell
      IMPORTING
        is_task       TYPE ts_task
      RETURNING
        VALUE(rv_text) TYPE string.

    " Map session status to kanban column
    CLASS-METHODS status_to_column
      IMPORTING
        iv_status       TYPE string
      RETURNING
        VALUE(rv_column) TYPE string.

  PRIVATE SECTION.
    DATA mv_bin TYPE string.
    DATA mv_env TYPE string.
    DATA mo_session_store TYPE REF TO zcl_llm_00_session_store.

    " Load sessions and convert to tasks
    METHODS load_tasks
      RETURNING VALUE(rt_tasks) TYPE tt_task.

    " Create LLM instance from config
    METHODS create_llm
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_llm_lazy.
ENDCLASS.


CLASS zcl_llm_00_kanban_mgr IMPLEMENTATION.

  METHOD constructor.
    mv_bin = iv_bin.
    mv_env = iv_env.
    mo_session_store = zcl_llm_00_session_store=>get_instance( ).
  ENDMETHOD.

  METHOD create_llm.
    TRY.
        " Load config file from BIN storage
        DATA(lo_file) = zcl_llm_00_file_bin=>new(
          iv_bin  = mv_bin
          iv_name = mv_env ).

        " Create LLM lazy instance from .env file
        ro_ = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
      CATCH cx_root.
        " Return unbound if failed
        CLEAR ro_.
    ENDTRY.
  ENDMETHOD.

  METHOD status_to_column.
    rv_column = SWITCH #( iv_status
      WHEN 'NEW'         THEN c_col_planned
      WHEN 'IN_PROGRESS' THEN c_col_running
      WHEN 'PAUSED'      THEN c_col_queued
      WHEN 'COMPLETE'    THEN c_col_done
      WHEN 'APPEALED'    THEN c_col_review
      ELSE c_col_planned ).
  ENDMETHOD.

  METHOD load_tasks.
    " Get session list from store
    DATA(lt_info) = mo_session_store->list( ).

    " Load each session for full details
    LOOP AT lt_info INTO DATA(ls_info).
      DATA(lo_session) = mo_session_store->load( ls_info-session_id ).
      IF lo_session IS NOT BOUND.
        CONTINUE.
      ENDIF.

      DATA(ls_data) = lo_session->get_data( ).

      DATA(ls_task) = VALUE ts_task(
        task_id   = ls_info-session_id
        question  = ls_info-question
        column    = status_to_column( ls_info-status )
        status    = ls_info-status
        findings  = lines( ls_data-findings )
      ).

      " Count tool calls from hyper runs
      LOOP AT ls_data-hyper_runs INTO DATA(ls_run).
        ls_task-tools = ls_task-tools + lines( ls_run-executor-tool_calls ).
      ENDLOOP.

      APPEND ls_task TO rt_tasks.
    ENDLOOP.

    " Sort by column, then position
    SORT rt_tasks BY column position.
  ENDMETHOD.

  METHOD get_all_tasks.
    rt_tasks = load_tasks( ).
  ENDMETHOD.

  METHOD format_cell.
    " Build multi-line sticker text
    DATA(lv_nl) = cl_abap_char_utilities=>cr_lf.

    " Line 1: Question (truncated)
    DATA(lv_q) = is_task-question.
    IF strlen( lv_q ) > 22.
      lv_q = lv_q(20) && '..'.
    ENDIF.

    " Line 2: Status + progress
    DATA(lv_status) = SWITCH string( is_task-column
      WHEN c_col_planned THEN '[ ] Plan'
      WHEN c_col_queued  THEN '[=] Queue'
      WHEN c_col_running THEN '[>] ' && is_task-tools && ' tools'
      WHEN c_col_review  THEN '[?] Review'
      WHEN c_col_done    THEN '[v] Done' ).

    " Line 3: Findings
    DATA(lv_finds) = |{ is_task-findings } findings|.

    " Line 4: ID (short)
    DATA(lv_id) = is_task-task_id.
    IF strlen( lv_id ) > 10.
      lv_id = lv_id(10).
    ENDIF.

    " Combine
    rv_text = lv_q && lv_nl && lv_status && lv_nl && lv_finds && lv_nl && lv_id.
  ENDMETHOD.

  METHOD build_board_matrix.
    " Load all tasks
    DATA(lt_tasks) = load_tasks( ).

    " Group by column
    DATA: lt_planned TYPE tt_task,
          lt_queued  TYPE tt_task,
          lt_running TYPE tt_task,
          lt_review  TYPE tt_task,
          lt_done    TYPE tt_task.

    LOOP AT lt_tasks INTO DATA(ls_task).
      CASE ls_task-column.
        WHEN c_col_planned. APPEND ls_task TO lt_planned.
        WHEN c_col_queued.  APPEND ls_task TO lt_queued.
        WHEN c_col_running. APPEND ls_task TO lt_running.
        WHEN c_col_review.  APPEND ls_task TO lt_review.
        WHEN c_col_done.    APPEND ls_task TO lt_done.
      ENDCASE.
    ENDLOOP.

    " Find max rows needed
    DATA(lv_max) = nmax( val1 = lines( lt_planned )
                         val2 = nmax( val1 = lines( lt_queued )
                                      val2 = nmax( val1 = lines( lt_running )
                                                   val2 = nmax( val1 = lines( lt_review )
                                                                val2 = lines( lt_done ) ) ) ) ).

    " Ensure at least 3 rows for visual appearance
    IF lv_max < 3.
      lv_max = 3.
    ENDIF.

    " Build matrix rows
    DO lv_max TIMES.
      DATA(lv_idx) = sy-index.
      DATA(ls_row) = VALUE ts_kanban_row( row_id = lv_idx ).

      " Fill each column
      READ TABLE lt_planned INDEX lv_idx INTO DATA(ls_p).
      IF sy-subrc = 0.
        ls_row-planned    = format_cell( ls_p ).
        ls_row-planned_id = ls_p-task_id.
      ENDIF.

      READ TABLE lt_queued INDEX lv_idx INTO DATA(ls_q).
      IF sy-subrc = 0.
        ls_row-queued    = format_cell( ls_q ).
        ls_row-queued_id = ls_q-task_id.
      ENDIF.

      READ TABLE lt_running INDEX lv_idx INTO DATA(ls_r).
      IF sy-subrc = 0.
        ls_row-running    = format_cell( ls_r ).
        ls_row-running_id = ls_r-task_id.
      ENDIF.

      READ TABLE lt_review INDEX lv_idx INTO DATA(ls_v).
      IF sy-subrc = 0.
        ls_row-review    = format_cell( ls_v ).
        ls_row-review_id = ls_v-task_id.
      ENDIF.

      READ TABLE lt_done INDEX lv_idx INTO DATA(ls_d).
      IF sy-subrc = 0.
        ls_row-done    = format_cell( ls_d ).
        ls_row-done_id = ls_d-task_id.
      ENDIF.

      APPEND ls_row TO rt_board.
    ENDDO.
  ENDMETHOD.

  METHOD add_task.
    " Create new session
    DATA(lo_session) = zcl_llm_00_session=>new( iv_question = iv_question ).

    rv_task_id = lo_session->get_id( ).

    " Save immediately
    mo_session_store->save( lo_session ).
  ENDMETHOD.

  METHOD move_task.
    " Load session
    DATA(lo_session) = mo_session_store->load( iv_task_id ).
    IF lo_session IS NOT BOUND.
      RETURN.
    ENDIF.

    " Map column back to status
    DATA(lv_new_status) = SWITCH string( iv_to
      WHEN c_col_planned THEN 'NEW'
      WHEN c_col_queued  THEN 'PAUSED'
      WHEN c_col_running THEN 'IN_PROGRESS'
      WHEN c_col_review  THEN 'APPEALED'
      WHEN c_col_done    THEN 'COMPLETE' ).

    lo_session->set_status( lv_new_status ).

    " Save
    mo_session_store->save( lo_session ).
  ENDMETHOD.

  METHOD start_task.
    " Load session
    DATA(lo_session) = mo_session_store->load( iv_task_id ).
    IF lo_session IS NOT BOUND.
      rs_result-success = abap_false.
      rs_result-error = |Session { iv_task_id } not found|.
      RETURN.
    ENDIF.

    DATA(ls_data) = lo_session->get_data( ).

    " Create LLM
    DATA(lo_llm) = create_llm( ).
    IF lo_llm IS NOT BOUND.
      rs_result-success = abap_false.
      rs_result-error = |Failed to create LLM from { mv_bin }/{ mv_env }|.
      RETURN.
    ENDIF.

    " Create research agent
    DATA(lo_agent) = zcl_llm_00_research_agent=>new(
      io_llm     = lo_llm
      io_session = lo_session ).

    " Continue or start investigation
    TRY.
        IF ls_data-status = 'NEW'.
          rs_result = lo_agent->investigate(
            iv_question       = ls_data-question
            iv_max_iterations = iv_max_iterations ).
        ELSE.
          " Resume existing session
          rs_result = lo_agent->continue(
            io_session        = lo_session
            iv_max_iterations = iv_max_iterations ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_err).
        rs_result-success = abap_false.
        rs_result-error = lx_err->get_text( ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
