
CLASS lcl_ DEFINITION FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS
.
  PRIVATE SECTION.
    DATA:
      mo_cut TYPE REF TO zcl_llm_00_eac_json.  "class under test

    METHODS: setup.
    METHODS: extract FOR TESTING.
    METHODS: merge FOR TESTING.
    METHODS: new FOR TESTING.

    DATA: mv_xml TYPE string,
          mv_src TYPE string.
ENDCLASS.       "lcl_


CLASS lcl_ IMPLEMENTATION.

  METHOD setup.

*    DATA iv_id TYPE string.
*    DATA iv_annotation TYPE string.
*    DATA iv_type TYPE string.
*    DATA iv_extra TYPE string.
*
*    mo_cut = zcl_col_000_extract_ac=>new(
**               iv_id         = 'id="(\d+)"'
**               iv_annotation = '>([^<]+)</'
**               iv_type       = 'type="([^"]+)"'
**               iv_extra      = iv_extra
*    ).
*
*    mv_xml =
*      `<co id="7" type="MsgClass">Link the report to a message class for standardized messages.</co>`                                && zif_col=>n     &&
*      `<co id="8" type="Report">Declare the report's name for identification and execution.</co>`                                    && zif_col=>cr_lf &&
*      `<co id="10" type="Tables">Declare global tables used throughout the report for data manipulation.</co>`                       &&
*      `<co id="18" type="ClassDefinitionDeferred">Forward declaration of a class to enable its use before its full definition.</co>` && zif_col=>n     &&
*      `<co id="21" type="Constant">Define a constant URL for F1 help documentation.</co>` &&
*      `  id="023"  type="Types">Declare custom types for URL strings, and structures for handling specific data formats.</co>`
*   .
*
*    mv_src =
*      `*&---------------------------------------------------------------------*`                          && zif_col=>n &&
*      `*& Report ZLOCAL_REPL_000                                               `                          && zif_col=>n &&
*      `*&---------------------------------------------------------------------*`                          && zif_col=>n &&
*      `*&                                                                      `                          && zif_col=>n &&
*      `*&---------------------------------------------------------------------*`                          && zif_col=>n &&
*      `REPORT zcol_177 MESSAGE-ID zcol_177.`                                                              && zif_col=>n &&
*      `"<co id="7" type="MsgClass">{cp}</co>`                                                             && zif_col=>n &&
*      `  "<co id="8" type="Report">{cp}</co>`                                                             && zif_col=>n &&
*      ``                                                                                                  && zif_col=>n &&
*      `"  <co id="10" type="Tables">{cp}</co>`                                                            && zif_col=>n &&
*      `TABLES: sscrfields, screen, zcol_100_lob_vh. " tfk047b." zcol01shbg01.  zcol_177_map,`             && zif_col=>n &&
*      `TABLES: wwwdata. "W3OBJID`                                                                         && zif_col=>n &&
*      `TABLES: dfkkcoh.`                                                                                  && zif_col=>n &&
*      ``                                                                                                  && zif_col=>n &&
*      `"DATA: go_auth TYPE REF TO ZCL_COL_177_auth.`                                                      && zif_col=>n &&
*      ``                                                                                                  && zif_col=>n &&
*      `TYPE-POOLS: vrm, icon, cntb.`                                                                      && zif_col=>n &&
*      `"<co id="18" type="ClassDefinitionDeferred">{cp}</co>`                                             && zif_col=>n &&
*      `CLASS lcl_htm_event_handler DEFINITION DEFERRED.`                                                  && zif_col=>n &&
*      ``                                                                                                  && zif_col=>n &&
*      `"<co id="21" type="Constant">{cp}</co>`                                                            && zif_col=>n &&
*      `CONSTANTS: gc_url_f1 TYPE string VALUE 'https://www.markdownguide.org/basic-syntax/'. ##NO_TEXT`   && zif_col=>n &&
*      `*"<co id="23" type="Types">{cp}</co>`                                                              && zif_col=>n &&
*      `TYPES: tv_url TYPE text1024.`                                                                      && zif_col=>n &&
*      `TYPES: ts_    TYPE zcol_177s_t01.`                                                                 && zif_col=>n &&
*      `TYPES: ts_spl TYPE zcl_col_177_spl=>ts_.`                                                          && zif_col=>n &&
*      `TYPES: tt_spl TYPE zcl_col_177_spl=>tt_.`
*   .
  ENDMETHOD.

  METHOD extract.
*    DATA(lt_) = mo_cut->extract(
*      mv_xml
*    ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act   = lt_
*      exp   = lt_
*    ).
  ENDMETHOD.


  METHOD merge.
*    DATA(lt_ac) = mo_cut->extract(
*      mv_xml
*    ).
*
*    DATA(lv_src_merged) = mo_cut->merge(
*      iv_src = mv_src
*      it_ac  = lt_ac
*    ).
*
*    cl_demo_output=>write_text( lv_src_merged ).
*    cl_demo_output=>display( ).
*
*    cl_abap_unit_assert=>assert_equals(
*      act   = lv_src_merged
*      exp   = lv_src_merged
*    ).
*
  ENDMETHOD.


  METHOD new.
  ENDMETHOD.

ENDCLASS.
