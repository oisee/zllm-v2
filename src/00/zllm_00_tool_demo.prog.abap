*&---------------------------------------------------------------------*
*& Report ZLLM_00_TOOL_DEMO
*&---------------------------------------------------------------------*
*& Demonstrates the Tool Layer for LLM interactions
*& - Tool registration (Function Module wrapper)
*& - Tool registration (Static Method wrapper)
*& - Tool registration (Custom stateful tools)
*& - Tool execution via Executor (agent loop)
*& - Trace logging
*&---------------------------------------------------------------------*
REPORT zllm_00_tool_demo.

*----------------------------------------------------------------------*
* Selection Screen
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE lv_t1.
  PARAMETERS: p_bin    TYPE zllm_00_bin-bin DEFAULT 'ZLLM' OBLIGATORY.
  PARAMETERS: p_name   TYPE zllm_00_bin-name DEFAULT '.env' LOWER CASE OBLIGATORY.
  PARAMETERS: p_prompt TYPE char255 DEFAULT 'What is the current date and time?' LOWER CASE OBLIGATORY.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE lv_t2.
  PARAMETERS: p_fm1 TYPE tfdir-funcname DEFAULT 'RFC_SYSTEM_INFO'.
  PARAMETERS: p_fm2 TYPE tfdir-funcname.
  PARAMETERS: p_fm3 TYPE tfdir-funcname.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b4 WITH FRAME TITLE lv_t4.
  PARAMETERS: p_cls1 TYPE seoclsname.
  PARAMETERS: p_mth1 TYPE seocpdname.
  PARAMETERS: p_cls2 TYPE seoclsname.
  PARAMETERS: p_mth2 TYPE seocpdname.
SELECTION-SCREEN END OF BLOCK b4.

SELECTION-SCREEN BEGIN OF BLOCK b5 WITH FRAME TITLE lv_t5.
  PARAMETERS: p_cntr AS CHECKBOX DEFAULT ' '.  " Counter tool
  PARAMETERS: p_note AS CHECKBOX DEFAULT ' '.  " Notepad tool
SELECTION-SCREEN END OF BLOCK b5.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE lv_t3.
  PARAMETERS: p_maxitr TYPE i DEFAULT 5.
  PARAMETERS: p_trace  TYPE i DEFAULT 2.  " 1=basic, 2=tools, 3=detail
  PARAMETERS: p_cons   AS CHECKBOX DEFAULT 'X'.
SELECTION-SCREEN END OF BLOCK b3.

*----------------------------------------------------------------------*
* Initialization
*----------------------------------------------------------------------*
INITIALIZATION.
  lv_t1 = 'LLM Configuration'.
  lv_t2 = 'Tools (Function Modules)'.
  lv_t3 = 'Execution Options'.
  lv_t4 = 'Tools (Static Methods)'.
  lv_t5 = 'Custom Stateful Tools'.

*----------------------------------------------------------------------*
* Main Logic
*----------------------------------------------------------------------*
START-OF-SELECTION.

  DATA: lv_bin    TYPE string,
        lv_name   TYPE string,
        lv_prompt TYPE string.

  lv_bin    = p_bin.
  lv_name   = p_name.
  lv_prompt = p_prompt.

  TRY.
      cl_demo_output=>begin_section( 'ZLLM Tool Layer Demo' ).

      " ---------------------------------------------------------------
      " 1. Create Trace Handler
      " ---------------------------------------------------------------
      DATA(lo_trace) = zcl_llm_00_trace=>new(
        iv_level   = p_trace
        iv_console = COND #( WHEN p_cons = 'X' THEN abap_true ELSE abap_false )
      ).

      " ---------------------------------------------------------------
      " 2. Create LLM from BIN virtual FS and Check Capabilities
      " ---------------------------------------------------------------
      DATA(lo_file) = zcl_llm_00_file_bin=>new( iv_bin = lv_bin iv_name = lv_name ).
      DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).

      DATA(ls_config) = lo_llm->get_config( ).
      DATA(lv_model) = ls_config-model_name.
      DATA(lo_caps) = zcl_llm_00_capabilities=>new( lv_model ).
      DATA(ls_caps) = lo_caps->get_capabilities( ).

      cl_demo_output=>write_text( |BIN/Name: { lv_bin }/{ lv_name }| ).
      cl_demo_output=>write_text( |Model: { lv_model }| ).
      cl_demo_output=>write_text( |Family: { ls_caps-model_family }| ).
      cl_demo_output=>write_text( |Supports Tools: { ls_caps-supports_tools }| ).
      cl_demo_output=>write_text( |Supports JSON: { ls_caps-supports_json_mode }| ).
      cl_demo_output=>line( ).

      " ---------------------------------------------------------------
      " 3. Create Tool Registry
      " ---------------------------------------------------------------
      DATA(lo_registry) = zcl_llm_00_tool_registry=>new( ).
      lo_registry->set_trace( lo_trace ).

      " Register Function Modules as tools
      IF p_fm1 IS NOT INITIAL.
        lo_registry->register_fm( iv_fm = p_fm1 ).
      ENDIF.
      IF p_fm2 IS NOT INITIAL.
        lo_registry->register_fm( iv_fm = p_fm2 ).
      ENDIF.
      IF p_fm3 IS NOT INITIAL.
        lo_registry->register_fm( iv_fm = p_fm3 ).
      ENDIF.

      " Register Static Methods as tools
      IF p_cls1 IS NOT INITIAL AND p_mth1 IS NOT INITIAL.
        lo_registry->register_method( iv_class = p_cls1 iv_method = p_mth1 ).
      ENDIF.
      IF p_cls2 IS NOT INITIAL AND p_mth2 IS NOT INITIAL.
        lo_registry->register_method( iv_class = p_cls2 iv_method = p_mth2 ).
      ENDIF.

      " Register Custom Stateful Tools
      IF p_cntr = abap_true.
        lo_registry->register( NEW zcl_llm_00_tool_counter( ) ).
      ENDIF.
      IF p_note = abap_true.
        lo_registry->register( NEW zcl_llm_00_tool_notepad( ) ).
      ENDIF.

      cl_demo_output=>write_text( |Registered Tools: { lo_registry->count( ) }| ).
      LOOP AT lo_registry->get_tool_names( ) INTO DATA(lv_tname).
        cl_demo_output=>write_text( |  - { lv_tname }| ).
      ENDLOOP.
      cl_demo_output=>line( ).

      " Show generated JSON for Claude
      cl_demo_output=>begin_section( 'Tools JSON (Claude)' ).
      cl_demo_output=>write_text( lo_registry->get_tools_json_claude( ) ).
      cl_demo_output=>end_section( ).

      " ---------------------------------------------------------------
      " 4. Create Executor
      " ---------------------------------------------------------------
      DATA(lo_executor) = zcl_llm_00_executor=>new(
        io_llm      = lo_llm
        io_registry = lo_registry
        io_trace    = lo_trace
      ).

      " ---------------------------------------------------------------
      " 5. Execute
      " ---------------------------------------------------------------
      cl_demo_output=>begin_section( 'Execution' ).
      cl_demo_output=>write_text( |Prompt: { lv_prompt }| ).
      cl_demo_output=>line( ).

      DATA(ls_result) = lo_executor->run(
        iv_prompt         = lv_prompt
        iv_max_iterations = p_maxitr
      ).

      " ---------------------------------------------------------------
      " 6. Display Result
      " ---------------------------------------------------------------
      cl_demo_output=>begin_section( 'Result' ).

      IF ls_result-success = abap_true.
        cl_demo_output=>write_text( 'Status: SUCCESS' ).
      ELSE.
        cl_demo_output=>write_text( 'Status: FAILED' ).
      ENDIF.

      cl_demo_output=>write_text( |Iterations: { ls_result-iterations }| ).
      cl_demo_output=>write_text( |Tool Calls: { ls_result-tool_calls }| ).

      IF ls_result-error IS NOT INITIAL.
        cl_demo_output=>write_text( |Error: { ls_result-error }| ).
      ENDIF.

      cl_demo_output=>line( ).
      cl_demo_output=>write_text( 'Answer:' ).
      cl_demo_output=>write_text( ls_result-answer ).
      cl_demo_output=>end_section( ).

      " ---------------------------------------------------------------
      " 7. Display Trace Log
      " ---------------------------------------------------------------
      cl_demo_output=>begin_section( 'Trace Log' ).

      DATA(lt_entries) = lo_trace->get_entries( ).
      LOOP AT lt_entries INTO DATA(ls_entry).
        DATA(lv_ts) = |{ ls_entry-timestamp TIMESTAMP = ISO }|.
        cl_demo_output=>write_text( |{ lv_ts(19) } [{ ls_entry-direction }] { ls_entry-content }| ).
      ENDLOOP.

      cl_demo_output=>end_section( ).

      " ---------------------------------------------------------------
      " 8. Show raw response for debugging
      " ---------------------------------------------------------------
      cl_demo_output=>begin_section( 'Raw LLM Response (debug)' ).
      " Get last OUT entry which is the raw response
      LOOP AT lt_entries INTO ls_entry WHERE direction = 'OUT'.
      ENDLOOP.
      IF sy-subrc = 0.
        cl_demo_output=>write_text( ls_entry-content ).
      ENDIF.
      cl_demo_output=>end_section( ).

      cl_demo_output=>display( ).

    CATCH cx_root INTO DATA(lx_error).
      cl_demo_output=>write_text( |ERROR: { lx_error->get_text( ) }| ).
      cl_demo_output=>display( ).
  ENDTRY.
