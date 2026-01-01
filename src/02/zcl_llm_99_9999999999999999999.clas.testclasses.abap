CLASS lcl_ DEFINITION DEFERRED.
CLASS zcl_llm_99_9999999999999999999 DEFINITION LOCAL FRIENDS lcl_.
CLASS lcl_ DEFINITION FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT.

  PRIVATE SECTION.
    TYPES: string_t TYPE zif_llm=>string_t.
    DATA: mo_cut TYPE REF TO zcl_llm_99_9999999999999999999.
    METHODS: setup,
      test_keke FOR TESTING.

ENDCLASS.

CLASS lcl_ IMPLEMENTATION.

  METHOD setup.
    mo_cut = NEW zcl_llm_99_9999999999999999999( ).
  ENDMETHOD.

  METHOD test_keke.
    DATA: lt_input  TYPE string_t,
          lt_result TYPE string_t.

    APPEND 'Test' TO lt_input.
    mo_cut->keke( lt_input ).
    " Here you should add the logic to get the result from the method keke
    " and assign it to lt_result variable

    cl_abap_unit_assert=>assert_equals(
      act = lt_result
      exp = lt_input
    ).
  ENDMETHOD.

ENDCLASS.
