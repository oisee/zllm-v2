CLASS zcl_llm_00_research_agent DEFINITION PUBLIC FINAL CREATE PRIVATE.

  PUBLIC SECTION.
    TYPES: BEGIN OF ts_result,
             success    TYPE abap_bool,
             answer     TYPE string,
             findings   TYPE zif_llm_00_agent_ctx=>tt_findings,
             artifacts  TYPE zif_llm_00_agent_ctx=>tt_artifacts,
             iterations TYPE i,
             tool_calls TYPE i,
             error      TYPE string,
             session_id TYPE string,
           END OF ts_result.

    CLASS-METHODS new
      IMPORTING io_llm      TYPE REF TO zif_llm_00_llm_lazy
                io_trace    TYPE REF TO zif_llm_00_trace OPTIONAL
                it_packages TYPE string_table OPTIONAL
                io_session  TYPE REF TO zif_llm_00_session OPTIONAL
      RETURNING VALUE(ro_)  TYPE REF TO zcl_llm_00_research_agent.

    METHODS investigate
      IMPORTING iv_question       TYPE string
                iv_max_iterations TYPE i DEFAULT 20
      RETURNING VALUE(rs_)        TYPE ts_result
      RAISING   zcx_s.

    METHODS continue
      IMPORTING io_session        TYPE REF TO zif_llm_00_session
                iv_hint           TYPE string OPTIONAL
                iv_max_iterations TYPE i DEFAULT 20
      RETURNING VALUE(rs_)        TYPE ts_result
      RAISING   zcx_s.

    METHODS get_context
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_agent_ctx.

    METHODS get_trace
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_trace.

    METHODS get_session
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_session.

  PRIVATE SECTION.
    DATA mo_llm      TYPE REF TO zif_llm_00_llm_lazy.
    DATA mo_trace    TYPE REF TO zif_llm_00_trace.
    DATA mo_registry TYPE REF TO zcl_llm_00_tool_registry.
    DATA mo_context  TYPE REF TO zif_llm_00_agent_ctx.
    DATA mo_session  TYPE REF TO zif_llm_00_session.
    DATA mt_packages TYPE string_table.

    " Context-aware tools
    DATA mo_tool_finding TYPE REF TO zcl_llm_00_agent_t_finding.
    DATA mo_tool_doc     TYPE REF TO zcl_llm_00_agent_t_doc.
    DATA mo_tool_plan    TYPE REF TO zcl_llm_00_agent_t_plan.

    " Document management tools (session-aware)
    DATA mo_tool_save_doc    TYPE REF TO zcl_llm_00_agent_t_save_doc.
    DATA mo_tool_read_doc    TYPE REF TO zcl_llm_00_agent_t_read_doc.
    DATA mo_tool_list_docs   TYPE REF TO zcl_llm_00_agent_t_list_docs.
    DATA mo_tool_elevate_doc TYPE REF TO zcl_llm_00_agent_t_elevate_doc.

    " Source citation tool (context-aware)
    DATA mo_tool_cite        TYPE REF TO zcl_llm_00_agent_t_cite.

    METHODS constructor
      IMPORTING io_llm      TYPE REF TO zif_llm_00_llm_lazy
                io_trace    TYPE REF TO zif_llm_00_trace OPTIONAL
                it_packages TYPE string_table OPTIONAL
                io_session  TYPE REF TO zif_llm_00_session OPTIONAL.

    METHODS register_tools.

    METHODS build_system_prompt
      IMPORTING iv_question TYPE string
      RETURNING VALUE(rv_)  TYPE string.

ENDCLASS.

CLASS zcl_llm_00_research_agent IMPLEMENTATION.

  METHOD new.
    ro_ = NEW #(
      io_llm      = io_llm
      io_trace    = io_trace
      it_packages = it_packages
      io_session  = io_session
    ).
  ENDMETHOD.

  METHOD constructor.
    mo_llm      = io_llm.
    mo_trace    = io_trace.
    mo_session  = io_session.
    mt_packages = it_packages.

    IF mo_trace IS NOT BOUND.
      mo_trace = zcl_llm_00_trace=>new( iv_level = 2 iv_console = abap_true ).
    ENDIF.

    " Create context
    mo_context = zcl_llm_00_agent_ctx=>new(
      it_packages = mt_packages
    ).

    " Create registry and register tools
    mo_registry = zcl_llm_00_tool_registry=>new( ).
    register_tools( ).
  ENDMETHOD.

  METHOD register_tools.
    " Discovery tools
    mo_registry->register( NEW zcl_llm_00_agent_t_search( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_source( ) ).

    " Analysis tools
    mo_registry->register( NEW zcl_llm_00_agent_t_callers( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_callees( ) ).

    " Dictionary tools
    mo_registry->register( NEW zcl_llm_00_agent_t_table( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_query( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_cds( ) ).

    " Source search and buffer tools
    mo_registry->register( NEW zcl_llm_00_agent_t_grep( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_read( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_search_buf( ) ).

    " Investigation tools (tax, config, enhancements)
    mo_registry->register( NEW zcl_llm_00_agent_t_messages( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_domain( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_badi( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_pricing( ) ).

    " Report execution tool
    mo_registry->register( NEW zcl_llm_00_agent_t_report( ) ).

    " Planning tool (session-aware)
    mo_tool_plan = NEW zcl_llm_00_agent_t_plan( ).
    mo_tool_plan->set_session( mo_session ).
    mo_registry->register( mo_tool_plan ).

    " Reporting tools (context-aware)
    mo_tool_finding = NEW zcl_llm_00_agent_t_finding( ).
    mo_tool_finding->set_context( mo_context ).
    mo_registry->register( mo_tool_finding ).

    mo_tool_doc = NEW zcl_llm_00_agent_t_doc( ).
    mo_tool_doc->set_context( mo_context ).
    mo_registry->register( mo_tool_doc ).

    " Document management tools (session-aware for scope handling)
    mo_tool_save_doc = NEW zcl_llm_00_agent_t_save_doc( ).
    mo_tool_save_doc->set_session( mo_session ).
    mo_registry->register( mo_tool_save_doc ).

    mo_tool_read_doc = NEW zcl_llm_00_agent_t_read_doc( ).
    mo_tool_read_doc->set_session( mo_session ).
    mo_registry->register( mo_tool_read_doc ).

    mo_tool_list_docs = NEW zcl_llm_00_agent_t_list_docs( ).
    mo_tool_list_docs->set_session( mo_session ).
    mo_registry->register( mo_tool_list_docs ).

    mo_tool_elevate_doc = NEW zcl_llm_00_agent_t_elevate_doc( ).
    mo_tool_elevate_doc->set_session( mo_session ).
    mo_registry->register( mo_tool_elevate_doc ).

    " Source citation tool (context-aware)
    mo_tool_cite = NEW zcl_llm_00_agent_t_cite( ).
    mo_tool_cite->set_context( mo_context ).
    mo_registry->register( mo_tool_cite ).

    " Knowledge base tools (session/document reuse)
    mo_registry->register( NEW zcl_llm_00_agent_t_list_sess( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_srch_sess( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_sess_info( ) ).
    mo_registry->register( NEW zcl_llm_00_agent_t_srch_docs( ) ).
  ENDMETHOD.

  METHOD build_system_prompt.
    DATA lv_packages TYPE string.

    IF mt_packages IS NOT INITIAL.
      lv_packages = concat_lines_of( table = mt_packages sep = ', ' ).
    ELSE.
      lv_packages = '(all packages)'.
    ENDIF.

    rv_ = |You are an ABAP Research Agent specialized in investigating SAP codebases.\n\n| &&
          |## CRITICAL: Plan First\n| &&
          |BEFORE starting any investigation, you MUST create a plan using write_plan.\n| &&
          |This helps track progress and ensures thorough investigation.\n\n| &&
          |Plan rules:\n| &&
          |- Create plan items with content (imperative) and activeForm (present continuous)\n| &&
          |- Keep exactly ONE item as in_progress at a time\n| &&
          |- Mark items completed IMMEDIATELY after finishing\n| &&
          |- Update plan status as you work\n\n| &&
          |Example first action:\n| &&
          |write_plan(items: [\n| &&
          |  \{content: "Search for relevant objects", activeForm: "Searching for objects", status: "in_progress"\},\n| &&
          |  \{content: "Read and analyze source code", activeForm: "Analyzing source code", status: "pending"\},\n| &&
          |  \{content: "Investigate dependencies", activeForm: "Investigating dependencies", status: "pending"\},\n| &&
          |  \{content: "Document findings", activeForm: "Documenting findings", status: "pending"\}\n| &&
          |])\n\n| &&
          |## Your Tools\n| &&
          |- **write_plan**: Create/update investigation plan (USE THIS FIRST!)\n| &&
          |- **search_object**: Find objects by name pattern (use * as wildcard)\n| &&
          |- **get_source**: Read source code of programs, classes, functions, interfaces\n| &&
          |- **get_callers**: Find what calls an object (where-used / impact analysis)\n| &&
          |- **get_callees**: Find what an object calls (dependencies)\n| &&
          |- **get_table**: Get table/structure/data element definition from DDIC\n| &&
          |- **query_table**: Query data from tables (SELECT with WHERE)\n| &&
          |- **get_cds**: Get CDS view DDL source and base objects\n| &&
          |- **grep_source**: Search for patterns across source code in packages\n| &&
          |- **read_buffer**: Read chunks from large buffered responses\n| &&
          |- **search_buffer**: Search within buffered content by pattern\n| &&
          |- **get_messages**: Get message class texts from SE91\n| &&
          |- **get_domain_values**: Get domain fixed values\n| &&
          |- **get_enhancements**: Find BAdI implementations\n| &&
          |- **get_pricing_procedure**: Get pricing procedure config\n| &&
          |- **run_report**: Run ABAP report and capture ALV output\n| &&
          |- **add_finding**: Record important discoveries\n| &&
          |- **add_source**: Cite key objects consulted (included in final report as references)\n| &&
          |- **create_doc**: Generate markdown documentation (in-memory artifact)\n| &&
          |- **save_document**: Save document to persistent storage (SESSION/USER/GLOBAL scope)\n| &&
          |- **read_document**: Read a saved document by ID or name\n| &&
          |- **list_documents**: List documents in a scope\n| &&
          |- **elevate_document**: Promote a document to higher scope (SESSION->USER->GLOBAL)\n| &&
          |- **list_sessions**: List past investigation sessions (yours or all)\n| &&
          |- **search_sessions**: Search/grep through past session content\n| &&
          |- **get_session_info**: Get full details of a past session\n| &&
          |- **search_documents**: Search through saved documents (knowledge base)\n\n| &&
          |## Large Response Handling\n| &&
          |When a tool returns a large result, it will be truncated and stored in a buffer.\n| &&
          |Use read_buffer(id, offset, length) or search_buffer(id, pattern) to access more.\n\n| &&
          |## Current Investigation\n| &&
          |**Question:** { iv_question }\n| &&
          |**Scope:** { lv_packages }\n\n| &&
          |## Workflow\n| &&
          |1. write_plan - Create your investigation plan (REQUIRED FIRST STEP)\n| &&
          |2. Execute plan items, updating status as you go\n| &&
          |3. Use add_finding to record key discoveries\n| &&
          |4. When done, create_doc with type=summary\n| &&
          |5. Provide concise final answer\n\n| &&
          |Be thorough but efficient. Focus on answering the question.\n|.
  ENDMETHOD.

  METHOD investigate.
    " Reset context for new investigation
    mo_context->reset( ).
    mo_context->set_question( iv_question ).
    mo_context->set_packages( mt_packages ).

    " Create session if not provided
    IF mo_session IS NOT BOUND.
      mo_session = zcl_llm_00_session=>new(
        iv_question = iv_question
        it_packages = mt_packages
      ).
      " Update plan tool with session reference
      IF mo_tool_plan IS BOUND.
        mo_tool_plan->set_session( mo_session ).
      ENDIF.
    ENDIF.

    " Start hypervisor run (executor run is tracked inside)
    mo_session->start_hyper_run( ).

    " Build prompt with system context
    DATA(lv_prompt) = build_system_prompt( iv_question ).
    lv_prompt = lv_prompt && |\n\nNow investigate: { iv_question }|.

    " Create executor with our registry and session
    DATA(lo_executor) = zcl_llm_00_executor=>new(
      io_llm      = mo_llm
      io_registry = mo_registry
      io_trace    = mo_trace
      io_session  = mo_session
    ).

    " Run investigation
    DATA(ls_exec_result) = lo_executor->run(
      iv_prompt         = lv_prompt
      iv_max_iterations = iv_max_iterations
    ).

    " Copy findings from context to session
    LOOP AT mo_context->get_findings( ) INTO DATA(ls_finding).
      mo_session->add_finding(
        iv_category = ls_finding-category
        iv_title    = ls_finding-title
        iv_content  = ls_finding-description
      ).
    ENDLOOP.

    " Determine verdict - check if max iterations was hit
    DATA lv_verdict TYPE string.
    DATA lv_feedback TYPE string.
    IF ls_exec_result-success = abap_true.
      lv_verdict = 'COMPLETE'.
      mo_session->set_status( zif_llm_00_session=>c_status_complete ).
    ELSEIF ls_exec_result-answer = 'Max iterations reached'.
      lv_verdict = 'PAUSED'.
      lv_feedback = |Paused after { ls_exec_result-iterations } iterations. Use CONTINUE mode to resume.|.
      mo_session->set_status( zif_llm_00_session=>c_status_paused ).
    ELSE.
      lv_verdict = 'ERROR'.
      lv_feedback = ls_exec_result-error.
    ENDIF.

    mo_session->end_hyper_run(
      iv_verdict  = lv_verdict
      iv_feedback = lv_feedback
    ).

    " Set answer (intermediate or final) and save session
    mo_session->set_answer( ls_exec_result-answer ).
    zcl_llm_00_session_store=>get_instance( )->save( mo_session ).

    " Build result
    rs_-success    = ls_exec_result-success.
    rs_-answer     = ls_exec_result-answer.
    rs_-iterations = ls_exec_result-iterations.
    rs_-tool_calls = ls_exec_result-tool_calls.
    rs_-error      = ls_exec_result-error.
    rs_-findings   = mo_context->get_findings( ).
    rs_-artifacts  = mo_context->get_artifacts( ).
    rs_-session_id = mo_session->get_id( ).
  ENDMETHOD.

  METHOD continue.
    " Use provided session
    mo_session = io_session.
    DATA(ls_data) = mo_session->get_data( ).

    " Restore context from session
    mo_context->reset( ).
    mo_context->set_question( ls_data-question ).
    mo_context->set_packages( ls_data-packages ).

    " Update plan tool with session reference
    IF mo_tool_plan IS BOUND.
      mo_tool_plan->set_session( mo_session ).
    ENDIF.

    " Build continuation prompt with plan state
    DATA(lv_prompt) = build_system_prompt( ls_data-question ).

    " Add current plan state
    DATA(lt_plan) = mo_session->get_plan( ).
    IF lt_plan IS NOT INITIAL.
      lv_prompt = lv_prompt && |\n## CONTINUATION - Current Plan Status:\n|.
      LOOP AT lt_plan INTO DATA(ls_item).
        DATA(lv_status) = SWITCH string( ls_item-status
          WHEN 'completed'   THEN '[DONE]'
          WHEN 'in_progress' THEN '[IN PROGRESS]'
          WHEN 'blocked'     THEN '[BLOCKED]'
          ELSE               '[PENDING]' ).
        lv_prompt = lv_prompt && |{ lv_status } { ls_item-content }\n|.
      ENDLOOP.
    ENDIF.

    " Add existing findings summary
    DATA(lt_findings) = ls_data-findings.
    IF lt_findings IS NOT INITIAL.
      lv_prompt = lv_prompt && |\n## Findings so far ({ lines( lt_findings ) }):\n|.
      LOOP AT lt_findings INTO DATA(ls_f).
        lv_prompt = lv_prompt && |- [{ ls_f-category }] { ls_f-title }\n|.
      ENDLOOP.
    ENDIF.

    lv_prompt = lv_prompt &&
      |\n## Instructions:\n| &&
      |Continue the investigation from where you left off.\n| &&
      |The session was paused after reaching max iterations.\n| &&
      |Review your plan, update status as needed, and continue working.\n| &&
      |Focus on completing pending items.\n|.

    " Add user hint if provided
    IF iv_hint IS NOT INITIAL.
      lv_prompt = lv_prompt && |\n## User Guidance:\n{ iv_hint }\n|.
    ENDIF.

    lv_prompt = lv_prompt && |\nQuestion: { ls_data-question }|.

    " Start new hypervisor run
    mo_session->start_hyper_run( ).

    " Create executor
    DATA(lo_executor) = zcl_llm_00_executor=>new(
      io_llm      = mo_llm
      io_registry = mo_registry
      io_trace    = mo_trace
      io_session  = mo_session
    ).

    " Run continuation
    DATA(ls_exec_result) = lo_executor->run(
      iv_prompt         = lv_prompt
      iv_max_iterations = iv_max_iterations
    ).

    " Copy findings from context to session
    LOOP AT mo_context->get_findings( ) INTO DATA(ls_finding).
      mo_session->add_finding(
        iv_category = ls_finding-category
        iv_title    = ls_finding-title
        iv_content  = ls_finding-description
      ).
    ENDLOOP.

    " End hypervisor run
    DATA(lv_verdict) = COND string(
      WHEN ls_exec_result-success = abap_true THEN 'COMPLETE'
      ELSE 'ERROR'
    ).
    mo_session->end_hyper_run(
      iv_verdict  = lv_verdict
      iv_feedback = ls_exec_result-error
    ).

    " Update answer and save
    IF ls_exec_result-answer IS NOT INITIAL.
      mo_session->set_answer( ls_exec_result-answer ).
    ENDIF.
    zcl_llm_00_session_store=>get_instance( )->save( mo_session ).

    " Build result
    rs_-success    = ls_exec_result-success.
    rs_-answer     = ls_exec_result-answer.
    rs_-iterations = ls_exec_result-iterations.
    rs_-tool_calls = ls_exec_result-tool_calls.
    rs_-error      = ls_exec_result-error.
    rs_-findings   = mo_context->get_findings( ).
    rs_-artifacts  = mo_context->get_artifacts( ).
    rs_-session_id = mo_session->get_id( ).
  ENDMETHOD.

  METHOD get_context.
    ro_ = mo_context.
  ENDMETHOD.

  METHOD get_trace.
    ro_ = mo_trace.
  ENDMETHOD.

  METHOD get_session.
    ro_ = mo_session.
  ENDMETHOD.

ENDCLASS.
