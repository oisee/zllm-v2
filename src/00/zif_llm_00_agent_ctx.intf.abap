INTERFACE zif_llm_00_agent_ctx PUBLIC.

  " Finding - a piece of information discovered during investigation
  TYPES: BEGIN OF ts_finding,
           id          TYPE sysuuid_c32,
           timestamp   TYPE timestampl,
           category    TYPE string,      " code|data|dependency|issue|info
           title       TYPE string,
           description TYPE string,
           source      TYPE string,      " Tool that found it
           severity    TYPE string,      " info|warning|important|critical
           metadata    TYPE string,      " JSON for extra data
         END OF ts_finding,
         tt_findings TYPE STANDARD TABLE OF ts_finding WITH KEY id.

  " Artifact - generated document or file
  TYPES: BEGIN OF ts_artifact,
           id       TYPE sysuuid_c32,
           name     TYPE string,
           type     TYPE string,         " markdown|json|abap|csv
           content  TYPE string,
         END OF ts_artifact,
         tt_artifacts TYPE STANDARD TABLE OF ts_artifact WITH KEY id.

  " Observation - tool call result for history
  TYPES: BEGIN OF ts_observation,
           timestamp TYPE timestampl,
           tool      TYPE string,
           arguments TYPE string,
           result    TYPE string,
           success   TYPE abap_bool,
         END OF ts_observation,
         tt_observations TYPE STANDARD TABLE OF ts_observation WITH EMPTY KEY.

  " Source - reference to an object consulted during investigation
  TYPES: BEGIN OF ts_source,
           id          TYPE sysuuid_c32,
           timestamp   TYPE timestampl,
           object_type TYPE string,      " CLAS|PROG|TABL|FUNC|CDS|etc
           object_name TYPE string,      " ZCL_MY_CLASS
           object_uri  TYPE string,      " /sap/bc/adt/oo/classes/zcl_my_class
           description TYPE string,      " Why this source is relevant
           relevance   TYPE string,      " key|supporting|background
         END OF ts_source,
         tt_sources TYPE STANDARD TABLE OF ts_source WITH KEY id.

  " --- Question & Plan ---
  METHODS get_question    RETURNING VALUE(rv_) TYPE string.
  METHODS set_question    IMPORTING iv_ TYPE string.
  METHODS get_plan        RETURNING VALUE(rv_) TYPE string.
  METHODS set_plan        IMPORTING iv_ TYPE string.

  " --- Findings ---
  METHODS add_finding     IMPORTING is_ TYPE ts_finding.
  METHODS get_findings    RETURNING VALUE(rt_) TYPE tt_findings.
  METHODS clear_findings.

  " --- Artifacts ---
  METHODS add_artifact    IMPORTING is_ TYPE ts_artifact.
  METHODS get_artifacts   RETURNING VALUE(rt_) TYPE tt_artifacts.
  METHODS get_artifact    IMPORTING iv_name TYPE string RETURNING VALUE(rs_) TYPE ts_artifact.
  METHODS clear_artifacts.

  " --- Sources (references) ---
  METHODS add_source      IMPORTING is_ TYPE ts_source.
  METHODS get_sources     RETURNING VALUE(rt_) TYPE tt_sources.
  METHODS clear_sources.

  " --- Scope (package filter) ---
  METHODS set_packages    IMPORTING it_ TYPE string_table.
  METHODS get_packages    RETURNING VALUE(rt_) TYPE string_table.
  METHODS is_in_scope     IMPORTING iv_package TYPE devclass RETURNING VALUE(rv_) TYPE abap_bool.

  " --- History (observations for LLM context) ---
  METHODS add_observation IMPORTING iv_tool      TYPE string
                                    iv_arguments TYPE string OPTIONAL
                                    iv_result    TYPE string
                                    iv_success   TYPE abap_bool DEFAULT abap_true.
  METHODS get_observations RETURNING VALUE(rt_) TYPE tt_observations.
  METHODS get_history_text IMPORTING iv_max_chars TYPE i DEFAULT 50000
                           RETURNING VALUE(rv_) TYPE string.
  METHODS clear_history.

  " --- Counters ---
  METHODS inc_iterations.
  METHODS inc_tool_calls.
  METHODS get_iterations  RETURNING VALUE(rv_) TYPE i.
  METHODS get_tool_calls  RETURNING VALUE(rv_) TYPE i.

  " --- Reset ---
  METHODS reset.

ENDINTERFACE.
