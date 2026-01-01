*&---------------------------------------------------------------------*
*& Report ZLOCAL_ABAP_ANNOTATION
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zlocal_abap_annotation_json_b.

"~ Initializes the report with parameters for folder and file selection, setting the groundwork for processing ABAP annotations.
*~ Defines the report for processing ABAP annotations in a given folder.
*~ This ABAP report processes annotations in ABAP files within a specified folder,
*~ applying transformations and displaying the annotated code.
*~ It utilizes a class-based approach for encapsulating the logic,
*~ leveraging factory methods for instantiation,
*~ and method calls for processing steps.
*~ The report handles file operations, string manipulations, and displays
*~ the processed code, demonstrating a comprehensive example
*~ of ABAP's capabilities in handling file-based input/output operations,
*~ string processing, and dynamic instantiation.

PARAMETERS: p_folder TYPE string DEFAULT 'C:\TEMP\@ABAP\'.
PARAMETERS: p_abap   TYPE string DEFAULT '*prog.abap;*clas.abap;*clas.unit*.abap' LOWER CASE.
PARAMETERS: p_mask   TYPE string DEFAULT '*.env;*.md' LOWER CASE.
PARAMETERS: p_model  TYPE string DEFAULT 'local_exp.env'  LOWER CASE.
PARAMETERS: p_prog   TYPE string DEFAULT 'zcol_177_short.prog.abap' LOWER CASE.
*--------------------------------------------------------------------*

CLASS lcl_ DEFINITION CREATE PRIVATE.
 "~ Defines a private class to encapsulate the logic for processing ABAP annotations.

  PUBLIC SECTION.


    CLASS-METHODS new RETURNING VALUE(ro_) TYPE REF TO lcl_.
    METHODS go.                                            "~ Declares the 'go' method responsible for executing the annotation processing logic.
ENDCLASS.

CLASS lcl_ IMPLEMENTATION.
 "~ Begins the implementation of the class, where methods are defined.

  METHOD new.
 "~ Factory method 'new' for creating instances of the class.


    ro_ = NEW lcl_( ).
  ENDMETHOD.
  METHOD go.
 "~ Implements the 'go' method where the main processing logic is executed.
    DATA(lo_blog) = zcl_blog=>new( object = 'ZCX_' ).      "~ Instantiates a blog object for logging purposes.
    TRY.

        DATA(lo_md) = zcl_markdown=>new( ).                "~ Creates a new markdown processor instance.
*--------------------------------------------------------------------*
        TYPES: ltr_string TYPE RANGE OF string.

        DATA(lo_fl_abap) = zcl_llm_00_file_list_local=>new_from_folder(     "~ Generates a list of ABAP files from the specified folder.
          iv_     = p_folder
          iv_mask = p_abap
         ).

        DATA(lo_fl)     = zcl_llm_00_file_list_local=>new_from_folder(      "~ Generates a list of files based on the provided mask.
          iv_     = p_folder
          iv_mask = p_mask
         ).

        DATA(lo_env) = lo_fl->get_by_name( p_model ).      "~ Retrieves the specified environment file from the file list.
        DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file( lo_env ).   "~ Creates a new lazy loader instance from the environment file.

        DATA(lo_abap) = lo_fl_abap->get_by_name( p_prog  ).      "~ Retrieves the specified ABAP program file from the file list.
        DATA(lv_abap) = lo_abap->get_string( ).            "~ Extracts the content of the ABAP program file as a string.

*        DATA(lo_src) = zcl_col_000_git_source=>new_from_string_and_aqo( lv_abap ).
*        DATA(lt_abap) = lo_src->pps( '{comment-placeholder}' )->get_( ).
        DATA(lt_abap_a) = zcl_llm_00_src=>inject( iv_ = lv_abap ).   "~ Annotates the ABAP code with additional information.
        DATA(lv_abap_a) = zcl_llm=>tab_to_string( lt_abap_a ).   "~ Converts the annotated ABAP code list into a single string.
        cl_demo_output=>display_text( lv_abap_a ).         "~ Displays the annotated ABAP code.
        DATA(lv_tokens) = zcl_llm=>predict_tokens_for_string( lv_abap_a ).  "~ Predicts tokens for the annotated ABAP string.


        DATA(lo_file_to_save) = NEW zcl_eui_file(
           iv_file_name = p_folder && '@' && lo_abap->get_name( )      "~ Prepares a new file object for saving the annotated code.
           iv_xstring   = zcl_llm=>string_to_xstring( lv_abap_a )      "~ Converts the annotated ABAP string to an xstring for file saving.
        ).

        lo_file_to_save->download(                         "~ Initiates the download (save) process for the annotated code file.
          iv_full_path = lo_file_to_save->get_full_path( )       "~ Retrieves the full path for the file to be saved.
        ).
        "   lo_file_to_save->open( ).

        DATA(lo_f_ac) = zcl_llm_00_formula=>new_from_name(       "~ Creates a new formula instance for processing active comments.
                          io_fl      = lo_fl
                          iv_name    = 'active_comments_json'
        ).

        DATA(lo_step_lazy_split) = zcl_llm_00_step_lp_split=>new( lo_llm ). "~ Instantiates a step for lazy splitting of the code.

        DATA(lo_s_ac) = zcl_llm_00_step_lazy_parallel=>new_from_formula(    "~ Creates a step for processing active comments in parallel.
                          io_           = lo_f_ac
                          io_llm        = lo_llm
                          iv_force_json = 'X'
        ).

        DATA(lo_flow) = zcl_llm_00_flow_lazy=>new( VALUE #(      "~ Initializes a flow for lazy processing with defined steps.
          ( lo_step_lazy_split )
          ( lo_s_ac )
        ) ).
        DATA(lo_step)     = lo_flow->to_step( ).           "~ Converts the flow into a processable step.
*   DATA(lv_res)      = lo_step->start( REF #( lt_ ) )->to_string( ).
        DATA(lo_step_res) = lo_step->start( ir_ = REF #( lv_abap_a ) ).     "~ Starts the processing step with the annotated ABAP code as input.
        DATA(lr_res) = lo_step_res->collect( ).            "~ Collects the result from the processing step.
        DATA(lr_flatten) = zcl_llm_00_json=>flatten_dref( lr_res ).    "~ Flattens the deep reference structure of the result.
        "DATA(lv_res) = lo_step_res->to_string( ).
        DATA(lv_res) = zcl_llm_00_string=>_to_string( lr_flatten ).    "~ Converts the flattened result into a string for display.

        cl_demo_output=>display_text( lv_res ).            "~ Displays the final result string.

        DATA(lo_eac) = zcl_llm_00_eac_json=>new( ).        "~ Instantiates an object for extracting active comments from JSON.
        DATA(lt_ac) = lo_eac->extract( lv_res ).           "~ Extracts active comments from the result string.
        DATA(lv_annotated_abap) = lo_eac->merge(           "~ Merges the extracted active comments with the annotated ABAP code.
          iv_src = lv_abap_a
          it_ac  = lt_ac
        ).

*    DATA(lv_html) = lo_md->text( lv_annotated_abap ).
        cl_demo_output=>display_text( lv_annotated_abap ).       "~ Displays the final annotated ABAP code with active comments.

        " Save the final annotated ABAP code with active comments to a new file
        DATA(lo_str_a) = zcl_llm_00_string=>new_from_string( lv_annotated_abap ). "~ Creates a string object from the final annotated ABAP code.

        DATA(lo_file_final) = NEW zcl_eui_file(
          iv_file_name = p_folder && '@' && lo_abap->get_name( ) && '_annotated' "~ Prepares a new file object for saving the final annotated code.
          iv_xstring   = lo_str_a->to_xstring(  )          "~ Converts the final annotated ABAP code into an xstring for saving.
        ).

        lo_file_final->download(                           "~ Initiates the download (save) process for the final annotated code file.
          iv_full_path = lo_file_final->get_full_path( )   "~ Retrieves the full path for the final annotated code file to be saved.
        ).

      CATCH BEFORE UNWIND zcx_s INTO DATA(lx_s).
        lo_blog->add( lx_s ).                              "~ Logs any caught exceptions during processing.
        lo_blog->fullscreen( ).                            "~ Displays the logged exceptions in full screen.

        IF lx_s->is_resumable = 'X'.
          RESUME.
        ENDIF.

    ENDTRY.

  ENDMETHOD.
ENDCLASS.

INITIALIZATION.
  DATA(go_) = lcl_=>new( ).                                "~ Instantiates the main class object during the initialization phase.

AT SELECTION-SCREEN.


  CASE sy-ucomm.

    WHEN 'ONLI'.
      go_->go( ).                                          "~ Executes the main processing logic upon user command.

    WHEN OTHERS.
  ENDCASE.


* "~ This ABAP report automates the processing of ABAP annotations within specified files, including extracting, annotating, and saving the processed code. It leverages class-based design for encapsulating the logic, demonstrating file I/O, string
*manipulation, and dynamic object instantiation. The report handles user inputs for file selection, processes annotations, and outputs the annotated code, showcasing ABAP's capabilities in handling complex text processing tasks.
