CLASS zcl_llm_00_agent_t_pricing DEFINITION
  PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom
  CREATE PUBLIC.

  PUBLIC SECTION.
  PROTECTED SECTION.
    METHODS get_name REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params REDEFINITION.
    METHODS execute REDEFINITION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_llm_00_agent_t_pricing IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'get_pricing_procedure'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Get pricing procedure configuration with condition types. ' &&
          'Queries T683S dynamically if available in the system.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'procedure'
               iv_type = 'string'
               iv_desc = 'Pricing procedure name (e.g., RVAA01). Use * for wildcard.'
               iv_required = abap_true ).
  ENDMETHOD.

  METHOD execute.
    DATA: lv_procedure TYPE string,
          lv_proc_cond TYPE string,
          lv_where     TYPE string,
          lo_result    TYPE REF TO data,
          lo_struct    TYPE REF TO cl_abap_structdescr,
          lo_table     TYPE REF TO cl_abap_tabledescr.

    FIELD-SYMBOLS: <lt_result> TYPE STANDARD TABLE.

    " Get parameters
    lv_procedure = get_arg( 'procedure' ).

    " Handle wildcard
    lv_proc_cond = lv_procedure.
    REPLACE ALL OCCURRENCES OF '*' IN lv_proc_cond WITH '%'.

    " Build WHERE clause
    lv_where = |KALSM LIKE '{ lv_proc_cond }'|.

    " Check if T683S exists and get its structure dynamically
    TRY.
        lo_struct ?= cl_abap_typedescr=>describe_by_name( 'T683S' ).
      CATCH cx_sy_rtti_syntax_error.
        rv_ = 'Pricing tables (T683S) not found in this system. ' &&
              'This tool requires SAP SD pricing configuration tables.'.
        RETURN.
    ENDTRY.

    " Create dynamic table
    lo_table = cl_abap_tabledescr=>create( lo_struct ).
    CREATE DATA lo_result TYPE HANDLE lo_table.
    ASSIGN lo_result->* TO <lt_result>.

    " Dynamic SELECT
    TRY.
        SELECT * FROM ('T683S')
          WHERE (lv_where)
          INTO CORRESPONDING FIELDS OF TABLE @<lt_result>.

        IF sy-subrc <> 0 OR lines( <lt_result> ) = 0.
          fail( |No pricing procedure found matching '{ lv_procedure }'| ).
          RETURN.
        ENDIF.

        " Sort result
        SORT <lt_result> BY ('KALSM') ('STUNR').

        " Format output
        rv_ = |Pricing Procedure Steps for '{ lv_procedure }'| &&
              cl_abap_char_utilities=>newline &&
              |Step  CondType  Procedure| &&
              cl_abap_char_utilities=>newline &&
              |----  --------  ---------| &&
              cl_abap_char_utilities=>newline.

        LOOP AT <lt_result> ASSIGNING FIELD-SYMBOL(<ls_row>).
          ASSIGN COMPONENT 'KALSM' OF STRUCTURE <ls_row> TO FIELD-SYMBOL(<lv_kalsm>).
          ASSIGN COMPONENT 'STUNR' OF STRUCTURE <ls_row> TO FIELD-SYMBOL(<lv_stunr>).
          ASSIGN COMPONENT 'KSCHL' OF STRUCTURE <ls_row> TO FIELD-SYMBOL(<lv_kschl>).
          IF <lv_kalsm> IS ASSIGNED AND <lv_stunr> IS ASSIGNED.
            rv_ = rv_ && |{ <lv_stunr> }  { <lv_kschl> WIDTH = 8 }  { <lv_kalsm> }| &&
                  cl_abap_char_utilities=>newline.
          ENDIF.
        ENDLOOP.

        rv_ = rv_ && cl_abap_char_utilities=>newline &&
              |Found { lines( <lt_result> ) } steps|.

      CATCH cx_root INTO DATA(lx_error).
        fail( |Error querying pricing tables: { lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
