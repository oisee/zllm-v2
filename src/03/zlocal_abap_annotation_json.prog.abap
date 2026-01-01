*&---------------------------------------------------------------------*
*& Report ZLOCAL_ABAP_ANNOTATION
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zlocal_abap_annotation_json.
*~ Defines the report for processing ABAP annotations in a given folder.
*~ This ABAP report processes annotations in ABAP files within a specified folder,
*  applying transformations and displaying the annotated code.
*  It utilizes a class-based approach for encapsulating the logic,
*  leveraging factory methods for instantiation,
*  and method calls for processing steps.
*  The report handles file operations, string manipulations, and displays
*  the processed code, demonstrating a comprehensive example
*  of ABAP's capabilities in handling file-based input/output operations,
*  string processing, and dynamic instantiation.

PARAMETERS: p_pfold  TYPE string DEFAULT 'C:\TEMP\@ABAP\SRC\OUT_INJ\'.
PARAMETERS: p_folder TYPE string DEFAULT 'C:\TEMP\@ABAP\'.
*PARAMETERS: p_pack   TYPE string DEFAULT '$ZLLM_00'.
PARAMETERS: p_abap   TYPE string DEFAULT '*prog.abap;*clas.abap;*clas.unit*.abap' LOWER CASE.
PARAMETERS: p_mask   TYPE string DEFAULT '*.env;*.md' LOWER CASE.
PARAMETERS: p_model  TYPE string DEFAULT 'local.env'  LOWER CASE.
"PARAMETERS: p_prog   TYPE string DEFAULT 'short.clas.abap' LOWER CASE.
PARAMETERS: p_prog   TYPE string DEFAULT '@ZCOL_003.PROG.abap' LOWER CASE.
*--------------------------------------------------------------------*

CLASS lcl_ DEFINITION CREATE PRIVATE.
*~ Class definition for encapsulating the core logic of the report.
  PUBLIC SECTION.
    INTERFACES: zif_llm_00_trace.
*~ Public section declaring a factory method and a processing method.
    CLASS-METHODS new RETURNING VALUE(ro_) TYPE REF TO lcl_.
    METHODS go. "~ Method for executing the main logic of the report.
ENDCLASS.

CLASS lcl_ IMPLEMENTATION.
*~ Implementation of the class containing all operational methods.
  METHOD new.
*~ Factory method implementation to instantiate the class.
*~ Instantiates a new object of the class within the factory method.
    ro_ = NEW lcl_( ).

*    zcl_llm_00_flow_lazy=>_debug(
*      iv_ = 'X'
*      io_ = ro_
*    ).
*
*    zcl_llm_00_flow_lazy_parallel=>_debug(
*      iv_ = 'X'
*      io_ = ro_
*    ).
*
*    zcl_llm_00_step_lazy=>_debug(
*      iv_ = 'X'
*      io_ = ro_
*    ).
*
*    zcl_llm_00_step_lazy_parallel=>_debug(
*      iv_ = 'X'
*      io_ = ro_
*    ).

  ENDMETHOD.
  METHOD go.
    DATA(lo_blog) = zcl_blog=>new( object = 'ZCX_' ).
    TRY.

*~ Implementation of the 'go' method where the main processing occurs.
*        DATA(lo_md) = zcl_markdown=>new( ). "~ Instantiates a markdown processor.
*--------------------------------------------------------------------*
        TYPES: ltr_string TYPE RANGE OF string.

        DATA(lo_fl_abap) = zcl_llm_00_file_list_local=>new_from_folder( "~ Creates a file list object for ABAP files in the specified folder.
          iv_     = p_pfold
          iv_mask = p_abap
         ).

        DATA(lo_fl)     = zcl_llm_00_file_list_local=>new_from_folder( "~ Creates a file list object for mask files in the specified folder.
          iv_     = p_folder
          iv_mask = p_mask
         ).

        DATA(lo_env) = lo_fl->get_by_name( p_model ). "~ Retrieves the environment configuration file by name.
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file(
         lo_env
        ). "~ Instantiates a lazy loading manager with the environment file.

        DATA(lo_abap) = lo_fl_abap->get_by_name( p_prog  ). "~ Retrieves a specific ABAP file by name.
        DATA(lv_abap) = lo_abap->get_string( ). "~ Extracts the content of the ABAP file as a string.

*        DATA(lo_src) = zcl_col_000_git_source=>new_from_string_and_aqo( lv_abap ). "~ Creates a source code object from the ABAP string.
*        DATA(lt_abap) = lo_src->pps( '{comment-placeholder}' )->get_( ). "~ Processes the ABAP source code to apply annotations.
*        DATA(lt_abap_a) = zcl_llm_00_src=>annotate( iv_ = lv_abap ).
*        DATA(lv_abap_a) = zcl_llm=>tab_to_string( lt_abap_a ).
        cl_demo_output=>display_text( lv_abap ).
        DATA(lv_tokens) = zcl_llm=>predict_tokens_for_string( lv_abap ).

*~ Instantiates a file object to save the annotated code.
        DATA(lo_file_to_save) = NEW zcl_eui_file(
           iv_file_name = p_pfold && '@' && lo_abap->get_name( ) "~ Sets the file name for saving the annotated code.
           iv_xstring   = zcl_llm=>string_to_xstring( lv_abap ) "~ Converts the annotated code into an xstring for saving.
        ).

        lo_file_to_save->download( "~ Initiates the download of the annotated code file.
          iv_full_path = lo_file_to_save->get_full_path( ) "~ Retrieves the full path of the saved annotated code file.
        ).
        "   lo_file_to_save->open( ).

        DATA(lo_f_ac) = zcl_llm_00_formula=>new_from_name( "~ Instantiates a formula processor for active comments.
                          io_fl      = lo_fl
                          iv_name    = 'active_comments_json'
        ).


        DATA(lo_step_lazy_split) = zcl_llm_00_step_lp_split=>new( lo_llm ).

        DATA(lo_s_ac) = zcl_llm_00_step_lazy_parallel=>new_from_formula( "~ Creates a lazy parallel processing step for active comments.
                          io_           = lo_f_ac
                          io_llm        = lo_llm
                          iv_force_json = 'X'
        ).

        DATA(lo_flow) = zcl_llm_00_flow_lazy=>new( VALUE #( "~ Instantiates a flow controller for managing processing steps.
          ( lo_step_lazy_split )
          ( lo_s_ac )
        ) ).
        DATA(lo_step)     = lo_flow->to_step( ). "~ Converts the flow into a processing step.
*   DATA(lv_res)      = lo_step->start( REF #( lt_ ) )->to_string( ).
        DATA(lo_step_res) = lo_step->start( ir_ = REF #( lv_abap ) ). "~ Starts the processing step with the annotated ABAP code.
        DATA(lr_res) = lo_step_res->collect( ).
        DATA(lr_flatten) = zcl_llm_00_json=>flatten_dref( lr_res ).
        "DATA(lv_res) = lo_step_res->to_string( ). "~ Converts the result of the processing step into a string.
        DATA(lv_res) = zcl_llm_00_string=>_to_string( lr_flatten ).

        cl_demo_output=>display_text( lv_res ). "~ Displays the final result of the processing.

        DATA(lo_eac) = zcl_llm_00_eac_json=>new( ).
        DATA(lt_ac) = lo_eac->extract( lv_res ).
        DATA(lv_annotated_abap) = lo_eac->merge(
          iv_src = lv_abap
          it_ac  = lt_ac
        ).

*    DATA(lv_html) = lo_md->text( lv_annotated_abap ).
        cl_demo_output=>display_text( lv_annotated_abap ). "~ Displays the ABAP code with merged active comments.

        " Save the final annotated ABAP code with active comments to a new file
        DATA(lo_str_a) = zcl_llm_00_string=>new_from_string( lv_annotated_abap ). "~ Creates a string processor object from the annotated ABAP code.
        DATA(lo_file_final) = NEW zcl_eui_file(
          iv_file_name = p_pfold && '@' && lo_abap->get_name( ) && '_annotated' "~ Sets the file name for saving the final annotated code.
          iv_xstring   = lo_str_a->to_xstring(  ) "~ Converts the final annotated code into an xstring for saving.
        ).

        lo_file_final->download( "~ Initiates the download of the final annotated code file.
          iv_full_path = lo_file_final->get_full_path( ) "~ Retrieves the full path of the saved final annotated code file.
        ).

      CATCH zcx_eui_exception INTO DATA(lx_eui).
        zcl_cpu=>ok( lx_eui ).
      CATCH BEFORE UNWIND zcx_s INTO DATA(lx_s).
        lo_blog->add( lx_s ).
        lo_blog->fullscreen( ).
        IF lx_s->is_resumable = 'X'.
          RESUME.
        ENDIF.

    ENDTRY.

  ENDMETHOD.

  METHOD zif_llm_00_trace~in.
    cl_demo_output=>display( `in:` && zif_col=>n && iv_ ).
  ENDMETHOD.

  METHOD zif_llm_00_trace~out.
    cl_demo_output=>display( `out:` && zif_col=>n && iv_ ).
  ENDMETHOD.
ENDCLASS.

INITIALIZATION.
  DATA(go_) = lcl_=>new( ). "~ Instantiates the main class object during initialization.

AT SELECTION-SCREEN.

*~ Handles user commands at the selection screen.
  CASE sy-ucomm.
*~ Executes the main processing logic when the 'ONLI' command is triggered.
    WHEN 'ONLI'.
      go_->go( ). "~ Calls the 'go' method of the instantiated class object.
*~ Handles other user commands with no specific action.
    WHEN OTHERS.
  ENDCASE.
