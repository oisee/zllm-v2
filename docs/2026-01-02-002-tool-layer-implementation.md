# ZLLM Tool Layer Implementation

**Дата:** 2026-01-01
**Версия:** 1.0
**Пакет:** $ZLLM_00

---

## 1. Обзор

Реализован фундамент для поддержки **Tool Calling** в ABAP LLM framework:

| Компонент | Назначение |
|-----------|------------|
| **LLM Capabilities** | Auto-detect возможностей модели (tools, JSON mode, vision) |
| **Trace Handler** | Расширенный трейсинг с поддержкой tool calls |
| **Tool Interface** | Унифицированный интерфейс для инструментов |
| **Tool FM Wrapper** | Обёртка для Function Modules с динамическим вызовом |
| **Tool Registry** | Реестр инструментов с JSON генерацией для Claude/OpenAI |
| **Executor** | Простой agent loop с tool execution |

---

## 2. Созданные объекты

### 2.1 Phase 1: LLM Capabilities Detection

#### `ZIF_LLM_00_CAPABILITIES`

Интерфейс для определения возможностей LLM модели.

```abap
INTERFACE zif_llm_00_capabilities PUBLIC.

  TYPES:
    BEGIN OF ts_capabilities,
      supports_json_mode  TYPE abap_bool,
      supports_tools      TYPE abap_bool,
      supports_vision     TYPE abap_bool,
      supports_streaming  TYPE abap_bool,
      max_context_tokens  TYPE i,
      max_output_tokens   TYPE i,
      model_family        TYPE string,  " 'claude'|'gpt'|'mistral'|'ollama'|'gemini'
      model_name          TYPE string,
    END OF ts_capabilities.

  METHODS get_capabilities RETURNING VALUE(rs_) TYPE ts_capabilities.
  METHODS supports_tools   RETURNING VALUE(rv_) TYPE abap_bool.
  METHODS supports_json    RETURNING VALUE(rv_) TYPE abap_bool.
  METHODS supports_vision  RETURNING VALUE(rv_) TYPE abap_bool.
  METHODS get_model_family RETURNING VALUE(rv_) TYPE string.

ENDINTERFACE.
```

#### `ZCL_LLM_00_CAPABILITIES`

Реализация с auto-detect по имени модели.

```abap
" Создание с автоматическим определением
DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'claude-3-5-sonnet-20241022' ).

" Проверка возможностей
IF lo_caps->supports_tools( ).
  " Model supports tool calling
ENDIF.

DATA(ls_caps) = lo_caps->get_capabilities( ).
" ls_caps-model_family = 'claude'
" ls_caps-supports_tools = abap_true
" ls_caps-max_context_tokens = 200000
```

**Поддерживаемые модели:**

| Model Family | Pattern | Tools | JSON | Vision |
|--------------|---------|-------|------|--------|
| Claude | `*claude*` | Yes | Yes | Yes |
| GPT | `gpt-*` | Yes | Yes | Partial |
| O1 | `o1*` | No | No | No |
| Gemini | `*gemini*` | Yes | Yes | Yes |
| Mistral | `*mistral*`, `*mixtral*` | Yes | Yes | No |
| Ollama | `*:*` (local) | No | Yes | No |

---

### 2.2 Phase 2: Extended Trace Handler

#### `ZIF_LLM_00_TRACE` (Extended)

Расширенный интерфейс с поддержкой tool tracing.

```abap
INTERFACE zif_llm_00_trace PUBLIC.

  CONSTANTS:
    BEGIN OF c_direction,
      in          TYPE string VALUE 'IN',
      out         TYPE string VALUE 'OUT',
      tool_call   TYPE string VALUE 'TOOL_CALL',
      tool_result TYPE string VALUE 'TOOL_RESULT',
      error       TYPE string VALUE 'ERROR',
      timing      TYPE string VALUE 'TIMING',
    END OF c_direction.

  CONSTANTS:
    BEGIN OF c_level,
      basic  TYPE i VALUE 1,  " in/out only
      tools  TYPE i VALUE 2,  " + tool calls
      detail TYPE i VALUE 3,  " + internal details
    END OF c_level.

  TYPES:
    BEGIN OF ts_trace_entry,
      timestamp TYPE timestampl,
      level     TYPE i,
      direction TYPE string,
      id        TYPE string,
      content   TYPE string,
      duration  TYPE i,
      metadata  TYPE string,  " JSON for extra data
    END OF ts_trace_entry,
    tt_trace_entries TYPE STANDARD TABLE OF ts_trace_entry WITH EMPTY KEY.

  " Level 1: Basic input/output
  METHODS in  IMPORTING iv_ TYPE string iv_id TYPE string OPTIONAL.
  METHODS out IMPORTING iv_ TYPE string iv_id TYPE string OPTIONAL.

  " Level 2: Tool tracing
  METHODS tool_call
    IMPORTING iv_tool_name TYPE string
              iv_arguments TYPE string
              iv_call_id   TYPE string OPTIONAL.

  METHODS tool_result
    IMPORTING iv_call_id  TYPE string
              iv_success  TYPE abap_bool
              iv_result   TYPE string
              iv_duration TYPE i OPTIONAL.

  METHODS error
    IMPORTING iv_context TYPE string
              iv_error   TYPE string
              ix_        TYPE REF TO cx_root OPTIONAL.

  METHODS timing
    IMPORTING iv_operation TYPE string
              iv_duration  TYPE i.

  " Management
  METHODS get_entries RETURNING VALUE(rt_) TYPE tt_trace_entries.
  METHODS clear.
  METHODS set_level IMPORTING iv_ TYPE i.
  METHODS get_level RETURNING VALUE(rv_) TYPE i.

ENDINTERFACE.
```

#### `ZCL_LLM_00_TRACE`

Полная реализация с in-memory storage.

```abap
" Создание trace handler
DATA(lo_trace) = zcl_llm_00_trace=>new(
  iv_level   = 2           " Level 2 = tools
  iv_console = abap_true   " Вывод в консоль
).

" Использование
lo_trace->in( iv_ = 'User prompt' iv_id = 'user' ).
lo_trace->tool_call(
  iv_tool_name = 'BAPI_USER_GET_DETAIL'
  iv_arguments = '{"username":"DEMO"}'
  iv_call_id   = 'call_001'
).
lo_trace->tool_result(
  iv_call_id  = 'call_001'
  iv_success  = abap_true
  iv_result   = '{"FULLNAME":"Demo User"}'
  iv_duration = 150
).
lo_trace->out( iv_ = 'Final answer' iv_id = 'assistant' ).

" Получить все записи
DATA(lt_entries) = lo_trace->get_entries( ).

" Сериализовать в JSON
DATA(lv_json) = lo_trace->to_json( ).

" Показать в popup
lo_trace->display( ).
```

---

### 2.3 Phase 3: Tool Layer

#### `ZIF_LLM_00_TOOL`

Унифицированный интерфейс для инструментов.

```abap
INTERFACE zif_llm_00_tool PUBLIC.

  TYPES:
    BEGIN OF ts_tool_param,
      name        TYPE string,
      type        TYPE string,   " 'string'|'integer'|'number'|'boolean'|'object'|'array'
      description TYPE string,
      required    TYPE abap_bool,
      enum        TYPE string,   " JSON array for enum values
    END OF ts_tool_param,
    tt_tool_params TYPE STANDARD TABLE OF ts_tool_param WITH EMPTY KEY.

  TYPES:
    BEGIN OF ts_tool_def,
      name        TYPE string,
      description TYPE string,
      parameters  TYPE tt_tool_params,
    END OF ts_tool_def.

  TYPES:
    BEGIN OF ts_tool_call,
      id        TYPE string,
      name      TYPE string,
      arguments TYPE string,   " JSON object
    END OF ts_tool_call,
    tt_tool_calls TYPE STANDARD TABLE OF ts_tool_call WITH EMPTY KEY.

  TYPES:
    BEGIN OF ts_tool_result,
      call_id  TYPE string,
      success  TYPE abap_bool,
      output   TYPE string,
      error    TYPE string,
      duration TYPE i,
    END OF ts_tool_result,
    tt_tool_results TYPE STANDARD TABLE OF ts_tool_result WITH EMPTY KEY.

  METHODS get_name        RETURNING VALUE(rv_) TYPE string.
  METHODS get_description RETURNING VALUE(rv_) TYPE string.
  METHODS get_definition  RETURNING VALUE(rs_) TYPE ts_tool_def.
  METHODS get_json_schema RETURNING VALUE(rv_) TYPE string.

  METHODS invoke
    IMPORTING iv_arguments TYPE string
              iv_call_id   TYPE string OPTIONAL
    RETURNING VALUE(rs_)   TYPE ts_tool_result.

  METHODS set_trace IMPORTING io_ TYPE REF TO zif_llm_00_trace.

ENDINTERFACE.
```

#### `ZCL_LLM_00_TOOL_FM`

Обёртка для Function Modules с динамическим вызовом.

```abap
" Создание обёртки для FM
DATA(lo_tool) = zcl_llm_00_tool_fm=>new(
  iv_fm   = 'BAPI_USER_GET_DETAIL'
  iv_desc = 'Get SAP user details'  " Optional override
).

" Получить definition для LLM
DATA(ls_def) = lo_tool->get_definition( ).
" ls_def-name = 'BAPI_USER_GET_DETAIL'
" ls_def-parameters = [{ name: 'username', type: 'string', required: true }, ...]

" Получить JSON schema
DATA(lv_schema) = lo_tool->get_json_schema( ).

" Вызвать с JSON аргументами
DATA(ls_result) = lo_tool->invoke(
  iv_arguments = '{"USERNAME":"DEMO"}'
  iv_call_id   = 'toolu_123'
).

IF ls_result-success = abap_true.
  " ls_result-output = '{"LOGONDATA":...,"ADDRESS":...}'
ELSE.
  " ls_result-error = 'FM BAPI_USER_GET_DETAIL returned sy-subrc 4'
ENDIF.
```

**Особенности:**
- Автоматическое чтение метаданных FM через `RPY_FUNCTIONMODULE_READ_NEW`
- Конвертация ABAP типов в JSON Schema types
- Динамический вызов через `CALL FUNCTION ... PARAMETER-TABLE`
- Сериализация EXPORT параметров в JSON результат
- **TABLES параметры** для полной поддержки BAPI (added 2026-01-02)
- Интеграция с trace handler
- Sanitization имён для namespaced FM (`/NS/FM` → `NS_FM`)

#### `ZCL_LLM_00_TOOL_METHOD` (added 2026-01-02)

Обёртка для статических методов классов с использованием RTTI.

```abap
" Создание обёртки для static method
DATA(lo_tool) = zcl_llm_00_tool_method=>new(
  iv_class  = 'CL_ABAP_CONTEXT_INFO'
  iv_method = 'GET_USER_TECHNICAL_NAME'
  iv_desc   = 'Get current user name'  " Optional override
).

" Или через registry (fluent API)
lo_registry->register_method(
  iv_class  = 'CL_ABAP_CONTEXT_INFO'
  iv_method = 'GET_USER_TECHNICAL_NAME'
).

" Автоматически генерируется tool name: CL_ABAP_CONTEXT_INFO_GET_USER_TECHNICAL_NAME
DATA(lv_name) = lo_tool->get_name( ).

" Вызов с JSON аргументами
DATA(ls_result) = lo_tool->invoke(
  iv_arguments = '{}'  " No arguments for this method
  iv_call_id   = 'toolu_456'
).
" ls_result-output = '{"RV_TECHNICAL_NAME":"AVINOGRADOVA"}'
```

**Особенности:**
- Использует RTTI (`cl_abap_classdescr`) для introspection параметров
- Валидация что метод статический (`is_class = abap_true`)
- Динамический вызов через `CALL METHOD (class)=>(method) PARAMETER-TABLE`
- Маппинг IMPORTING → EXPORTING, EXPORTING → IMPORTING, RETURNING → RECEIVING
- Автогенерация tool name: `{CLASS}_{METHOD}` (max 128 chars)

#### `ZCL_LLM_00_TOOL_REGISTRY`

Реестр инструментов с fluent API.

```abap
" Создание реестра
DATA(lo_registry) = zcl_llm_00_tool_registry=>new( ).

" Fluent регистрация
lo_registry->register_fm( 'BAPI_USER_GET_DETAIL' )
           ->register_fm( 'RFC_READ_TABLE' )
           ->register_fm( iv_fm = 'BAPI_FLIGHT_GETLIST' iv_desc = 'Get flights' )
           ->register_method( iv_class = 'CL_ABAP_CONTEXT_INFO'
                              iv_method = 'GET_USER_TECHNICAL_NAME' ).

" Регистрация custom tool
lo_registry->register( lo_my_custom_tool ).

" Получить tool по имени
DATA(lo_tool) = lo_registry->get_tool( 'BAPI_USER_GET_DETAIL' ).

" Получить JSON для Claude API
DATA(lv_claude_tools) = lo_registry->get_tools_json_claude( ).
" [{"name":"BAPI_USER_GET_DETAIL","description":"...","input_schema":{...}}]

" Получить JSON для OpenAI API
DATA(lv_openai_tools) = lo_registry->get_tools_json_openai( ).
" [{"type":"function","function":{"name":"...","parameters":{...}}}]

" Вызвать tool напрямую
DATA(ls_result) = lo_registry->invoke(
  iv_name      = 'BAPI_USER_GET_DETAIL'
  iv_arguments = '{"USERNAME":"DEMO"}'
  iv_call_id   = 'call_001'
).

" Или через ts_tool_call структуру
DATA(ls_result2) = lo_registry->invoke_call( VALUE #(
  id        = 'toolu_abc'
  name      = 'RFC_READ_TABLE'
  arguments = '{"QUERY_TABLE":"USR02","ROWCOUNT":10}'
) ).

" Установить trace для всех tools
lo_registry->set_trace( lo_trace ).
```

---

### 2.4 Phase 5: Agent Executor

#### `ZCL_LLM_00_EXECUTOR`

Простой agent loop с tool execution.

```abap
" Создание executor
DATA(lo_exec) = zcl_llm_00_executor=>new(
  io_llm      = lo_llm           " ZIF_LLM_00_LLM_LAZY instance
  io_registry = lo_registry      " Tool registry
  io_trace    = lo_trace         " Optional trace handler
).

" Запуск
DATA(ls_result) = lo_exec->run(
  iv_prompt         = 'Get details for user DEMO'
  iv_max_iterations = 10
).

IF ls_result-success = abap_true.
  WRITE: / 'Answer:', ls_result-answer.
  WRITE: / 'Iterations:', ls_result-iterations.
  WRITE: / 'Tool calls:', ls_result-tool_calls.
ELSE.
  WRITE: / 'Error:', ls_result-error.
ENDIF.

" Получить trace
DATA(lo_trace) = lo_exec->get_trace( ).
lo_trace->display( ).
```

**Типы результата:**

```abap
TYPES:
  BEGIN OF ts_result,
    success       TYPE abap_bool,  " Успех выполнения
    answer        TYPE string,     " Финальный ответ
    iterations    TYPE i,          " Количество итераций
    tool_calls    TYPE i,          " Количество вызовов tools
    error         TYPE string,     " Сообщение об ошибке
  END OF ts_result.
```

---

## 3. Полный пример использования

```abap
REPORT zllm_tool_demo.

START-OF-SELECTION.

  TRY.
      " 1. Создать trace handler
      DATA(lo_trace) = zcl_llm_00_trace=>new( iv_level = 2 ).

      " 2. Создать и настроить registry
      DATA(lo_registry) = zcl_llm_00_tool_registry=>new( ).
      lo_registry->register_fm( 'BAPI_USER_GET_DETAIL' )
                 ->register_fm( 'BAPI_FLIGHT_GETLIST' )
                 ->set_trace( lo_trace ).

      " 3. Проверить capabilities модели
      DATA(lo_caps) = zcl_llm_00_capabilities=>new( 'claude-3-5-sonnet-20241022' ).
      IF lo_caps->supports_tools( ) = abap_false.
        WRITE: / 'Model does not support tools!'.
        RETURN.
      ENDIF.

      " 4. Создать LLM (из существующей инфраструктуры)
      DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file(
        io_ = zcl_llm_00_file_local=>new( 'CLAUDE.ENV' )
      ).

      " 5. Создать executor
      DATA(lo_exec) = zcl_llm_00_executor=>new(
        io_llm      = lo_llm
        io_registry = lo_registry
        io_trace    = lo_trace
      ).

      " 6. Выполнить запрос
      DATA(ls_result) = lo_exec->run( 'Get details for SAP user DEMO' ).

      " 7. Вывести результат
      IF ls_result-success = abap_true.
        cl_demo_output=>write( |Answer: { ls_result-answer }| ).
        cl_demo_output=>write( |Iterations: { ls_result-iterations }| ).
        cl_demo_output=>write( |Tool calls: { ls_result-tool_calls }| ).
      ELSE.
        cl_demo_output=>write( |Error: { ls_result-error }| ).
      ENDIF.

      " 8. Показать trace
      cl_demo_output=>line( ).
      cl_demo_output=>write( 'Trace:' ).
      LOOP AT lo_trace->get_entries( ) INTO DATA(ls_entry).
        cl_demo_output=>write( |[{ ls_entry-direction }] { ls_entry-content }| ).
      ENDLOOP.

      cl_demo_output=>display( ).

    CATCH zcx_s INTO DATA(lx_err).
      WRITE: / 'Error:', lx_err->get_text( ).
  ENDTRY.
```

---

## 4. JSON форматы для LLM

### 4.1 Claude Tools Format

```json
[
  {
    "name": "BAPI_USER_GET_DETAIL",
    "description": "Get user detail information",
    "input_schema": {
      "type": "object",
      "properties": {
        "username": {
          "type": "string",
          "description": "USERNAME"
        }
      },
      "required": ["username"]
    }
  }
]
```

### 4.2 OpenAI Tools Format

```json
[
  {
    "type": "function",
    "function": {
      "name": "BAPI_USER_GET_DETAIL",
      "description": "Get user detail information",
      "parameters": {
        "type": "object",
        "properties": {
          "username": {
            "type": "string",
            "description": "USERNAME"
          }
        },
        "required": ["username"]
      }
    }
  }
]
```

---

## 5. Архитектурная диаграмма

```
┌─────────────────────────────────────────────────────────────────────┐
│                         ZCL_LLM_00_EXECUTOR                         │
│  ┌───────────┐  ┌─────────────────┐  ┌────────────────────────────┐│
│  │ io_llm    │  │ io_registry     │  │ io_trace                   ││
│  │ (LLM_LAZY)│  │ (TOOL_REGISTRY) │  │ (TRACE)                    ││
│  └─────┬─────┘  └────────┬────────┘  └─────────────┬──────────────┘│
│        │                 │                         │                │
│        ▼                 ▼                         ▼                │
│  ┌─────────────────────────────────────────────────────────────────┐│
│  │                        run( iv_prompt )                         ││
│  │  1. Build messages                                              ││
│  │  2. Call LLM via payload adapter                                ││
│  │  3. Check for tool_calls in response                            ││
│  │  4. Execute tools via registry                                  ││
│  │  5. Return result                                               ││
│  └─────────────────────────────────────────────────────────────────┘│
└─────────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────┐
│                     ZCL_LLM_00_TOOL_REGISTRY                        │
│  ┌─────────────────────────────────────────────────────────────────┐│
│  │ mt_tools: HASHED TABLE OF REF TO zif_llm_00_tool                ││
│  └─────────────────────────────────────────────────────────────────┘│
│                                                                     │
│  Methods:                                                           │
│  - register( io_ )           - get_tools_json_claude( )            │
│  - register_fm( iv_fm )      - get_tools_json_openai( )            │
│  - get_tool( iv_name )       - invoke( iv_name, iv_arguments )     │
│  - invoke_call( is_call )    - set_trace( io_ )                    │
└─────────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       ZCL_LLM_00_TOOL_FM                            │
│  ┌───────────────┐  ┌───────────────┐  ┌─────────────────────────┐ │
│  │ mv_fm         │  │ mt_import     │  │ mt_export               │ │
│  │ (FUNCNAME)    │  │ (parameters)  │  │ (parameters)            │ │
│  └───────────────┘  └───────────────┘  └─────────────────────────┘ │
│                                                                     │
│  invoke( iv_arguments ):                                            │
│  1. Parse JSON arguments via js_to_dref()                          │
│  2. Build PARAMETER-TABLE from import params                        │
│  3. CALL FUNCTION dynamically                                       │
│  4. Serialize export params to JSON result                          │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 6. Phase 4: Payload Adapter Extensions (COMPLETED)

### 6.1 Interface Extensions

**`ZIF_LLM_00_PAYLOAD_ADAPTER`** - добавлены методы:
```abap
METHODS input_with_tools
  IMPORTING it_msg TYPE zif_llm_00_types=>tt_message_in
            iv_tools_json TYPE string
            iv_json TYPE sap_bool OPTIONAL
  RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_json.

METHODS output_response
  IMPORTING iv_ TYPE string
  RETURNING VALUE(ro_) TYPE REF TO object.
```

### 6.2 Claude Adapter (`ZCL_LLM_00_PAYLOAD_ADAPTER_CL`)

- `input_with_tools()` - добавляет tools JSON в request
- `output_response()` - возвращает `ZCL_LLM_00_CLAUDE_OUT` для парсинга tool_calls

**`ZCL_LLM_00_CLAUDE_OUT`** - добавлены методы:
```abap
METHODS has_tool_calls  RETURNING VALUE(rv_) TYPE abap_bool.
METHODS get_tool_calls  RETURNING VALUE(rt_) TYPE zif_llm_00_tool=>tt_tool_calls.
METHODS get_stop_reason RETURNING VALUE(rv_) TYPE string.
```

### 6.3 OpenAI Adapter (`ZCL_LLM_00_PAYLOAD_ADAPTER_4O`)

- `input_with_tools()` - добавляет tools JSON в chat completion request
- `output_response()` - возвращает `ZCL_LLM_00_CHAT_OUT`

**`ZCL_LLM_00_CHAT_OUT`** - добавлены методы:
```abap
METHODS has_tool_calls   RETURNING VALUE(rv_) TYPE abap_bool.
METHODS get_tool_calls   RETURNING VALUE(rt_) TYPE zif_llm_00_tool=>tt_tool_calls.
METHODS get_finish_reason RETURNING VALUE(rv_) TYPE string.
```

**`ZIF_LLM_00_TYPES`** - добавлены типы для OpenAI tool_calls:
```abap
TYPES:
  BEGIN OF ts_openai_tool_call,
    id       TYPE string,
    type     TYPE string,  " 'function'
    function TYPE ts_tool_call_function,
  END OF ts_openai_tool_call,
  tt_openai_tool_calls TYPE STANDARD TABLE OF ts_openai_tool_call WITH DEFAULT KEY.
```

---

## 7. Demo Report

### ZLLM_00_TOOL_DEMO

Демонстрационный отчёт для Tool Layer:

```abap
REPORT zllm_00_tool_demo.

" Параметры
PARAMETERS: p_prompt TYPE string DEFAULT 'What is the current date and time?'.
PARAMETERS: p_model  TYPE string DEFAULT 'claude-3-5-sonnet-latest'.

" Демонстрирует:
" 1. Создание Trace Handler с консольным выводом
" 2. Создание LLM instance
" 3. Проверку Capabilities модели
" 4. Создание Tool Registry и регистрацию FM
" 5. Создание Executor и запуск agent loop
" 6. Вывод результата и trace log
```

---

## 8. Pending / TODO

### 8.1 Additional Tool Wrappers

- [x] `ZCL_LLM_00_TOOL_METHOD` - Static method wrapper (COMPLETED 2026-01-02)
- [ ] `ZCL_LLM_00_TOOL_REPORT` - SUBMIT с ALV capture
- [ ] `ZCL_LLM_00_TOOL_INSTANCE` - Instance method (stateful)
- [ ] `ZCL_LLM_00_TOOL_CUSTOM` - Abstract base для custom tools

### 8.2 Multi-Agent (North Star)

- Multi-agent orchestration
- Supervisor pattern
- Inter-agent communication
- Task delegation
- Progress monitoring with user interaction
- Stall detection

---

## 9. Совместимость

| Компонент | SAP Release | Зависимости |
|-----------|-------------|-------------|
| ZIF_LLM_00_CAPABILITIES | 7.40+ | - |
| ZCL_LLM_00_CAPABILITIES | 7.40+ | - |
| ZIF_LLM_00_TRACE | 7.40+ | - |
| ZCL_LLM_00_TRACE | 7.40+ | ZCL_LLM_00_JSON |
| ZIF_LLM_00_TOOL | 7.40+ | - |
| ZCL_LLM_00_TOOL_FM | 7.40+ | ZCL_LLM_00_JSON, ZCX_S |
| ZCL_LLM_00_TOOL_REGISTRY | 7.40+ | ZCL_LLM_00_TOOL_FM |
| ZCL_LLM_00_EXECUTOR | 7.40+ | All above + ZIF_LLM_00_LLM_LAZY |

---

## 10. Changelog

| Версия | Дата | Изменения |
|--------|------|-----------|
| 1.0 | 2026-01-01 | Initial implementation (Phases 1-3, 5) |
| 1.1 | 2026-01-01 | Phase 4: Payload adapter extensions, Demo report |
| 1.2 | 2026-01-02 | TABLES support for BAPIs, Static Method tool, OpenAI executor |

