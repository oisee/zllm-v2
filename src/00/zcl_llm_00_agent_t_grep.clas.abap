CLASS zcl_llm_00_agent_t_grep DEFINITION PUBLIC FINAL
  INHERITING FROM zcl_llm_00_tool_custom CREATE PUBLIC.

  PROTECTED SECTION.
    METHODS get_name        REDEFINITION.
    METHODS get_description REDEFINITION.
    METHODS define_params   REDEFINITION.
    METHODS execute         REDEFINITION.

  PRIVATE SECTION.
    CONSTANTS c_max_objects TYPE i VALUE 100.
    CONSTANTS c_max_matches TYPE i VALUE 50.

    TYPES: BEGIN OF ty_match,
             object_name TYPE sobj_name,
             object_type TYPE trobjtype,
             line_num    TYPE i,
             line_text   TYPE string,
           END OF ty_match,
           tt_matches TYPE STANDARD TABLE OF ty_match WITH EMPTY KEY.

    METHODS search_in_source
      IMPORTING iv_pattern TYPE string
                iv_name    TYPE sobj_name
                iv_type    TYPE trobjtype
      CHANGING  ct_matches TYPE tt_matches.

    METHODS get_source_lines
      IMPORTING iv_name    TYPE sobj_name
                iv_type    TYPE trobjtype
      RETURNING VALUE(rt_) TYPE string_table.

ENDCLASS.

CLASS zcl_llm_00_agent_t_grep IMPLEMENTATION.

  METHOD get_name.
    rv_ = 'grep_source'.
  ENDMETHOD.

  METHOD get_description.
    rv_ = 'Search for pattern in ABAP source code across packages. ' &&
          'Finds matching lines in programs, classes, functions.'.
  ENDMETHOD.

  METHOD define_params.
    add_param( iv_name = 'pattern'
               iv_desc = 'Text pattern to search (case-insensitive)' ).
    add_param( iv_name = 'packages'
               iv_desc = 'Package pattern(s), comma-separated'
               iv_required = abap_false ).
    add_param( iv_name = 'object_pattern'
               iv_desc = 'Object name pattern. Default: Z*'
               iv_required = abap_false ).
    add_param( iv_name = 'max_results'
               iv_type = 'integer'
               iv_desc = 'Max matches. Default: 50'
               iv_required = abap_false ).
  ENDMETHOD.

  METHOD execute.
    DATA lt_matches TYPE tt_matches.
    DATA lt_objects TYPE STANDARD TABLE OF tadir.
    DATA lt_packages TYPE string_table.
    DATA lv_max TYPE i.

    DATA(lv_pattern) = get_arg( 'pattern' ).
    DATA(lv_packages) = get_arg( 'packages' ).
    DATA(lv_obj_pattern) = get_arg( 'object_pattern' ).
    lv_max = get_arg_int( 'max_results' ).

    IF lv_pattern IS INITIAL.
      fail( 'Parameter pattern is required' ).
      RETURN.
    ENDIF.

    IF lv_max <= 0. lv_max = c_max_matches. ENDIF.
    IF lv_obj_pattern IS INITIAL. lv_obj_pattern = 'Z*'. ENDIF.

    DATA(lv_obj_like) = to_upper( lv_obj_pattern ).
    REPLACE ALL OCCURRENCES OF '*' IN lv_obj_like WITH '%'.

    IF lv_packages IS NOT INITIAL.
      SPLIT lv_packages AT ',' INTO TABLE lt_packages.
    ENDIF.

    IF lt_packages IS INITIAL.
      SELECT pgmid, object, obj_name, devclass FROM tadir
        WHERE pgmid = 'R3TR' AND obj_name LIKE @lv_obj_like
          AND object IN ('PROG','CLAS','FUGR','INTF')
        INTO CORRESPONDING FIELDS OF TABLE @lt_objects
        UP TO @c_max_objects ROWS.
    ELSE.
      LOOP AT lt_packages INTO DATA(lv_pkg).
        DATA(lv_pkg_like) = to_upper( lv_pkg ).
        REPLACE ALL OCCURRENCES OF '*' IN lv_pkg_like WITH '%'.
        CONDENSE lv_pkg_like.
        SELECT pgmid, object, obj_name, devclass FROM tadir
          WHERE pgmid = 'R3TR' AND obj_name LIKE @lv_obj_like
            AND devclass LIKE @lv_pkg_like
            AND object IN ('PROG','CLAS','FUGR','INTF')
          APPENDING CORRESPONDING FIELDS OF TABLE @lt_objects
          UP TO @c_max_objects ROWS.
      ENDLOOP.
    ENDIF.

    IF lines( lt_objects ) = 0.
      rv_ = |No objects found|.
      RETURN.
    ENDIF.

    LOOP AT lt_objects INTO DATA(ls_obj).
      IF lines( lt_matches ) >= lv_max. EXIT. ENDIF.
      search_in_source( EXPORTING iv_pattern = lv_pattern
                                  iv_name = ls_obj-obj_name
                                  iv_type = ls_obj-object
                        CHANGING ct_matches = lt_matches ).
    ENDLOOP.

    IF lines( lt_matches ) = 0.
      rv_ = |No matches for "{ lv_pattern }" in { lines( lt_objects ) } objects|.
      RETURN.
    ENDIF.

    rv_ = |Found { lines( lt_matches ) } matches:\n|.
    DATA lv_prev TYPE sobj_name.
    LOOP AT lt_matches INTO DATA(ls_m).
      IF ls_m-object_name <> lv_prev.
        rv_ = rv_ && |\n{ ls_m-object_type } { ls_m-object_name }:\n|.
        lv_prev = ls_m-object_name.
      ENDIF.
      DATA lv_txt TYPE string.
      lv_txt = ls_m-line_text.
      IF strlen( lv_txt ) > 80. lv_txt = lv_txt(77) && '...'. ENDIF.
      rv_ = rv_ && |  { ls_m-line_num WIDTH = 5 }: { lv_txt }\n|.
    ENDLOOP.
  ENDMETHOD.

  METHOD search_in_source.
    DATA(lt_src) = get_source_lines( iv_name = iv_name iv_type = iv_type ).
    DATA(lv_pat) = to_upper( iv_pattern ).
    LOOP AT lt_src INTO DATA(lv_line).
      DATA(lv_chk) = to_upper( lv_line ).
      IF lv_chk CS lv_pat.
        APPEND VALUE #( object_name = iv_name object_type = iv_type
                        line_num = sy-tabix line_text = lv_line ) TO ct_matches.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_source_lines.
    DATA lt_src TYPE TABLE OF string.
    DATA lv_prog TYPE syrepid.
    CASE iv_type.
      WHEN 'PROG'.
        lv_prog = iv_name.
        READ REPORT lv_prog INTO lt_src.
        IF sy-subrc = 0. rt_ = lt_src. ENDIF.
      WHEN 'CLAS'.
        lv_prog = cl_oo_classname_service=>get_cs_name( CONV #( iv_name ) ).
        READ REPORT lv_prog INTO lt_src.
        IF sy-subrc = 0. rt_ = lt_src. ENDIF.
      WHEN 'INTF'.
        lv_prog = cl_oo_classname_service=>get_interfacepool_name( CONV #( iv_name ) ).
        READ REPORT lv_prog INTO lt_src.
        IF sy-subrc = 0. rt_ = lt_src. ENDIF.
      WHEN 'FUGR'.
        lv_prog = |SAPL{ iv_name(26) }|.
        READ REPORT lv_prog INTO lt_src.
        IF sy-subrc = 0. rt_ = lt_src. ENDIF.
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
