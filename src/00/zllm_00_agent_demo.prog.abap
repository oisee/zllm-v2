*&---------------------------------------------------------------------*
*& Report ZLLM_00_AGENT_DEMO
*&---------------------------------------------------------------------*
*& Demonstrates the ABAP Research Agent capabilities
*& The agent can investigate codebases, analyze dependencies,
*& and generate documentation using LLM-powered tool orchestration.
*&---------------------------------------------------------------------*
REPORT zllm_00_agent_demo.

TABLES: tadir.

*----------------------------------------------------------------------*
* Selection Screen
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE sc_t1.
  PARAMETERS: p_bin TYPE string LOWER CASE,
              p_env TYPE string DEFAULT 'DEFAULT.env' LOWER CASE.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE sc_t2.
  PARAMETERS: p_quest TYPE string LOWER CASE
              DEFAULT 'What objects are in package $ZLLM_00 and what are the main classes?'.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE sc_t3.
  SELECT-OPTIONS: s_pack FOR tadir-devclass DEFAULT '$ZLLM*'.
  PARAMETERS: p_maxitr TYPE i DEFAULT 15.
SELECTION-SCREEN END OF BLOCK b3.

*----------------------------------------------------------------------*
* Initialization
*----------------------------------------------------------------------*
INITIALIZATION.
  sc_t1 = 'LLM Configuration'.
  sc_t2 = 'Investigation Question'.
  sc_t3 = 'Scope & Limits'.
  p_bin = |$ZRAY_{ sy-uname }|.

*----------------------------------------------------------------------*
* Main Processing
*----------------------------------------------------------------------*
START-OF-SELECTION.

  TRY.
      " 1. Create LLM from .env file
      DATA(lo_file) = zcl_llm_00_file_bin=>new(
        iv_bin  = p_bin
        iv_name = p_env
      ).
      DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).

      " 2. Create trace handler
      DATA(lo_trace) = zcl_llm_00_trace=>new(
        iv_level   = 2
        iv_console = abap_true
      ).

      " 3. Collect packages from selection
      DATA lt_packages TYPE string_table.
      LOOP AT s_pack[] INTO DATA(ls_pack).
        APPEND CONV string( ls_pack-low ) TO lt_packages.
      ENDLOOP.

      " 4. Create research agent
      DATA(lo_agent) = zcl_llm_00_research_agent=>new(
        io_llm      = lo_llm
        io_trace    = lo_trace
        it_packages = lt_packages
      ).

      " 5. Show starting info
      cl_demo_output=>begin_section( 'Starting Investigation' ).
      cl_demo_output=>write( |Question: { p_quest }| ).
      cl_demo_output=>write( |Packages: { concat_lines_of( table = lt_packages sep = ', ' ) }| ).
      cl_demo_output=>write( |Max iterations: { p_maxitr }| ).

      " 6. Run investigation
      DATA(ls_result) = lo_agent->investigate(
        iv_question       = p_quest
        iv_max_iterations = p_maxitr
      ).

      " 7. Display results summary
      cl_demo_output=>begin_section( 'Investigation Complete' ).
      cl_demo_output=>write( |Success: { COND string( WHEN ls_result-success = abap_true THEN 'Yes' ELSE 'No' ) }| ).
      cl_demo_output=>write( |Iterations: { ls_result-iterations }| ).
      cl_demo_output=>write( |Tool Calls: { ls_result-tool_calls }| ).

      IF ls_result-error IS NOT INITIAL.
        cl_demo_output=>write( |Error: { ls_result-error }| ).
      ENDIF.

      " 8. Display answer
      cl_demo_output=>begin_section( 'Answer' ).
      cl_demo_output=>write( ls_result-answer ).

      " 9. Display findings
      IF ls_result-findings IS NOT INITIAL.
        cl_demo_output=>begin_section( |Findings ({ lines( ls_result-findings ) })| ).
        LOOP AT ls_result-findings INTO DATA(ls_finding).
          cl_demo_output=>write( |--- { ls_finding-title } [{ ls_finding-severity }] ---| ).
          cl_demo_output=>write( |Category: { ls_finding-category }| ).
          IF ls_finding-source IS NOT INITIAL.
            cl_demo_output=>write( |Source: { ls_finding-source }| ).
          ENDIF.
          cl_demo_output=>write( ls_finding-description ).
          cl_demo_output=>line( ).
        ENDLOOP.
      ENDIF.

      " 10. Display artifacts
      IF ls_result-artifacts IS NOT INITIAL.
        cl_demo_output=>begin_section( |Generated Documents ({ lines( ls_result-artifacts ) })| ).
        LOOP AT ls_result-artifacts INTO DATA(ls_artifact).
          cl_demo_output=>write( |=== { ls_artifact-name } ({ ls_artifact-type }) ===| ).
          cl_demo_output=>write( |Size: { strlen( ls_artifact-content ) } chars| ).
          cl_demo_output=>line( ).
          cl_demo_output=>write( ls_artifact-content ).
          cl_demo_output=>line( ).
        ENDLOOP.
      ENDIF.

      " 11. Display output
      cl_demo_output=>display( ).

    CATCH cx_root INTO DATA(lx_err).
      cl_demo_output=>begin_section( 'Error' ).
      cl_demo_output=>write( lx_err->get_text( ) ).
      cl_demo_output=>display( ).
  ENDTRY.
