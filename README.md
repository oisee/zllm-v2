# ZLLM-V2

ABAP LLM Framework with Tool Calling and Research Agent capabilities.

**Release v1.0.0** - 2026-01-03

## Features

- **Multi-Provider Support**: Claude, OpenAI/GPT, Ollama (local models)
- **Tool Layer**: Function Modules, Static Methods, Custom Tools
- **Research Agent**: Autonomous codebase investigation with 12 built-in tools
- **Buffer System**: Auto-truncation of large outputs with chunked reading
- **Dictionary Tools**: Table structure, data queries, CDS view analysis
- **Trace & Persistence**: Full conversation logging with BIN/file storage
- **Caching**: Request/response caching with Q-A pair storage

## Package Structure

```
$ZLLM_00/
├── Core
│   ├── ZCL_LLM_00_LLM_LAZY       - Lazy LLM client
│   ├── ZCL_LLM_00_EXECUTOR       - Agent loop executor
│   └── ZCL_LLM_00_CAPABILITIES   - Model capability detection
├── Tools
│   ├── ZIF_LLM_00_TOOL           - Tool interface
│   ├── ZCL_LLM_00_TOOL_FM        - Function Module wrapper
│   ├── ZCL_LLM_00_TOOL_METHOD    - Static Method wrapper
│   ├── ZCL_LLM_00_TOOL_CUSTOM    - Abstract base for custom tools
│   └── ZCL_LLM_00_TOOL_REGISTRY  - Tool management
├── Research Agent
│   ├── ZCL_LLM_00_RESEARCH_AGENT - Main orchestrator
│   ├── ZCL_LLM_00_AGENT_CTX      - Agent context/state
│   ├── ZCL_LLM_00_AGENT_T_SEARCH - Search objects tool
│   ├── ZCL_LLM_00_AGENT_T_SOURCE - Read source code tool
│   ├── ZCL_LLM_00_AGENT_T_CALLERS - Where-used analysis
│   ├── ZCL_LLM_00_AGENT_T_CALLEES - Dependency analysis
│   ├── ZCL_LLM_00_AGENT_T_TABLE  - Table/structure/DTEL definition
│   ├── ZCL_LLM_00_AGENT_T_QUERY  - Query table data (SELECT)
│   ├── ZCL_LLM_00_AGENT_T_CDS    - CDS view source & dependencies
│   ├── ZCL_LLM_00_AGENT_T_GREP   - Cross-package source search
│   ├── ZCL_LLM_00_AGENT_BUFFER   - Response buffer (singleton)
│   ├── ZCL_LLM_00_AGENT_T_READ   - Read chunks from buffer
│   ├── ZCL_LLM_00_AGENT_T_SEARCH_BUF - Search within buffer
│   ├── ZCL_LLM_00_AGENT_T_FINDING - Record findings
│   └── ZCL_LLM_00_AGENT_T_DOC    - Generate documentation
├── Persistence
│   ├── ZCL_LLM_00_TRACE          - Trace with BIN/file persistence
│   ├── ZCL_LLM_00_CACHE          - Request/response cache
│   └── ZCL_LLM_00_QA_STORE       - Q-A pair storage
└── Demo Programs
    ├── ZLLM_00_TOOL_DEMO         - Tool layer demo
    └── ZLLM_00_AGENT_DEMO        - Research agent demo
```

## Agent Tools

The Research Agent has **12 built-in tools**:

| Tool | Description |
|------|-------------|
| `search_object` | Find ABAP objects by name pattern (wildcards supported) |
| `get_source` | Read source code of programs, classes, functions, interfaces |
| `get_callers` | Where-used analysis (who calls this object) |
| `get_callees` | Dependency analysis (what does this object call) |
| `get_table` | Get table/structure/data element definition from DDIC |
| `query_table` | Query data from tables (SELECT with WHERE clause) |
| `get_cds` | Get CDS view DDL source and base object dependencies |
| `grep_source` | Search patterns across source code in packages |
| `read_buffer` | Read chunks from large buffered responses |
| `search_buffer` | Search within buffered content by pattern |
| `add_finding` | Record important discoveries during investigation |
| `create_doc` | Generate markdown documentation |

## Quick Start

### 1. Configure LLM

Create a `.env` file in ZLLM_00_BIN table:

```env
# Claude
API_URL=https://api.anthropic.com/v1/messages
API_KEY=sk-ant-...
API_MODEL=claude-sonnet-4-20250514
MODEL_TYPE=CLAUDE

# Or OpenAI
API_URL=https://api.openai.com/v1/chat/completions
API_KEY=sk-...
API_MODEL=gpt-4.1
MODEL_TYPE=GPT

# Or Ollama (local)
API_URL=http://localhost:11434/
API_KEY=ollama
API_MODEL=qwen3
MODEL_TYPE=GPT
```

### 2. Run Research Agent

```
SE38 → ZLLM_00_AGENT_DEMO

Parameters:
- p_bin:    $ZRAY_{sy-uname}  (auto-derived)
- p_env:    DEFAULT.env
- p_quest:  "What objects are in package $ZLLM_00?"
- s_pack:   $ZLLM*
- p_maxitr: 15
```

### 3. Example Output

The agent will:
1. Search for objects matching the pattern
2. Read source code of key classes
3. Analyze callers/callees
4. **Query table structures and data**
5. **Analyze CDS views**
6. Record findings
7. Generate markdown documentation

## Ollama Model Compatibility

See [docs/ollama-model-compatibility.md](docs/ollama-model-compatibility.md) for details.

### Recommended Models

| Model | Tool Calling | Quality | Notes |
|-------|-------------|---------|-------|
| **qwen3** | Excellent | Best for agents |
| **gpt-oss:20b** | Good | OpenAI open-weight |
| **llama3.1:8b** | Good | Efficient |
| **mistral:7b** | Good | Lightweight |

### Quick Test

```bash
# Pull recommended model
ollama pull qwen3

# Test tool calling
python3 test_ollama_tools.py
```

## Documentation

- [Research Agent Plan](docs/2026-01-03-001-abap-research-agent-plan.md)
- [Ollama Compatibility](docs/ollama-model-compatibility.md)
- [Testing Guide](reports/2026-01-03-004-testing-guide.md)

## Reports

- [Tool Layer Completion](reports/2026-01-02-001-tool-layer-completion.md)
- [Research Agent Implementation](reports/2026-01-03-001-research-agent-implementation.md)
- [Trace & Q-A Persistence](reports/2026-01-03-002-trace-qa-persistence.md)
- [Cache Q Field](reports/2026-01-03-003-cache-q-field.md)
- [**Dictionary Tools Release**](reports/2026-01-03-005-dictionary-tools-release.md)
- [**Buffer System**](reports/2026-01-03-006-buffer-system.md)

## License

MIT
