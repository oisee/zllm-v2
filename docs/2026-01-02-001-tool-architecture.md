# ZLLM Tool/Function Architecture Report

**Дата:** 2026-01-01
**Автор:** Claude Code Analysis
**Scope:** $ZLLM* packages в SAP системе

---

## Executive Summary

Проведён анализ пакетов `$ZLLM*` для понимания текущей архитектуры и разработки предложений по поддержке **Tool/Function Calling** для agentic-режима LLM в ABAP.

**Ключевые находки:**
- Базовая инфраструктура для function calling существует, но не завершена
- Трейсинг реализован через `ZIF_LLM_00_TRACE`, интегрирован в LLM и Step классы
- Claude и OpenAI адаптеры есть, но без поддержки tools
- Требуется расширение для полноценной agentic поддержки

---

## 1. Структура пакетов $ZLLM*

```
$ZLLM                          # Корневой пакет "LLM-Related tools"
├── $ZLLM_00                   # Core/Common - основная логика
│   ├── Interfaces (15+)       # ZIF_LLM_00_*
│   ├── Classes (50+)          # ZCL_LLM_00_*
│   └── Programs               # Тесты
├── $ZLLM_00_BIN               # Deprecated - старые версии
├── $ZLLM_01                   # SDK/Utilities
│   ├── ZCL_LLM_00_SDK_LITE    # ABAP SDK consumer
│   ├── ZCL_LLM_00_YAML        # YAML parser
│   └── ZCL_LLM_00_TEXT_FORMAT # Text formatter
├── $ZLLM_02                   # Code Analysis / YAAC
│   ├── ZCL_LLM_00_YAAC*       # Yet Another ABAP Completion
│   ├── ZCL_LLM_00_CG*         # Call Graph
│   └── ZCL_LLM_00_SRC         # Source code services
├── $ZLLM_03                   # UI/Prompts
├── $ZLLM_03_YAAC              # YAAC prompts
├── $ZLLM_04                   # Test Graph
└── $ZLLM_99                   # Exceptions/Logging
    ├── ZIF_LLM_LOGGER         # Logger interface
    ├── ZIF_LLM_LOG            # Log reader interface
    └── ZCL_LLM_LOG_ANALYSER   # Implementation
```

---

## 2. Текущая архитектура LLM вызовов

### 2.1 Core Flow

```
┌─────────────┐     ┌──────────────────┐     ┌─────────────────┐
│ User Code   │────▶│ ZIF_LLM_00_STEP  │────▶│ ZIF_LLM_00_LLM  │
└─────────────┘     │     _LAZY        │     │     _LAZY       │
                    └──────────────────┘     └────────┬────────┘
                             │                        │
                             ▼                        ▼
                    ┌──────────────────┐     ┌─────────────────┐
                    │ ZIF_LLM_00_PAT   │     │ PAYLOAD_ADAPTER │
                    │ (Prompt Pattern) │     │ _CL / _4O / _O3 │
                    └──────────────────┘     └─────────────────┘
```

### 2.2 Ключевые интерфейсы

#### `ZIF_LLM_00_LLM_LAZY`
```abap
METHODS q                      " Query - отправить запрос
  IMPORTING io_ TYPE REF TO zif_llm_00_json
  RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_llm_response.

METHODS a                      " Answer - получить ответ
  IMPORTING io_ TYPE REF TO zif_llm_00_llm_response
  RETURNING VALUE(rv_) TYPE string.

METHODS get_config
  RETURNING VALUE(rs_) TYPE ts_llm_config.

METHODS get_payload_adapter
  RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_payload_adapter.
```

#### `ZIF_LLM_00_STEP_LAZY`
```abap
METHODS exec                   " Синхронное выполнение
  IMPORTING ir_ TYPE REF TO data
  RETURNING VALUE(rr_) TYPE REF TO data.

METHODS start                  " Асинхронный старт
  IMPORTING ir_ TYPE REF TO data
  RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_step_result.

METHODS collect                " Сбор результата
  IMPORTING io_ TYPE REF TO zif_llm_00_step_result
  RETURNING VALUE(rr_) TYPE REF TO data.
```

#### `ZIF_LLM_00_PAYLOAD_ADAPTER`
```abap
METHODS input                  " Трансформация входящих сообщений
  IMPORTING it_msg TYPE zif_llm_00_types=>tt_message_in
            iv_json TYPE sap_bool OPTIONAL
  RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_json.

METHODS output                 " Трансформация ответа
  IMPORTING iv_ TYPE string
  RETURNING VALUE(rv_) TYPE string.
```

### 2.3 Реализации Payload Adapters

| Класс | Провайдер | Особенности |
|-------|-----------|-------------|
| `ZCL_LLM_00_PAYLOAD_ADAPTER` | OpenAI Chat | Стандартный chat/completions |
| `ZCL_LLM_00_PAYLOAD_ADAPTER_CL` | Claude | Messages API, system отдельно |
| `ZCL_LLM_00_PAYLOAD_ADAPTER_4O` | GPT-4o | С vision support |
| `ZCL_LLM_00_PAYLOAD_ADAPTER_O3` | O1/O3 | Reasoning models |

---

## 3. Существующая поддержка Function Calling

### 3.1 Интерфейс `ZIF_LLM_00_FUNCTION`

```abap
INTERFACE zif_llm_00_function PUBLIC.

  TYPES:
    tt_import_parameter   TYPE STANDARD TABLE OF rsimp,
    tt_changing_parameter TYPE STANDARD TABLE OF rscha,
    tt_export_parameter   TYPE STANDARD TABLE OF rsexp,
    tt_tables_parameter   TYPE STANDARD TABLE OF rstbl,
    tt_exception_list     TYPE STANDARD TABLE OF rsexc,
    tt_documentation      TYPE STANDARD TABLE OF rsfdo,
    tt_source             TYPE STANDARD TABLE OF rssource.

  TYPES: BEGIN OF ts_par,
           imp TYPE tt_import_parameter,
           chn TYPE tt_changing_parameter,
           exp TYPE tt_export_parameter,
           tab TYPE tt_tables_parameter,
           exc TYPE tt_exception_list,
           doc TYPE tt_documentation,
           src TYPE tt_source,
         END OF ts_par.

  METHODS invoke
    IMPORTING iv_ TYPE string OPTIONAL      " JSON arguments
    RETURNING VALUE(rv_) TYPE string        " JSON result
    RAISING zcx_s.

ENDINTERFACE.
```

**Статус:** Интерфейс определён, но метод `INVOKE` в реализации возвращает просто `'OK'`.

### 3.2 Реализация `ZCL_LLM_00_FUNCTION`

```abap
CLASS zcl_llm_00_function DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    INTERFACES zif_llm_00_types.
    INTERFACES zif_llm_00_json.
    INTERFACES zif_llm_00_function.

    CLASS-METHODS new
      IMPORTING iv_ TYPE tfdir-funcname
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_function
      RAISING zcx_s.

    METHODS get_parameters
      RETURNING VALUE(rs_) TYPE ts_par.

  PRIVATE SECTION.
    DATA mv_fm TYPE tfdir-funcname.
    DATA ms_par TYPE ts_par.
    DATA ms_ TYPE zif_llm_00_types=>ts_function.
ENDCLASS.
```

**Возможности:**
- Читает метаданные FM через `RPY_FUNCTIONMODULE_READ_NEW`
- Генерирует JSON Schema через `ZCL_LLM_00_PARAMETERS`
- Сериализуется в JSON через `ZIF_LLM_00_JSON`

**Ограничения:**
- Только Function Modules
- `INVOKE()` не реализован (заглушка)
- Нет поддержки REPORT, классов, stateful tools

### 3.3 Генерация JSON Schema - `ZCL_LLM_00_PARAMETERS`

```abap
" Конвертация ABAP типов в JSON Schema types
CASE iv_.
  WHEN 'i'.        rv_ = 'integer'.
  WHEN 'string'.   rv_ = iv_.
  WHEN 'sap_bool'. rv_ = 'boolean'.
  WHEN 'f'.        rv_ = 'number'.
  WHEN OTHERS.     rv_ = 'string'.  " fallback
ENDCASE.
```

**Генерируемая структура:**
```json
{
  "type": "object",
  "properties": {
    "param_name": {
      "type": "string",
      "description": "Parameter description from DOCU"
    }
  },
  "required": ["non_optional_params"]
}
```

### 3.4 Детекция Function Call в ответе

`ZCL_LLM_00_CHAT_OUT` содержит:

```abap
METHOD is_function_call.
  DATA(lv_) = to_lower( VALUE #( ms_-choices[ 1 ]-finish_reason OPTIONAL ) ).
  rv_ = boolc( lv_ = 'function_call' ).
ENDMETHOD.

METHOD get_function_name.
  rv_ = VALUE #( ms_-choices[ 1 ]-message-function_call-name OPTIONAL ).
ENDMETHOD.

METHOD get_function.
  IF NOT is_function_call( ).
    RETURN.
  ENDIF.
  ro_ = zcl_llm_00_function=>new( CONV #( me->get_function_name( ) ) ).
ENDMETHOD.
```

**Ограничения:**
- Работает только с legacy OpenAI `function_call` format
- Не поддерживает новый `tool_calls` формат
- Не поддерживает Claude `tool_use` blocks

---

## 4. Система трейсинга и логирования

### 4.1 `ZIF_LLM_00_TRACE` - Трейсинг промптов

```abap
INTERFACE zif_llm_00_trace PUBLIC.

  METHODS in                   " Входящий запрос
    IMPORTING iv_   TYPE string
              iv_id TYPE string OPTIONAL.

  METHODS out                  " Исходящий ответ
    IMPORTING iv_   TYPE string
              iv_id TYPE string OPTIONAL.

ENDINTERFACE.
```

**Интеграция в классах:**

```abap
" ZCL_LLM_00_LLM_LAZY
CLASS-DATA gv_debug TYPE sap_bool.
CLASS-DATA go_trace TYPE REF TO zif_llm_00_trace.

CLASS-METHODS _debug
  IMPORTING iv_ TYPE sap_bool
            io_ TYPE REF TO zif_llm_00_trace OPTIONAL.

" Использование в api_send:
me->_in( iv_ ).  " Логирует запрос перед отправкой

" ZCL_LLM_00_STEP_LAZY - аналогично
```

**Включение трейсинга:**
```abap
DATA(lo_trace) = NEW lcl_my_trace( ).
zcl_llm_00_llm_lazy=>_debug( iv_ = abap_true io_ = lo_trace ).
zcl_llm_00_step_lazy=>_debug( iv_ = abap_true io_ = lo_trace ).
```

### 4.2 `ZIF_LLM_LOGGER` - Логирование сообщений

```abap
INTERFACE zif_llm_logger PUBLIC.

  TYPES: ts_msg TYPE zif_llm_log=>ts_msg.
  TYPES: tt_msg TYPE zif_llm_log=>tt_msg.

  DATA gv_msg TYPE string.
  DATA mt_msg TYPE tt_msg.

  METHODS display
    IMPORTING iv_mode TYPE csequence OPTIONAL.

  METHODS add
    IMPORTING io_            TYPE any OPTIONAL
              iv_type        TYPE symsgty OPTIONAL
              is_context     TYPE simple OPTIONAL
              iv_callback_fm TYPE csequence OPTIONAL
              iv_importance  TYPE balprobcl OPTIONAL
    RETURNING VALUE(ro_) TYPE REF TO zif_llm_logger.

  " Shortcut methods
  METHODS a IMPORTING io_ TYPE any RETURNING VALUE(ro_) TYPE REF TO zif_llm_logger.  " Abort
  METHODS e IMPORTING io_ TYPE any RETURNING VALUE(ro_) TYPE REF TO zif_llm_logger.  " Error
  METHODS w IMPORTING io_ TYPE any RETURNING VALUE(ro_) TYPE REF TO zif_llm_logger.  " Warning
  METHODS i IMPORTING io_ TYPE any RETURNING VALUE(ro_) TYPE REF TO zif_llm_logger.  " Info
  METHODS s IMPORTING io_ TYPE any RETURNING VALUE(ro_) TYPE REF TO zif_llm_logger.  " Success

ENDINTERFACE.
```

### 4.3 `ZIF_LLM_LOG` - Чтение логов

```abap
INTERFACE zif_llm_log PUBLIC.

  TYPES: BEGIN OF ts_msg,
           type    TYPE symsgty,
           message TYPE string,
           context TYPE string,
           ...
         END OF ts_msg.
  TYPES: tt_msg TYPE STANDARD TABLE OF ts_msg.

  " Получение логов в разных форматах
  METHODS get_tt_msg RETURNING VALUE(rt_) TYPE tt_msg.
  METHODS get_bapiret2_t RETURNING VALUE(rt_) TYPE bapiret2_t.

ENDINTERFACE.
```

---

## 5. Claude-специфичная поддержка

### 5.1 Request - `ZCL_LLM_00_CLAUDE_IN`

```abap
TYPES: BEGIN OF ts_claude_message,
         role    TYPE string,
         content TYPE string,
       END OF ts_claude_message.
TYPES: tt_claude_message TYPE STANDARD TABLE OF ts_claude_message.

TYPES: BEGIN OF ts_claude_request,
         model       TYPE string,
         max_tokens  TYPE i,           " REQUIRED для Claude!
         system      TYPE string,      " Отдельно от messages
         messages    TYPE tt_claude_message,
         temperature TYPE p LENGTH 3 DECIMALS 2,
         stream      TYPE abap_bool,
       END OF ts_claude_request.
```

**Отсутствует:**
```abap
" НЕТ в текущей реализации:
tools       TYPE tt_claude_tool,
tool_choice TYPE string,  " auto | any | tool
```

### 5.2 Response - `ZCL_LLM_00_CLAUDE_OUT`

```abap
TYPES: BEGIN OF ts_claude_content_block,
         type TYPE string,    " Только 'text' поддерживается!
         text TYPE string,
       END OF ts_claude_content_block.

TYPES: BEGIN OF ts_claude_response,
         id            TYPE string,
         type          TYPE string,
         role          TYPE string,
         content       TYPE tt_claude_content,
         model         TYPE string,
         stop_reason   TYPE string,
         stop_sequence TYPE string,
         usage         TYPE ts_claude_usage,
       END OF ts_claude_response.
```

**Отсутствует поддержка:**
```abap
" Content block type = 'tool_use':
" {
"   "type": "tool_use",
"   "id": "toolu_01A09q90qw90lq917835lhs09",
"   "name": "get_weather",
"   "input": {"location": "Paris"}
" }
```

### 5.3 Payload Adapter - `ZCL_LLM_00_PAYLOAD_ADAPTER_CL`

```abap
METHOD zif_llm_00_payload_adapter~input.
  " Разделяет system от messages
  " Добавляет JSON instruction если iv_json = true
  " НО: не добавляет tools в запрос!
ENDMETHOD.

METHOD zif_llm_00_payload_adapter~output.
  " Извлекает text из content blocks
  " НО: игнорирует tool_use blocks!
ENDMETHOD.
```

---

## 6. Типы данных в `ZIF_LLM_00_TYPES`

### 6.1 Существующие типы для Tool Calling

```abap
" Function call (legacy OpenAI format)
TYPES: BEGIN OF ts_function_call,
         name      TYPE string,
         arguments TYPE string,
       END OF ts_function_call.

" Message with function_call
TYPES: BEGIN OF ts_message_out,
         role          TYPE string,
         content       TYPE string,
         function_call TYPE ts_function_call,
       END OF ts_message_out.

" Function definition
TYPES: BEGIN OF ts_function,
         name        TYPE string,
         description TYPE string,
         parameters  TYPE REF TO zif_llm_00_json,
       END OF ts_function.

" Reasoning API (O1/O3) - есть tools
TYPES: tt_tools TYPE STANDARD TABLE OF REF TO data.

TYPES: BEGIN OF ts_reasoning_out,
         ...
         parallel_tool_calls  TYPE abap_bool,
         tool_choice          TYPE string,     " 'auto'
         tools                TYPE tt_tools,
         ...
       END OF ts_reasoning_out.
```

### 6.2 Чего не хватает

```abap
" Tool call (новый формат OpenAI/Claude)
TYPES: BEGIN OF ts_tool_call,
         id        TYPE string,      " Уникальный ID вызова
         type      TYPE string,      " 'function'
         function  TYPE ts_function_call,
       END OF ts_tool_call.
TYPES: tt_tool_call TYPE STANDARD TABLE OF ts_tool_call.

" Tool result message
TYPES: BEGIN OF ts_tool_result_message,
         role         TYPE string,   " 'tool'
         tool_call_id TYPE string,
         content      TYPE string,
       END OF ts_tool_result_message.
```

---

## 7. Предлагаемая архитектура Tool/Function Support

### 7.1 Новый интерфейс `ZIF_LLM_00_TOOL`

```abap
INTERFACE zif_llm_00_tool PUBLIC.

  "========================================
  " Tool Parameter Definition
  "========================================
  TYPES: BEGIN OF ts_tool_param,
           name        TYPE string,
           type        TYPE string,      " string|number|integer|boolean|array|object
           description TYPE string,
           required    TYPE abap_bool,
           enum        TYPE string_table, " Опциональные enum values
           default     TYPE string,       " Значение по умолчанию
         END OF ts_tool_param.
  TYPES tt_tool_param TYPE STANDARD TABLE OF ts_tool_param WITH KEY name.

  "========================================
  " Tool Definition (JSON Schema for LLM)
  "========================================
  TYPES: BEGIN OF ts_tool_def,
           name        TYPE string,
           description TYPE string,
           parameters  TYPE tt_tool_param,
           category    TYPE string,       " Группировка: 'sap', 'custom', 'system'
         END OF ts_tool_def.

  "========================================
  " Tool Invocation Result
  "========================================
  TYPES: BEGIN OF ts_tool_result,
           success   TYPE abap_bool,
           output    TYPE string,         " JSON или text результат
           error     TYPE string,         " Сообщение об ошибке
           data      TYPE REF TO data,    " Структурированные данные
           duration  TYPE i,              " Время выполнения (ms)
           trace     TYPE string,         " Debug trace
         END OF ts_tool_result.

  "========================================
  " Tool Call (from LLM response)
  "========================================
  TYPES: BEGIN OF ts_tool_call,
           id        TYPE string,         " tool_use_id (Claude) / call_id (OpenAI)
           name      TYPE string,
           arguments TYPE string,         " JSON string
         END OF ts_tool_call.
  TYPES tt_tool_call TYPE STANDARD TABLE OF ts_tool_call WITH KEY id.

  "========================================
  " Methods
  "========================================
  METHODS get_name
    RETURNING VALUE(rv_) TYPE string.

  METHODS get_definition
    RETURNING VALUE(rs_) TYPE ts_tool_def.

  METHODS get_definition_json
    RETURNING VALUE(rv_) TYPE string.     " OpenAI/Claude compatible format

  METHODS invoke
    IMPORTING iv_arguments TYPE string    " JSON arguments
              iv_call_id   TYPE string OPTIONAL
    RETURNING VALUE(rs_)   TYPE ts_tool_result.

  METHODS is_stateful
    RETURNING VALUE(rv_) TYPE abap_bool.

  METHODS get_trace
    RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_trace.

  METHODS set_trace
    IMPORTING io_ TYPE REF TO zif_llm_00_trace.

ENDINTERFACE.
```

### 7.2 Иерархия классов Tool Wrappers

```
                    ZIF_LLM_00_TOOL
                          │
          ┌───────────────┼───────────────┐
          │               │               │
          ▼               ▼               ▼
  ZCL_LLM_00_TOOL   ZCL_LLM_00_TOOL   ZCL_LLM_00_TOOL
       _FM              _REPORT          _METHOD
          │               │               │
          │               │               ├── Static methods
          │               │               └── Instance methods
          │               │
          │               └── SUBMIT + ALV capture
          │
          └── RFC / Normal FM


  ZCL_LLM_00_TOOL_CUSTOM        " User implements ZIF_LLM_00_TOOL
          │
          ├── Calculator
          ├── DateTime
          ├── SQL Query
          └── ... любые custom tools
```

### 7.3 Tool Registry

```abap
CLASS zcl_llm_00_tool_registry DEFINITION PUBLIC CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES tt_tool TYPE STANDARD TABLE OF REF TO zif_llm_00_tool WITH EMPTY KEY.

    CLASS-METHODS new
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    " Регистрация разных типов инструментов
    METHODS register
      IMPORTING io_ TYPE REF TO zif_llm_00_tool
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    METHODS register_fm
      IMPORTING iv_fm TYPE tfdir-funcname
                iv_description TYPE string OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    METHODS register_report
      IMPORTING iv_report TYPE sy-repid
                iv_variant TYPE variant OPTIONAL
                iv_capture_alv TYPE abap_bool DEFAULT abap_true
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    METHODS register_method
      IMPORTING iv_class  TYPE seoclsname
                iv_method TYPE seocmpname
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    METHODS register_instance
      IMPORTING io_instance TYPE REF TO object
                iv_method   TYPE seocmpname
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_registry.

    " Поиск и получение
    METHODS get_tool
      IMPORTING iv_name TYPE string
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_tool.

    METHODS get_tools
      RETURNING VALUE(rt_) TYPE tt_tool.

    METHODS get_tools_json
      RETURNING VALUE(rv_) TYPE string.   " JSON array для LLM

    METHODS get_tool_names
      RETURNING VALUE(rt_) TYPE string_table.

  PRIVATE SECTION.
    DATA mt_tools TYPE tt_tool.
ENDCLASS.
```

### 7.4 Agentic Executor

```abap
CLASS zcl_llm_00_agent DEFINITION PUBLIC CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES: BEGIN OF ts_config,
             max_iterations   TYPE i,       " Макс. итераций (default 10)
             auto_approve     TYPE abap_bool, " Авто-выполнение tools
             system_prompt    TYPE string,  " Системный промпт
             stop_on_error    TYPE abap_bool, " Остановка при ошибке tool
             parallel_tools   TYPE abap_bool, " Параллельное выполнение
           END OF ts_config.

    TYPES: BEGIN OF ts_message,
             role         TYPE string,
             content      TYPE string,
             tool_call_id TYPE string,
             tool_calls   TYPE zif_llm_00_tool=>tt_tool_call,
           END OF ts_message.
    TYPES tt_message TYPE STANDARD TABLE OF ts_message WITH EMPTY KEY.

    TYPES: BEGIN OF ts_result,
             success      TYPE abap_bool,
             final_answer TYPE string,
             iterations   TYPE i,
             messages     TYPE tt_message,     " Вся история
             tool_calls   TYPE zif_llm_00_tool=>tt_tool_call,  " Все вызовы
             total_tokens TYPE i,
             duration     TYPE i,              " Общее время (ms)
           END OF ts_result.

    CLASS-METHODS new
      IMPORTING io_llm      TYPE REF TO zif_llm_00_llm_lazy
                io_registry TYPE REF TO zcl_llm_00_tool_registry
                io_trace    TYPE REF TO zif_llm_00_trace OPTIONAL
                io_logger   TYPE REF TO zif_llm_logger OPTIONAL
                is_config   TYPE ts_config OPTIONAL
      RETURNING VALUE(ro_)  TYPE REF TO zcl_llm_00_agent.

    METHODS run
      IMPORTING iv_prompt  TYPE string
      RETURNING VALUE(rs_) TYPE ts_result
      RAISING   zcx_s.

    METHODS run_async
      IMPORTING iv_prompt  TYPE string
      RETURNING VALUE(ro_) TYPE REF TO zif_llm_00_step_result
      RAISING   zcx_s.

  PRIVATE SECTION.
    DATA mo_llm      TYPE REF TO zif_llm_00_llm_lazy.
    DATA mo_registry TYPE REF TO zcl_llm_00_tool_registry.
    DATA mo_trace    TYPE REF TO zif_llm_00_trace.
    DATA mo_logger   TYPE REF TO zif_llm_logger.
    DATA ms_config   TYPE ts_config.
    DATA mt_messages TYPE tt_message.
ENDCLASS.
```

---

## 8. Расширения для Claude/OpenAI поддержки

### 8.1 Claude Request с Tools

```abap
" Расширить ZCL_LLM_00_CLAUDE_IN

TYPES: BEGIN OF ts_claude_tool_input_schema,
         type       TYPE string,        " 'object'
         properties TYPE REF TO data,   " JSON object
         required   TYPE string_table,
       END OF ts_claude_tool_input_schema.

TYPES: BEGIN OF ts_claude_tool,
         name         TYPE string,
         description  TYPE string,
         input_schema TYPE ts_claude_tool_input_schema,
       END OF ts_claude_tool.
TYPES: tt_claude_tool TYPE STANDARD TABLE OF ts_claude_tool.

TYPES: BEGIN OF ts_claude_request,
         model       TYPE string,
         max_tokens  TYPE i,
         system      TYPE string,
         messages    TYPE tt_claude_message,
         tools       TYPE tt_claude_tool,        " ◄── ДОБАВИТЬ
         tool_choice TYPE string,                " ◄── auto|any|tool
         temperature TYPE p LENGTH 3 DECIMALS 2,
         stream      TYPE abap_bool,
       END OF ts_claude_request.
```

### 8.2 Claude Response с Tool Use

```abap
" Расширить ZCL_LLM_00_CLAUDE_OUT

TYPES: BEGIN OF ts_claude_content_block,
         type  TYPE string,     " 'text' | 'tool_use'
         " For type = 'text':
         text  TYPE string,
         " For type = 'tool_use':
         id    TYPE string,
         name  TYPE string,
         input TYPE string,     " JSON string
       END OF ts_claude_content_block.

METHODS get_tool_calls
  RETURNING VALUE(rt_) TYPE zif_llm_00_tool=>tt_tool_call.

METHODS has_tool_calls
  RETURNING VALUE(rv_) TYPE abap_bool.
```

### 8.3 Tool Result Message для Claude

```abap
" Формат сообщения с результатом tool:
" {
"   "role": "user",
"   "content": [
"     {
"       "type": "tool_result",
"       "tool_use_id": "toolu_01A09q90qw90lq917835lhs09",
"       "content": "The weather in Paris is sunny, 22°C"
"     }
"   ]
" }

TYPES: BEGIN OF ts_claude_tool_result,
         type        TYPE string,   " 'tool_result'
         tool_use_id TYPE string,
         content     TYPE string,
         is_error    TYPE abap_bool,
       END OF ts_claude_tool_result.
```

---

## 9. Интеграция с трейсингом

### 9.1 Расширенный Trace Interface

```abap
INTERFACE zif_llm_00_trace PUBLIC.

  " Существующие методы
  METHODS in  IMPORTING iv_ TYPE string iv_id TYPE string OPTIONAL.
  METHODS out IMPORTING iv_ TYPE string iv_id TYPE string OPTIONAL.

  " Новые методы для tool tracing
  METHODS tool_call
    IMPORTING iv_id   TYPE string      " tool_use_id
              iv_name TYPE string      " tool name
              iv_args TYPE string.     " JSON arguments

  METHODS tool_result
    IMPORTING iv_id      TYPE string
              iv_success TYPE abap_bool
              iv_result  TYPE string
              iv_duration TYPE i.

  METHODS agent_iteration
    IMPORTING iv_iteration TYPE i
              iv_action    TYPE string.   " 'start'|'tool_exec'|'llm_call'|'end'

ENDINTERFACE.
```

### 9.2 Trace Flow в Agent

```
┌────────────────────────────────────────────────────────────────────┐
│                        AGENT TRACE FLOW                            │
├────────────────────────────────────────────────────────────────────┤
│                                                                    │
│  [ITER 1] agent_iteration( 1, 'start' )                           │
│      │                                                             │
│      ├──▶ in( system_prompt + tools_json, 'AGENT_INIT' )          │
│      │                                                             │
│      ├──▶ in( user_prompt, 'USER' )                               │
│      │                                                             │
│      ├──▶ in( llm_request_json, 'LLM_REQUEST' )                   │
│      │                                                             │
│      ├──◀ out( llm_response_json, 'LLM_RESPONSE' )                │
│      │                                                             │
│      ├──▶ tool_call( 'toolu_123', 'calculator', '{"expr":"2+2"}' )│
│      │                                                             │
│      ├──◀ tool_result( 'toolu_123', true, '4', 5 )                │
│      │                                                             │
│  [ITER 2] agent_iteration( 2, 'llm_call' )                        │
│      │                                                             │
│      ├──▶ in( messages_with_tool_result, 'LLM_REQUEST' )          │
│      │                                                             │
│      ├──◀ out( final_answer, 'LLM_RESPONSE' )                     │
│      │                                                             │
│  [END] agent_iteration( 2, 'end' )                                │
│                                                                    │
└────────────────────────────────────────────────────────────────────┘
```

---

## 10. Реализация Tool Wrappers

### 10.1 Function Module Wrapper

```abap
CLASS zcl_llm_00_tool_fm DEFINITION PUBLIC CREATE PRIVATE.
  PUBLIC SECTION.
    INTERFACES zif_llm_00_tool.

    CLASS-METHODS new
      IMPORTING iv_fm TYPE tfdir-funcname
                iv_description TYPE string OPTIONAL
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_fm
      RAISING zcx_s.

  PRIVATE SECTION.
    DATA mv_fm TYPE tfdir-funcname.
    DATA ms_par TYPE zif_llm_00_function=>ts_par.

    METHODS read_fm_metadata RAISING zcx_s.
    METHODS build_parameter_table
      IMPORTING iv_json TYPE string
      RETURNING VALUE(rt_) TYPE abap_func_parmbind_tab.
ENDCLASS.

CLASS zcl_llm_00_tool_fm IMPLEMENTATION.

  METHOD zif_llm_00_tool~invoke.
    DATA(lt_ptab) = me->build_parameter_table( iv_arguments ).
    DATA lt_etab TYPE abap_func_excpbind_tab.
    APPEND VALUE #( name = 'OTHERS' value = REF #( sy-subrc ) ) TO lt_etab.

    CALL FUNCTION mv_fm
      PARAMETER-TABLE lt_ptab
      EXCEPTION-TABLE lt_etab.

    IF sy-subrc = 0.
      rs_-success = abap_true.
      rs_-output = me->serialize_exports( lt_ptab ).
    ELSE.
      rs_-success = abap_false.
      rs_-error = |FM { mv_fm } error: { sy-subrc }|.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
```

### 10.2 Report Wrapper с ALV Capture

```abap
CLASS zcl_llm_00_tool_report DEFINITION PUBLIC CREATE PRIVATE.
  PUBLIC SECTION.
    INTERFACES zif_llm_00_tool.

    CLASS-METHODS new
      IMPORTING iv_report TYPE sy-repid
                iv_variant TYPE variant OPTIONAL
                iv_capture_alv TYPE abap_bool DEFAULT abap_true
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_report.

  PRIVATE SECTION.
    DATA mv_report TYPE sy-repid.
    DATA mv_variant TYPE variant.
    DATA mv_capture_alv TYPE abap_bool.
ENDCLASS.

CLASS zcl_llm_00_tool_report IMPLEMENTATION.

  METHOD zif_llm_00_tool~invoke.
    " Парсинг аргументов в selection screen
    DATA(lt_rsparams) = me->build_rsparams( iv_arguments ).

    IF mv_capture_alv = abap_true.
      " Включить перехват ALV
      cl_salv_bs_runtime_info=>set(
        EXPORTING display  = abap_false
                  metadata = abap_true
                  data     = abap_true
      ).
    ENDIF.

    " Выполнить репорт
    SUBMIT (mv_report)
      WITH SELECTION-TABLE lt_rsparams
      USING SELECTION-SET mv_variant
      EXPORTING LIST TO MEMORY
      AND RETURN.

    IF mv_capture_alv = abap_true.
      TRY.
          " Получить данные ALV
          cl_salv_bs_runtime_info=>get_data_ref(
            IMPORTING r_data = DATA(lr_data)
          ).
          rs_-data = lr_data.
          rs_-output = zcl_llm_00_json=>to_json( lr_data ).
          rs_-success = abap_true.
        CATCH cx_salv_bs_sc_runtime_info.
          " ALV не был выведен - получить LIST
          rs_-output = me->get_list_from_memory( ).
          rs_-success = abap_true.
      ENDTRY.
      cl_salv_bs_runtime_info=>clear_all( ).
    ELSE.
      rs_-output = me->get_list_from_memory( ).
      rs_-success = abap_true.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
```

### 10.3 Static Method Wrapper

```abap
CLASS zcl_llm_00_tool_method DEFINITION PUBLIC CREATE PRIVATE.
  PUBLIC SECTION.
    INTERFACES zif_llm_00_tool.

    CLASS-METHODS new
      IMPORTING iv_class  TYPE seoclsname
                iv_method TYPE seocmpname
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_method
      RAISING zcx_s.

  PRIVATE SECTION.
    DATA mv_class  TYPE seoclsname.
    DATA mv_method TYPE seocmpname.
    DATA mo_class_descr TYPE REF TO cl_abap_classdescr.
ENDCLASS.

CLASS zcl_llm_00_tool_method IMPLEMENTATION.

  METHOD zif_llm_00_tool~get_definition.
    " Использовать RTTI для интроспекции
    DATA(lt_methods) = mo_class_descr->methods.
    DATA(ls_method) = lt_methods[ name = mv_method ].

    " Построить параметры из сигнатуры метода
    LOOP AT ls_method-parameters INTO DATA(ls_param)
         WHERE parm_kind = cl_abap_classdescr=>importing.
      APPEND VALUE #(
        name        = to_lower( ls_param-name )
        type        = me->abap_to_json_type( ls_param-type_kind )
        description = ''  " RTTI не даёт описания
        required    = xsdbool( ls_param-is_optional = abap_false )
      ) TO rs_-parameters.
    ENDLOOP.
  ENDMETHOD.

  METHOD zif_llm_00_tool~invoke.
    DATA(lt_params) = me->parse_arguments( iv_arguments ).

    CALL METHOD (mv_class)=>(mv_method)
      PARAMETER-TABLE lt_params.

    rs_-success = abap_true.
    rs_-output = me->serialize_result( lt_params ).
  ENDMETHOD.

ENDCLASS.
```

### 10.4 Instance Method Wrapper (Stateful)

```abap
CLASS zcl_llm_00_tool_instance DEFINITION PUBLIC CREATE PRIVATE.
  PUBLIC SECTION.
    INTERFACES zif_llm_00_tool.

    CLASS-METHODS new
      IMPORTING io_instance TYPE REF TO object
                iv_method   TYPE seocmpname
      RETURNING VALUE(ro_) TYPE REF TO zcl_llm_00_tool_instance.

  PRIVATE SECTION.
    DATA mo_instance TYPE REF TO object.
    DATA mv_method   TYPE seocmpname.
ENDCLASS.

CLASS zcl_llm_00_tool_instance IMPLEMENTATION.

  METHOD zif_llm_00_tool~is_stateful.
    rv_ = abap_true.  " Instance tools are stateful!
  ENDMETHOD.

  METHOD zif_llm_00_tool~invoke.
    DATA(lt_params) = me->parse_arguments( iv_arguments ).

    CALL METHOD mo_instance->(mv_method)
      PARAMETER-TABLE lt_params.

    rs_-success = abap_true.
    rs_-output = me->serialize_result( lt_params ).
  ENDMETHOD.

ENDCLASS.
```

---

## 11. Пример использования

```abap
REPORT zllm_agent_demo.

START-OF-SELECTION.

  TRY.
      " 1. Создать tracer
      DATA(lo_trace) = zcl_llm_00_trace_console=>new( ).

      " 2. Создать registry и зарегистрировать tools
      DATA(lo_registry) = zcl_llm_00_tool_registry=>new( ).

      " FM tools
      lo_registry->register_fm( 'BAPI_USER_GET_DETAIL' ).
      lo_registry->register_fm( 'RFC_READ_TABLE' ).

      " Report tool с ALV capture
      lo_registry->register_report(
        iv_report = 'RSUSR002'
        iv_variant = 'ALL_USERS'
      ).

      " Static method tool
      lo_registry->register_method(
        iv_class  = 'ZCL_SALES_UTIL'
        iv_method = 'GET_TOP_CUSTOMERS'
      ).

      " Custom tool
      lo_registry->register( zcl_llm_00_tool_calculator=>new( ) ).

      " Stateful tool (instance)
      DATA(lo_session) = NEW zcl_my_session( ).
      lo_registry->register_instance(
        io_instance = lo_session
        iv_method   = 'EXECUTE_ACTION'
      ).

      " 3. Создать LLM
      DATA(lo_llm) = zcl_llm_00_llm_lazy=>new_from_file(
        io_ = zcl_llm_00_file_local=>new( 'DEFAULT_CLAUDE.ENV' )
      ).

      " 4. Включить tracing
      zcl_llm_00_llm_lazy=>_debug( iv_ = abap_true io_ = lo_trace ).

      " 5. Создать agent
      DATA(lo_agent) = zcl_llm_00_agent=>new(
        io_llm      = lo_llm
        io_registry = lo_registry
        io_trace    = lo_trace
        is_config   = VALUE #(
          max_iterations = 10
          auto_approve   = abap_true
          system_prompt  = 'You are an SAP expert assistant.'
        )
      ).

      " 6. Запустить
      DATA(ls_result) = lo_agent->run(
        'Find all users with SAP_ALL profile and show their last login dates'
      ).

      " 7. Вывести результат
      cl_demo_output=>display( ls_result-final_answer ).

    CATCH zcx_s INTO DATA(lx_).
      cl_demo_output=>display( lx_->get_text( ) ).
  ENDTRY.
```

---

## 12. Рекомендации по реализации

### 12.1 Приоритеты

| # | Задача | Сложность | Влияние |
|---|--------|-----------|---------|
| 1 | `ZIF_LLM_00_TOOL` interface | Low | High |
| 2 | `ZCL_LLM_00_TOOL_FM` wrapper | Medium | High |
| 3 | Расширить Claude types для tools | Medium | High |
| 4 | `ZCL_LLM_00_TOOL_REGISTRY` | Low | High |
| 5 | `ZCL_LLM_00_AGENT` executor | High | Critical |
| 6 | Расширить `ZIF_LLM_00_TRACE` | Low | Medium |
| 7 | `ZCL_LLM_00_TOOL_REPORT` | Medium | Medium |
| 8 | `ZCL_LLM_00_TOOL_METHOD` | Medium | Medium |
| 9 | `ZCL_LLM_00_TOOL_INSTANCE` | Low | Medium |

### 12.2 Backward Compatibility

- Сохранить `ZIF_LLM_00_FUNCTION` для совместимости
- Добавить метод `as_tool( )` в `ZCL_LLM_00_FUNCTION` для конвертации
- Payload adapters должны работать и без tools

### 12.3 Тестирование

- Unit tests для каждого tool wrapper
- Integration tests для agent loop
- Mock tools для тестирования без реальных FM/reports

---

## 13. Заключение

Текущая архитектура $ZLLM* предоставляет хорошую базу для расширения:
- Чистое разделение LLM/Step/Flow
- Payload adapters для разных провайдеров
- Работающий трейсинг через `ZIF_LLM_00_TRACE`
- JSON сериализация через `ZIF_LLM_00_JSON`

Для полноценной agentic поддержки требуется:
1. Новый интерфейс `ZIF_LLM_00_TOOL` с унифицированным invoke
2. Tool wrappers для FM, REPORT, методов классов
3. Расширение Claude/OpenAI типов для tool_use
4. Agent executor с итеративным loop

Предложенная архитектура позволяет:
- Легко добавлять новые типы tools
- Использовать stateful tools для сложных сценариев
- Полный трейсинг всех вызовов
- Совместимость с существующим кодом
