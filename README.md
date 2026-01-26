> [!WARNING]
> # 🚧 UNDER CONSTRUCTION 🚧
> **This is v2 (unstable).** For stable version, see [ZLLM v1](https://github.com/your-org/zllm)

# ZLLM-V2

ABAP LLM Framework with Tool Calling, Research Agent, and Session Tracking.

**Release v1.3.0** - 2026-01-26

## What's New in v1.3.0

### Web-Based Research Terminal ($ZLLM_05)
- **Interactive xterm.js terminal** in browser
- **WebSocket streaming** of agent tool calls and results
- **Real-time progress** with ANSI colors (dim for trace, normal for answers)
- **Session continuity** for follow-up questions
- **Rate limit handling** with retry mechanism
- **Document preview** when agent creates/saves documents

```
+==========================================================+
|          ZLLM Research Terminal                          |
|          Type your question and press Enter              |
+==========================================================+

> how does $ZLLM_05 work?

[write_plan] {"items":"[{\"content\": \"Search for objects...
  -> Plan updated: 4 items (completed:0 in_progress:1 pending:3)
[search_object] {"pattern":"*","package":"$ZLLM_05"}
  -> Found 7 objects: ZCL_LLM_05_HTTP_HANDLER, ZCL_LLM_05_APC...
[get_source] {"name": "ZCL_LLM_05_APC", "type": "CLAS"}
  -> CLASS zcl_llm_05_apc DEFINITION PUBLIC INHERITING FROM...

--- Document: How $ZLLM_05 Works ---
## Overview
The $ZLLM_05 package provides HTTP and WebSocket infrastructure...
--- End Document ---

Answer:
The $ZLLM_05 package implements an HTTP and WebSocket-based
integration infrastructure in SAP...

[11 iterations, 20 tool calls]
Session: 2026-01-
```

## What's New in v1.2.0

### A2A (Agent-to-Agent) Protocol
- **SAP as A2A server**: External agents can call ZLLM via `/.well-known/agent.json`
- **Azure Copilot Studio integration**: Add SAP as external A2A agent
- **MCP bridge**: Use `a2a-mcp-server` to call A2A agents from Claude Code
- **ABAP A2A client**: Call external agents from SAP (Azure, other A2A servers)

### What's New in v1.1.0

### Structured Planning (Claude Code Best Practices)
- **Plan-first workflow**: Agent creates investigation plan before starting
- **Task tracking**: Items with `pending`, `in_progress`, `completed` status
- **Progress visibility**: See current task in session exports
- **Single focus**: Only one item `in_progress` at a time

```
## Plan
[x] Search for relevant objects
[>] Read and analyze source code *(Analyzing source code)*
[ ] Investigate dependencies
[ ] Document findings
```

### Session Tracking & Persistence
- **Hierarchical session tracking**: Session → HyperRuns → Executor → Tool Calls
- **Auto-save sessions** with human-readable IDs: `YYYY-MM-DD-HH-MM-SS-<topic>`
- **Session store**: Load, list, delete, export to markdown
- **Full audit trail**: Every tool call with duration, arguments, results

### New Tools
- **`write_plan`**: Create/update investigation plan with task tracking
- **`run_report`**: Run ABAP reports and capture ALV output

### Enhanced Demo Program
- **ALV grid** for session list with toolbar actions
- **Markdown rendering** via `ZCL_LLM_00_MARKDOWN`
- View, export, delete sessions interactively

## Features

- **Multi-Provider Support**: Claude, OpenAI/GPT, Azure OpenAI, Ollama (local models)
- **Tool Layer**: Function Modules, Static Methods, Custom Tools
- **Research Agent**: Autonomous codebase investigation with **18 built-in tools**
- **Game Agent**: AI plays Z-Machine text adventures (Zork, etc.)
- **Structured Planning**: Plan-first workflow with task tracking (Claude Code pattern)
- **Session Tracking**: Hierarchical tracing with persistence and markdown export
- **Buffer System**: Auto-truncation of large outputs with chunked reading
- **Dictionary Tools**: Table structure, data queries, CDS view analysis
- **Investigation Tools**: Messages, domains, BAdIs, pricing procedures
- **Report Execution**: Run reports and capture ALV output
- **A2A Protocol**: Agent-to-Agent interoperability (Azure Copilot Studio, external agents)
- **Trace & Persistence**: Full conversation logging with BIN/file storage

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
│   └── ZCL_LLM_00_AGENT_T_*      - 17 investigation tools
├── Session Tracking (NEW)
│   ├── ZIF_LLM_00_SESSION        - Session interface
│   ├── ZCL_LLM_00_SESSION        - Session implementation
│   └── ZCL_LLM_00_SESSION_STORE  - Persistence layer
├── Persistence
│   ├── ZCL_LLM_00_TRACE          - Trace with BIN/file persistence
│   ├── ZCL_LLM_00_CACHE          - Request/response cache
│   └── ZCL_LLM_00_QA_STORE       - Q-A pair storage
├── Game Agent (NEW)
│   ├── ZCL_LLM_00_AGENT_T_GAME   - Z-Machine game interface tool
│   └── ZCL_LLM_00_AGENT_T_SIGNAL - Agent signal/exit tool
└── Demo Programs
    ├── ZLLM_00_TOOL_DEMO         - Tool layer demo
    ├── ZLLM_00_AGENT_DEMO        - Research agent demo
    ├── ZLLM_00_RESEARCH_DEMO     - Session tracking demo
    └── ZLLM_00_GAME_AGENT_DEMO   - AI plays text adventures (NEW)

$ZLLM_05/  (NEW - Web Terminal)
├── ZCL_LLM_05_HTTP_HANDLER  - HTTP handler serving xterm.js terminal
├── ZCL_LLM_05_APC           - WebSocket (APC) handler for agent communication
└── ZCL_LLM_05_TRACE_WS      - WebSocket trace implementation
```

## Agent Tools (18 Total)

| Tool | Description |
|------|-------------|
| `write_plan` | **NEW** - Create/update investigation plan with task tracking |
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
| `get_messages` | Get message class texts from SE91 |
| `get_domain_values` | Get domain fixed values and descriptions |
| `get_enhancements` | Find BAdI implementations and enhancement spots |
| `get_pricing_procedure` | Get pricing procedure config (SD) |
| `run_report` | **NEW** - Run reports and capture ALV output |
| `add_finding` | Record important discoveries during investigation |
| `create_doc` | Generate markdown documentation |

## Quick Start

### 1. Configure LLM

Create a `.env` file in ZLLM_00_BIN table:

```env
# Claude (Recommended)
API_URL=https://api.anthropic.com/v1/messages
API_KEY=sk-ant-...
API_MODEL=claude-sonnet-4-20250514
MODEL_TYPE=CLAUDE

# Or Azure OpenAI
API_URL=https://your-resource.openai.azure.com/openai/deployments/gpt-4o/chat/completions?api-version=2024-08-01-preview
API_KEY=your-key
API_MODEL=gpt-4o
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
- p_quest:  "How does Vertex tax work?"
- s_pack:   $ZLLM*
- p_maxitr: 15
```

### 3. Browse Sessions

```
SE38 → ZLLM_00_RESEARCH_DEMO

Modes:
- RUN:    Run new investigation (auto-saves)
- LIST:   ALV grid of all saved sessions
- LOAD:   View session details with hierarchy
- EXPORT: Export session to HTML/markdown
```

### 4. AI Plays Text Adventures (NEW)

```
SE38 → ZLLM_00_GAME_AGENT_DEMO

Parameters:
- p_bin:    $ZRAY_{sy-uname}
- p_env:    DEFAULT.env
- p_game:   Select Z-Machine game from SMW0
- p_maxmov: 50 (max moves)
- p_goal:   "Explore and complete the adventure"
```

The AI agent explores text adventure games (Zork, etc.) using:
- **game** tool: send commands, receive responses
- **signal** tool: communicate DONE/STUCK/BORED/NOTE

Watch the AI explore, solve puzzles, and signal when it's done!

### 5. Web-Based Research Terminal (NEW)

**Setup:**

1. Create SICF service at `/sap/bc/zllm_terminal`:
   - Transaction: SICF
   - Handler: `ZCL_LLM_05_HTTP_HANDLER`

2. Create APC application `ZLLM_AGENT`:
   - Transaction: SAPC
   - Application Class: `ZCL_LLM_05_APC`
   - Connection Type: WebSocket

3. Access terminal:
   ```
   http://<host>:<port>/sap/bc/zllm_terminal?sap-client=<client>
   ```

**Usage:**
- Type your question directly in the terminal and press Enter
- Tool calls appear in dim color, final answer in normal color
- Documents are previewed when created/saved
- Session persists for follow-up questions
- On rate limit (429), press Enter to retry

## Session Hierarchy

```
Session (2026-01-05-12-30-45-How_does_Vertex_tax_work)
├── session_id, question, status, timestamps
├── hyper_runs[] (hypervisor iterations)
│   ├── hyper_id, started/ended, verdict, feedback
│   └── executor
│       ├── iterations, answer
│       ├── tool_calls[] (with timing)
│       ├── findings[]
│       └── conclusions[]
├── findings[], conclusions[], key_facts[]
└── final answer
```

## A2A (Agent-to-Agent) Protocol

ZLLM-V2 implements Google's [A2A Protocol](https://github.com/a2aproject/a2a-python) for agent interoperability, enabling external AI agents (Azure Copilot Studio, other MCP clients) to call SAP as an autonomous agent.

### SAP as A2A Server

The endpoint `http://<host>:<port>/sap/bc/zllm_a2a?sap-client=<client>` exposes:

```
/.well-known/agent.json  → Agent card with capabilities
/                        → A2A JSON-RPC endpoint
```

**Agent Card** describes:
- Agent name, description, version
- Supported skills (ABAP research, table queries, source code analysis)
- Input/output schemas

### Calling SAP from External Agents

**From Azure Copilot Studio:**
1. Go to Copilot Studio → Agents → Add an agent
2. Select "Agent2Agent" as external agent type
3. Enter SAP endpoint URL
4. Configure Basic auth with SAP user/password
5. Copilot auto-fetches agent card and creates tools

**From MCP Clients (Claude Code):**

Add to `.mcp.json`:
```json
{
  "mcpServers": {
    "a2a": {
      "command": "uvx",
      "args": ["a2a-mcp-server"]
    }
  }
}
```

Available A2A tools:
| Tool | Description |
|------|-------------|
| `register_agent` | Register an A2A agent by URL |
| `list_agents` | List registered agents |
| `send_message` | Send message to agent (returns task_id) |
| `send_message_stream` | Stream response from agent |
| `get_task_result` | Get result by task_id |
| `cancel_task` | Cancel running task |

**Note:** The `a2a-mcp-server` bridge doesn't support authentication yet. For authenticated SAP endpoints, use the `a4h-abap-adt` MCP server directly or configure a proxy.

### Calling External Agents from SAP

```abap
DATA(lo_client) = zcl_llm_00_a2a_client=>new(
  VALUE #(
    base_url = 'https://mycopilot.azurewebsites.net/a2a'
    " auth_type = 'bearer'
    " token = 'xxx'
  ) ).

DATA(ls_card) = lo_client->get_agent_card( ).
DATA(ls_task) = lo_client->create_task( 'Help me with HR policy' ).
```

## Future Vision

### Hypervisor Architecture
The session tracking lays groundwork for a **hypervisor pattern**:
- Multiple executor runs per investigation
- Appeal mechanism for incomplete answers
- Automatic retry with feedback
- Quality verification loop

### Planned Enhancements
- **Index table** for fast session search
- **Resume investigations** from saved sessions
- **Collaborative sessions** (multi-user)
- **Export to external systems** (GitHub, Confluence)
- **Real ALV capture** from GUI reports

## Ollama Model Compatibility

See [docs/ollama/ollama-model-compatibility.md](docs/ollama/ollama-model-compatibility.md) for details.

### Recommended Models

| Model | Tool Calling | Quality | Notes |
|-------|-------------|---------|-------|
| **qwen3** | Excellent | Best for agents |
| **gpt-oss:20b** | Good | OpenAI open-weight |
| **llama3.1:8b** | Good | Efficient |
| **mistral:7b** | Good | Lightweight |

## Documentation

- [Agent Architecture v2](docs/2026-01-04-agent-architecture-v2.md)
- [Session Tracking Implementation](docs/2026-01-05-session-tracking-implementation.md)
- [Investigation Tools Brainstorm](docs/2026-01-04-investigation-tools-brainstorm.md)
- [Tool Security Design](docs/2026-01-05-tool-security-design.md)
- [Research Agent Plan](docs/2026-01-03-001-abap-research-agent-plan.md)
- [Ollama Compatibility](docs/ollama/ollama-model-compatibility.md)

## Reports

- [Tool Layer Completion](reports/2026-01-02-001-tool-layer-completion.md)
- [Research Agent Implementation](reports/2026-01-03-001-research-agent-implementation.md)
- [Trace & Q-A Persistence](reports/2026-01-03-002-trace-qa-persistence.md)
- [Dictionary Tools Release](reports/2026-01-03-005-dictionary-tools-release.md)
- [Buffer System](reports/2026-01-03-006-buffer-system.md)

## Changelog

### v1.3.0 (2026-01-26)
- **Web-Based Research Terminal** (`$ZLLM_05`)
  - Interactive xterm.js terminal in browser
  - WebSocket streaming of agent tool calls and results
  - Real-time progress with ANSI colors (dim for trace, normal for answers)
  - Session continuity for follow-up questions
  - Rate limit handling with retry mechanism
  - Document preview when agent creates/saves documents
- New classes: `ZCL_LLM_05_HTTP_HANDLER`, `ZCL_LLM_05_APC`, `ZCL_LLM_05_TRACE_WS`

### v1.2.0 (2026-01-09)
- **A2A Protocol**: Google Agent-to-Agent interoperability
  - SAP A2A server endpoint at `/sap/bc/zllm_a2a`
  - Agent card at `/.well-known/agent.json`
  - Azure Copilot Studio integration
  - ABAP A2A client class `ZCL_LLM_00_A2A_CLIENT`
- MCP bridge configuration for `a2a-mcp-server`

### v1.1.0 (2026-01-05)
- **Game Agent**: AI plays Z-Machine text adventures (Zork, etc.)
  - `game` tool for sending commands
  - `signal` tool for DONE/STUCK/BORED/NOTE communication
  - Full transcript tracking
- **Structured planning** with `write_plan` tool (Claude Code best practices)
- Session tracking with hierarchical persistence
- New `run_report` tool for ALV capture
- Demo program with ALV session browser
- Human-readable session IDs
- Markdown rendering for session export
- 8 new tools (game, signal, write_plan, run_report, messages, domains, BAdIs, pricing)

### v1.0.0 (2026-01-03)
- Initial release
- Multi-provider LLM support
- Tool layer with FM/Method/Custom tools
- Research Agent with 12 tools
- Buffer system for large responses
- Trace and Q-A persistence

## License

MIT
