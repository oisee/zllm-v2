*&---------------------------------------------------------------------*
*& Report ZLLM_01_YAML_TEST
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT zllm_01_yaml_test.

*CLASS lcl_ DEFINITION.
*  PUBLIC SECTION.
*    METHODS parse_yaml
*      IMPORTING it_        TYPE string_t
*      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_json.
*
*    METHODS parse_yaml_array
*      IMPORTING it_        TYPE string_t
*      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_json.
**    DATA mt_ TYPE string_t.
*    DATA mv_index TYPE i.
*ENDCLASS.
*
*CLASS lcl_ IMPLEMENTATION.
*  "$. region    {
*  " Recursive parser for YAML
*  METHOD parse_yaml.
*    ro_ ?= zcl_llm_00_kv=>new( ).
*    DO lines( it_ ) TIMES.
*      ADD 1 TO mv_index.
*      DATA(lr_) = REF #( it_[ mv_index ] OPTIONAL ).
*      IF lr_ IS NOT BOUND.
*        RETURN.
*      ENDIF.
*
*      " Determine if the line is a key-value pair or part of an array
*      DATA(lv_key) = substring_before(
*        val = COND #( WHEN lv_line CP '*:*' THEN lv_line ELSE '' )
*        sub = ':'
*      ).
*      DATA(lv_value) = substring_after(
*        val = lv_line
*        sub = ':'
*      ).
*
*      IF lv_key IS NOT INITIAL AND lv_value IS NOT INITIAL.
*        " It's a key-value pair
*        ro_->append( VALUE #(
*          k = lv_key
*          v = parse_yaml( it_ )->to_json( )
*       ) ).
*      ELSEIF lv_line CP '*-*'.
*        " It's part of an array
*        DATA(lv_array_value) = substring_after(
*          val =  lv_line
*          sub = '- '
*        ).
*
*      ENDIF.
*      " Recursive call to parse the next line
*
*    ENDDO.
*  ENDMETHOD.
*
*  METHOD parse_yaml_array.
*    DATA lo_ TYPE REF TO zcl_llm_00_array.
*    ro_ ?= zcl_llm_00_kv=>new( ).
*    DO lines( it_ ) TIMES.
*      ADD 1 TO mv_index.
*      DATA(lr_) = REF #( it_[ mv_index ] OPTIONAL ).
*      IF lr_ IS NOT BOUND.
*        RETURN.
*      ENDIF.
*
*      " Determine if the line is a key-value pair or part of an array
*      DATA(lv_key) = substring_before(
*        val = COND #( WHEN lv_line CP '*:*' THEN lv_line ELSE '' )
*        sub = ':'
*      ).
*      DATA(lv_value) = substring_after(
*        val = lv_line
*        sub = ':'
*      ).
*
*      IF lv_key IS NOT INITIAL AND lv_value IS NOT INITIAL.
*        " It's a key-value pair
*        ro_->append( VALUE #(
*          k = lv_key
*          v = parse_yaml( it_ )->to_json( )
*       ) ).
*      ELSEIF lv_line CP '*-*'.
*        " It's part of an array
*        DATA(lv_array_value) = substring_after(
*          val =  lv_line
*          sub = '- '
*        ).
*
*        IF lo_ IS INITIAL.
*          lo_ = zcl_llm_00_array=>new( ).
*        ENDIF.
*        lo_->append( lv_array_value ) ).
*      ENDIF.
*      " Recursive call to parse the next line
*
*    ENDDO.
*  ENDMETHOD.
*  "$. endregion }
*
*ENDCLASS.
*
*
*START-OF-SELECTION.
*  " Example input data
*  DATA(lt_) = VALUE string_t(
*    ( `hobbies:   ` )
*    ( `  - reading` )
*    ( `  - hiking ` )
*    ( `  - coding ` )
**    ( `name: Alice` )
*  ).
*
*  DATA(lo_json) = lcl_=>parse_yaml(
*    it_      = lt_
*    iv_index = 1
*    io_kv    = lo_kv
*    io_array = lo_array
*  ).
*
*  cl_demo_output=>write( lo_json->to_json( ) ).
*  cl_demo_output=>display( ).
*
*  " correct this implementation to be recoursive parser for yaml
