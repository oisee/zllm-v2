CLASS zcl_llm_00_a2a_agent_card DEFINITION
  PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    " Build agent card from research agent
    CLASS-METHODS get_card
      IMPORTING iv_base_url TYPE string DEFAULT ''
      RETURNING VALUE(rs_)  TYPE zif_llm_00_a2a=>ts_agent_card.

    " Serialize agent card to JSON
    CLASS-METHODS to_json
      IMPORTING is_card    TYPE zif_llm_00_a2a=>ts_agent_card OPTIONAL
                iv_base_url TYPE string DEFAULT ''
      RETURNING VALUE(rv_) TYPE string.

  PRIVATE SECTION.
    CLASS-METHODS build_skills
      RETURNING VALUE(rt_) TYPE zif_llm_00_a2a=>tt_skills.

ENDCLASS.


CLASS zcl_llm_00_a2a_agent_card IMPLEMENTATION.

  METHOD get_card.
    " Agent identity
    rs_-name        = 'SAP ABAP Research Agent'.
    rs_-description = 'AI-powered ABAP code analysis and investigation agent. ' &&
                      'Analyzes packages, classes, CDS views, and generates ' &&
                      'comprehensive documentation with data models and diagrams.'.
    rs_-url         = iv_base_url.
    rs_-version     = '1.0.0'.
    rs_-protocol_version = zif_llm_00_a2a=>c_version.

    " Capabilities
    rs_-capabilities = VALUE #(
      ( `streaming` )
      ( `artifacts` )
      ( `multi_turn` )
    ).

    " Skills (what the agent can do)
    rs_-skills = build_skills( ).

    " Authentication (none for internal use, can be extended)
    rs_-authentication-type = 'none'.

    " Input/output modes
    rs_-default_input_modes  = VALUE #( ( `text` ) ).
    rs_-default_output_modes = VALUE #( ( `text` ) ( `data` ) ).
  ENDMETHOD.


  METHOD build_skills.
    " Package analysis skill
    APPEND VALUE #(
      id          = 'analyze_package'
      name        = 'Analyze ABAP Package'
      description = 'Deep analysis of an ABAP package: classes, interfaces, ' &&
                    'CDS views, data models, dependencies, and architecture.'
      tags        = VALUE #( ( `abap` ) ( `analysis` ) ( `architecture` ) )
      examples    = VALUE #(
        ( `Analyze package $ZRAY_00 and document its architecture` )
        ( `What are the main components in package ZFIN?` )
      )
    ) TO rt_.

    " Code investigation skill
    APPEND VALUE #(
      id          = 'investigate_code'
      name        = 'Investigate Code'
      description = 'Investigate specific code patterns, dependencies, ' &&
                    'or issues in ABAP objects.'
      tags        = VALUE #( ( `abap` ) ( `investigation` ) ( `debugging` ) )
      examples    = VALUE #(
        ( `How does class ZCL_SALES_ORDER handle validation?` )
        ( `Find all usages of BAPI_SALESORDER_CREATEFROMDAT2` )
      )
    ) TO rt_.

    " Documentation skill
    APPEND VALUE #(
      id          = 'generate_docs'
      name        = 'Generate Documentation'
      description = 'Generate comprehensive documentation including ' &&
                    'data models, Mermaid diagrams, and API descriptions.'
      tags        = VALUE #( ( `documentation` ) ( `diagrams` ) ( `mermaid` ) )
      examples    = VALUE #(
        ( `Create documentation for the billing module` )
        ( `Generate a class diagram for ZCL_ORDER_PROCESSOR` )
      )
    ) TO rt_.

    " CDS analysis skill
    APPEND VALUE #(
      id          = 'analyze_cds'
      name        = 'Analyze CDS Views'
      description = 'Analyze CDS view hierarchies, annotations, ' &&
                    'associations, and underlying data sources.'
      tags        = VALUE #( ( `cds` ) ( `rap` ) ( `fiori` ) )
      examples    = VALUE #(
        ( `Analyze the CDS view hierarchy for I_SALESORDER` )
        ( `What tables does ZI_CUSTOMER_VH read from?` )
      )
    ) TO rt_.
  ENDMETHOD.


  METHOD to_json.
    DATA ls_card TYPE zif_llm_00_a2a=>ts_agent_card.

    IF is_card IS SUPPLIED.
      ls_card = is_card.
    ELSE.
      ls_card = get_card( iv_base_url ).
    ENDIF.

    " Build JSON manually for proper A2A format
    DATA(lv_json) = `{`.

    " Basic info
    lv_json = lv_json &&
      `"name":"` && ls_card-name && `",` &&
      `"description":"` && ls_card-description && `",` &&
      `"url":"` && ls_card-url && `",` &&
      `"version":"` && ls_card-version && `",` &&
      `"protocolVersion":"` && ls_card-protocol_version && `",`.

    " Capabilities array
    lv_json = lv_json && `"capabilities":[`.
    LOOP AT ls_card-capabilities INTO DATA(lv_cap).
      IF sy-tabix > 1.
        lv_json = lv_json && `,`.
      ENDIF.
      lv_json = lv_json && `"` && lv_cap && `"`.
    ENDLOOP.
    lv_json = lv_json && `],`.

    " Skills array
    lv_json = lv_json && `"skills":[`.
    LOOP AT ls_card-skills INTO DATA(ls_skill).
      IF sy-tabix > 1.
        lv_json = lv_json && `,`.
      ENDIF.
      lv_json = lv_json && `{` &&
        `"id":"` && ls_skill-id && `",` &&
        `"name":"` && ls_skill-name && `",` &&
        `"description":"` && ls_skill-description && `",`.

      " Tags
      lv_json = lv_json && `"tags":[`.
      LOOP AT ls_skill-tags INTO DATA(lv_tag).
        IF sy-tabix > 1.
          lv_json = lv_json && `,`.
        ENDIF.
        lv_json = lv_json && `"` && lv_tag && `"`.
      ENDLOOP.
      lv_json = lv_json && `],`.

      " Examples
      lv_json = lv_json && `"examples":[`.
      LOOP AT ls_skill-examples INTO DATA(lv_ex).
        IF sy-tabix > 1.
          lv_json = lv_json && `,`.
        ENDIF.
        lv_json = lv_json && `"` && lv_ex && `"`.
      ENDLOOP.
      lv_json = lv_json && `]}`.
    ENDLOOP.
    lv_json = lv_json && `],`.

    " Authentication
    lv_json = lv_json && `"authentication":{"type":"` &&
              ls_card-authentication-type && `"},`.

    " Input/output modes
    lv_json = lv_json && `"defaultInputModes":[`.
    LOOP AT ls_card-default_input_modes INTO DATA(lv_in).
      IF sy-tabix > 1.
        lv_json = lv_json && `,`.
      ENDIF.
      lv_json = lv_json && `"` && lv_in && `"`.
    ENDLOOP.
    lv_json = lv_json && `],`.

    lv_json = lv_json && `"defaultOutputModes":[`.
    LOOP AT ls_card-default_output_modes INTO DATA(lv_out).
      IF sy-tabix > 1.
        lv_json = lv_json && `,`.
      ENDIF.
      lv_json = lv_json && `"` && lv_out && `"`.
    ENDLOOP.
    lv_json = lv_json && `]}`.

    rv_ = lv_json.
  ENDMETHOD.

ENDCLASS.
