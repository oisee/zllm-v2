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
              p_env TYPE string DEFAULT 'DEFAULT.ENV' LOWER CASE.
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
* Value Request for Question (F4 popup editor)
*----------------------------------------------------------------------*
AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_quest.
  DATA: lt_dynp TYPE TABLE OF dynpread,
        ls_dynp TYPE dynpread,
        lv_text TYPE string.

  " Read current screen value
  ls_dynp-fieldname = 'P_QUEST'.
  APPEND ls_dynp TO lt_dynp.
  CALL FUNCTION 'DYNP_VALUES_READ'
    EXPORTING
      dyname     = sy-repid
      dynumb     = sy-dynnr
    TABLES
      dynpfields = lt_dynp
    EXCEPTIONS
      OTHERS     = 1.
  IF sy-subrc = 0.
    READ TABLE lt_dynp INTO ls_dynp INDEX 1.
    lv_text = ls_dynp-fieldvalue.
  ENDIF.

  " Call text editor popup
  CALL FUNCTION 'POPUP_GET_STRING_USER_SIZED'
    EXPORTING
      text      = lv_text
      titel     = 'Investigation Question'
      columns   = 100
      rows      = 10
    IMPORTING
      answer    = lv_text
    EXCEPTIONS
      cancelled = 1
      OTHERS    = 2.

  IF sy-subrc = 0.
    p_quest = lv_text.
  ENDIF.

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

*----------------------------------------------------------------------*
* Unit Tests - Step-by-step diagnosis of zcx_s failures
*----------------------------------------------------------------------*

"! Test Step 1: Environment file access
CLASS ltcl_step1_env_file DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS test_env_file_readable FOR TESTING.
    METHODS test_env_content_valid FOR TESTING.
ENDCLASS.

CLASS ltcl_step1_env_file IMPLEMENTATION.
  METHOD test_env_file_readable.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new(
          iv_bin  = lv_bin
          iv_name = 'DEFAULT.ENV'
        ).
        cl_abap_unit_assert=>assert_bound(
          act = lo_file
          msg = |DEFAULT.env file should be readable from { lv_bin }|
        ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( |zcx_s reading .env: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_env_content_valid.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new(
          iv_bin  = lv_bin
          iv_name = 'DEFAULT.ENV'
        ).
        DATA(lv_content) = lo_file->get_string( ).
        cl_abap_unit_assert=>assert_not_initial(
          act = lv_content
          msg = |.env file should have content|
        ).
        " Check for required keys
        cl_abap_unit_assert=>assert_true(
          act = xsdbool( lv_content CS 'MODEL=' OR lv_content CS 'API_KEY=' )
          msg = |.env should contain MODEL= or API_KEY=|
        ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( |zcx_s getting .env content: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

"! Test Step 2: LLM creation from file
CLASS ltcl_step2_llm_creation DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS test_llm_from_file FOR TESTING.
    METHODS test_llm_config_valid FOR TESTING.
ENDCLASS.

CLASS ltcl_step2_llm_creation IMPLEMENTATION.
  METHOD test_llm_from_file.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new(
          iv_bin  = lv_bin
          iv_name = 'DEFAULT.ENV'
        ).
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
        cl_abap_unit_assert=>assert_bound(
          act = lo_llm
          msg = |LLM should be created from .env file|
        ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( |zcx_s creating LLM: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_llm_config_valid.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new(
          iv_bin  = lv_bin
          iv_name = 'DEFAULT.ENV'
        ).
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
        DATA(ls_config) = lo_llm->get_config( ).
        cl_abap_unit_assert=>assert_not_initial(
          act = ls_config-model_name
          msg = |LLM config should have model_name|
        ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( |zcx_s getting config: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

"! Test Step 3: Research agent creation
CLASS ltcl_step3_agent DEFINITION FINAL FOR TESTING
  DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS test_agent_creation FOR TESTING.
    METHODS test_agent_with_trace FOR TESTING.
ENDCLASS.

CLASS ltcl_step3_agent IMPLEMENTATION.
  METHOD test_agent_creation.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new(
          iv_bin  = lv_bin
          iv_name = 'DEFAULT.ENV'
        ).
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).

        DATA(lt_packages) = VALUE string_table( ( |$ZLLM_00| ) ).
        DATA(lo_agent) = zcl_llm_00_research_agent=>new(
          io_llm      = lo_llm
          it_packages = lt_packages
        ).

        cl_abap_unit_assert=>assert_bound(
          act = lo_agent
          msg = |Research agent should be created|
        ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( |zcx_s creating agent: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_agent_with_trace.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new(
          iv_bin  = lv_bin
          iv_name = 'DEFAULT.ENV'
        ).
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
        DATA(lo_trace) = zcl_llm_00_trace=>new(
          iv_level   = 2
          iv_console = abap_false
        ).

        DATA(lt_packages) = VALUE string_table( ( |$ZLLM_00| ) ).
        DATA(lo_agent) = zcl_llm_00_research_agent=>new(
          io_llm      = lo_llm
          io_trace    = lo_trace
          it_packages = lt_packages
        ).

        cl_abap_unit_assert=>assert_bound(
          act = lo_agent
          msg = |Research agent should be created with trace|
        ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( |zcx_s creating agent with trace: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

"! Test Step 4: Actual investigation (makes LLM calls)
CLASS ltcl_step4_investigation DEFINITION FINAL FOR TESTING
  DURATION LONG RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS test_simple_investigation FOR TESTING.
ENDCLASS.

CLASS ltcl_step4_investigation IMPLEMENTATION.
  METHOD test_simple_investigation.
    TRY.
        DATA(lv_bin) = |$ZRAY_{ sy-uname }|.
        DATA(lo_file) = zcl_llm_00_file_bin=>new(
          iv_bin  = lv_bin
          iv_name = 'DEFAULT.ENV'
        ).
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_file ).
        DATA(lo_trace) = zcl_llm_00_trace=>new(
          iv_level   = 2
          iv_console = abap_false
        ).

        DATA(lt_packages) = VALUE string_table( ( |$ZLLM_00| ) ).
        DATA(lo_agent) = zcl_llm_00_research_agent=>new(
          io_llm      = lo_llm
          io_trace    = lo_trace
          it_packages = lt_packages
        ).

        " Simple question with limited iterations
        DATA(ls_result) = lo_agent->investigate(
          iv_question       = 'List 3 classes in the package'
          iv_max_iterations = 3
        ).

        cl_abap_unit_assert=>assert_not_initial(
          act = ls_result-answer
          msg = |Investigation should return an answer|
        ).
      CATCH zcx_s INTO DATA(lx_err).
        cl_abap_unit_assert=>fail( |zcx_s during investigation: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
