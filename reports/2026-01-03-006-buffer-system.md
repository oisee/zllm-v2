# Buffer System - Large Response Handling

**Date:** 2026-01-03
**Status:** RELEASED

---

## Summary

Implemented auto-truncation and buffering system for large tool responses, preventing LLM context overflow and enabling chunked reading of large outputs.

## Problem

When tools return large outputs (e.g., source code of large classes, grep results across packages), the LLM context can overflow, causing failures. The agent needs a way to handle large responses gracefully.

## Solution

A buffer system with:
1. **Auto-truncation**: Large responses (>12KB) are automatically truncated
2. **Buffer storage**: Full content stored with unique ID
3. **Chunked reading**: LLM can read specific chunks by offset/length
4. **Pattern search**: LLM can search within buffered content

## New Classes

### 1. ZCL_LLM_00_AGENT_BUFFER (Singleton)

**Purpose:** Central buffer for storing large tool outputs

**Key Constants:**
- `c_max_direct = 12000` - Max chars before truncation
- `c_default_chunk = 8000` - Default chunk size for reading

**Methods:**
| Method | Description |
|--------|-------------|
| `get_instance()` | Get singleton instance |
| `store(content, source)` | Store content, returns buffer ID |
| `read_chunk(id, offset, length)` | Read specific chunk |
| `search(id, pattern, context, max)` | Search within buffer |
| `truncate_if_needed(content)` | Auto-truncate if too large |
| `clear()` | Clear all buffers |

**Truncation Output:**
```
[First 12000 chars of content...]

[TRUNCATED - buffer_id:BUF_001, total:45000 chars, showing first 12000]
Use read_buffer(id, offset, length) or search_buffer(id, pattern) for more.
```

---

### 2. ZCL_LLM_00_AGENT_T_GREP (`grep_source`)

**Purpose:** Search for patterns across source code in multiple packages

**Parameters:**
| Name | Type | Required | Description |
|------|------|----------|-------------|
| `pattern` | string | Yes | Search pattern (case-insensitive) |
| `packages` | string | Yes | Comma-separated package names |
| `object_pattern` | string | No | Filter objects by name pattern |
| `max_results` | integer | No | Max matches (default: 50) |

**Object Types Searched:** PROG, CLAS, FUGR, INTF

**Example Output:**
```
Found 15 matches in 8 objects:

ZCL_MY_CLASS (line 45):
  METHOD process. " pattern found here

ZCL_OTHER_CLASS (line 120):
  DATA lv_pattern TYPE string.
...
```

---

### 3. ZCL_LLM_00_AGENT_T_READ (`read_buffer`)

**Purpose:** Read chunks from buffered large responses

**Parameters:**
| Name | Type | Required | Description |
|------|------|----------|-------------|
| `id` | string | Yes | Buffer ID from truncated response |
| `offset` | integer | No | Start position (default: 0) |
| `length` | integer | No | Chars to read (default: 8000) |

**Example Output:**
```
Buffer: BUF_001 (total: 45000 chars)
Reading: offset=8000, length=8000

[Content from position 8000-16000...]

[Position: 8000-16000 of 45000]
```

---

### 4. ZCL_LLM_00_AGENT_T_SEARCH_BUF (`search_buffer`)

**Purpose:** Search within buffered content by pattern

**Parameters:**
| Name | Type | Required | Description |
|------|------|----------|-------------|
| `id` | string | Yes | Buffer ID |
| `pattern` | string | Yes | Search pattern |
| `context` | integer | No | Context lines (default: 2) |
| `max_matches` | integer | No | Max results (default: 20) |

**Example Output:**
```
Buffer: BUF_001
Pattern: "METHOD process"
Found 3 matches:

Match 1 (position 1245):
  ...context before...
  METHOD process.
  ...context after...

Match 2 (position 5678):
  ...
```

---

## Executor Integration

**ZCL_LLM_00_EXECUTOR** updated with `truncate_result` method:

```abap
METHOD truncate_result.
  DATA(lo_buffer) = zcl_llm_00_agent_buffer=>get_instance( ).
  DATA lv_buffer_id TYPE string.
  rv_ = lo_buffer->truncate_if_needed(
    EXPORTING iv_content = iv_result iv_source = iv_tool
    IMPORTING ev_buffer_id = lv_buffer_id ).
ENDMETHOD.
```

Called automatically for all tool results in both Claude and OpenAI loops.

---

## Research Agent Integration

All 3 new tools registered in `ZCL_LLM_00_RESEARCH_AGENT`:

```abap
" Source search and buffer tools
mo_registry->register( NEW zcl_llm_00_agent_t_grep( ) ).
mo_registry->register( NEW zcl_llm_00_agent_t_read( ) ).
mo_registry->register( NEW zcl_llm_00_agent_t_search_buf( ) ).
```

System prompt updated with buffer handling documentation.

---

## Tool Count

Research Agent now has **12 built-in tools** (was 9):

| Category | Tools |
|----------|-------|
| Discovery | `search_object`, `get_source` |
| Analysis | `get_callers`, `get_callees` |
| Dictionary | `get_table`, `query_table`, `get_cds` |
| **Source Search** | `grep_source` |
| **Buffer** | `read_buffer`, `search_buffer` |
| Reporting | `add_finding`, `create_doc` |

---

## Usage Example

1. Agent calls `get_source` on a large class (50KB)
2. Executor auto-truncates to 12KB, stores full in buffer
3. LLM sees: `[TRUNCATED - buffer_id:BUF_001, total:50000...]`
4. LLM can:
   - `read_buffer(id="BUF_001", offset=12000, length=8000)` - read next chunk
   - `search_buffer(id="BUF_001", pattern="METHOD validate")` - find specific method

---

## Benefits

1. **No context overflow** - Large responses safely truncated
2. **Full access** - LLM can still access all content via chunking
3. **Efficient search** - Pattern search without reading entire content
4. **Transparent** - Works automatically, no changes to existing tools
