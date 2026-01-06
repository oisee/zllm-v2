# Zork AI Spectator Mode

**Date:** 2026-01-06
**Status:** IMPLEMENTED

---

## Overview

Added AI spectator mode to the Zork WebSocket terminal. Users can watch an AI agent play the text adventure game using the ZLLM framework's executor pattern.

---

## Components

### ZCL_ORK_02_APC (WebSocket Handler)

Refactored from raw JSON/regex parsing to use ZLLM framework properly:

```abap
" Before: Raw JSON parsing with regex
FIND REGEX '"command"\s*:\s*"([^"]+)"' IN lv_response SUBMATCHES lv_cmd.

" After: Uses ZLLM executor pattern
DATA(lo_executor) = zcl_llm_00_executor=>new(
  io_llm      = mo_llm
  io_registry = mo_registry
  io_trace    = mo_trace
).
DATA(ls_result) = lo_executor->run(
  iv_prompt         = lv_prompt
  iv_max_iterations = 1
).
```

#### Features

- **Mode switching**: Play (human) or Watch (AI spectator)
- **Step control**: Single step, Run (continuous), Stop buttons
- **Timeout control**: Adjustable timeout slider (10-120s) for auto-play
- **Timing display**: "Turn N │ Xs │ command" format
- **Env file parameter**: URL `?env=CUSTOM.ENV` for LLM config
- **AI starts paused**: Click Step to begin watching

#### Key Methods

| Method | Description |
|--------|-------------|
| `init_ai_framework` | Creates LLM, registry, game tool, signal tool |
| `run_ai_turn` | Single AI turn with timing |
| `run_ai_steps` | Multiple AI turns (1-50) |
| `build_ai_prompt` | Context-aware prompt for AI |
| `register_session` | Track session with timestamp |
| `unregister_session` | Remove session on close |
| `cleanup_expired_sessions` | Auto-expire stale sessions |
| `get_connection_count` | Count active connections (with cleanup) |

#### Session Tracking

WebSocket connections are tracked with auto-expiry to handle stale connections:

```abap
TYPES: BEGIN OF ty_session,
         session_id TYPE char32,
         started_at TYPE timestampl,
       END OF ty_session.

CONSTANTS c_session_expiry_minutes TYPE i VALUE 30.
```

- **On connect**: Session registered with timestamp
- **On disconnect**: Session unregistered immediately
- **On count**: Expired sessions (>30 min) auto-cleaned
- **Handles**: Browser crashes, network drops, page refreshes without proper close

#### Client-Driven Stepping

Auto-play uses client-driven stepping to avoid APC timeout issues:

```
┌─────────────┐     step(1)      ┌─────────────┐
│   Client    │ ───────────────> │   Server    │
│  (Browser)  │   + set timeout  │ (APC/ABAP)  │
│             │                  │             │
│  waiting... │                  │  run 1 AI   │
│             │                  │    turn     │
│             │ <─────────────── │             │
│  response!  │   turn result    │             │
│  clear tmout│                  │             │
│      │      │     step(1)      │             │
│      └──────│─────────────────>│  (repeat)   │
│             │                  │             │
│  [TIMEOUT]  │                  │             │
│  -> doStop()│  (if no response)│             │
└─────────────┘                  └─────────────┘
```

- Each step is a single request/response cycle
- No server-side loops - avoids ICM/APC timeouts
- Timeout slider (10-120s) - if no response, stops auto-play
- On response: immediately sends next step (no delay)
- Can run indefinitely without disconnection

#### Loop Detection

Prevents AI from getting stuck on commands with empty responses:

```abap
" Check AFTER executing - only trigger if response is empty
IF lv_output IS INITIAL OR strlen( lv_output ) < 5.
  IF mv_repeat_count > c_max_repeats.
    lv_output = '[NO RESPONSE] Try something different...'.
  ENDIF.
ELSE.
  mv_repeat_count = 0.  " Valid response - reset
ENDIF.
```

- Checks response AFTER command executes (not before)
- Only triggers if response is empty/very short
- Combat works: "attack troll" gives varied responses → no loop
- Empty responses: "take axe" when held → triggers loop detection

### ZCL_ORK_02_HTTP (HTML Handler)

Terminal UI with xterm.js and AI controls:

```html
<button onclick="aiStep(1)">Step</button>
<button onclick="aiStep(5)">×5</button>
<button onclick="aiStep(10)">×10</button>
```

#### URL Parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| `env` | `DEFAULT.ENV` | LLM configuration file in bin |
| `sanitize` | `false` | Replace username with `<USER>` in output (for demos) |

### ZCL_LLM_00_AGENT_T_GAME

Added `attach_zmachine()` method to avoid double-run issue:

```abap
METHOD attach_zmachine.
  " Attach to already-initialized Z-Machine without running
  " Fixes issue where get_status() clears output buffer
  mo_zmachine = io_zmachine.
  mv_move_count = 0.
  mv_game_ended = abap_false.
  CLEAR: mv_output_buffer, mt_transcript.
  IF mo_zmachine IS BOUND.
    DATA(ls_status) = mo_zmachine->get_status( ).
    mv_game_ended = xsdbool( ls_status-running = abap_false ).
  ENDIF.
ENDMETHOD.
```

**Why needed**: Z-Machine's `get_status()` clears the output buffer after returning. When switching to AI mode, the original `set_zmachine()` called `run()` again, but the initial game output was already consumed.

---

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Browser (xterm.js)                        │
├─────────────────────────────────────────────────────────────┤
│  [Play] [Watch AI]  │  [Step] [×5] [×10]  │  Turn 5 │ 2.3s  │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  West of House                                               │
│  You are standing in an open field west of a white house... │
│                                                              │
│  [Turn 5] Thought 2.3s → open mailbox                       │
│  Opening the mailbox reveals a leaflet.                     │
│                                                              │
└─────────────────────────────────────────────────────────────┘
                           │
                           │ WebSocket (APC)
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                    ZCL_ORK_02_APC                            │
│                                                              │
│  Mode: play │ watch                                          │
│                                                              │
│  ┌─────────────────┐  ┌─────────────────────────────────┐   │
│  │  Z-Machine      │  │  ZLLM Framework                  │   │
│  │  Interpreter    │  │                                  │   │
│  │                 │  │  ┌───────────────────────────┐   │   │
│  │  ZORK-MINI.Z3   │◄─┼──│ ZCL_LLM_00_AGENT_T_GAME   │   │   │
│  │                 │  │  └───────────────────────────┘   │   │
│  └─────────────────┘  │  ┌───────────────────────────┐   │   │
│                       │  │ ZCL_LLM_00_AGENT_T_SIGNAL │   │   │
│                       │  └───────────────────────────┘   │   │
│                       │  ┌───────────────────────────┐   │   │
│                       │  │ ZCL_LLM_00_EXECUTOR       │   │   │
│                       │  └───────────────────────────┘   │   │
│                       └─────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

---

## Usage

### Access Terminal

```
http://<host>/sap/bc/zork

# With custom env file
http://<host>/sap/bc/zork?env=CLAUDE.ENV

# With username sanitization (for demos/recordings)
http://<host>/sap/bc/zork?sanitize=1
```

### Play Mode (Default)

1. Type commands directly: `look`, `go north`, `take lamp`
2. Press Enter to send

### Watch AI Mode

1. Click **[Watch AI]** button
2. AI initializes (shows LLM config)
3. Click **[Step]** for single turn
4. Click **[×5]** or **[×10]** for multiple turns
5. Watch AI explore and play

### Configure LLM

Create env file in `$ZRAY_<username>` bin:

```env
API_URL=https://api.anthropic.com/v1/messages
API_KEY=sk-ant-...
API_MODEL=claude-sonnet-4-20250514
MODEL_TYPE=CLAUDE
```

---

## WebSocket Messages

### Client → Server

```json
{"cmd": "mode", "value": "watch"}
{"cmd": "step", "value": "5"}
{"cmd": "env", "value": "CUSTOM.ENV"}
{"cmd": "pause", "value": ""}
{"cmd": "resume", "value": ""}
```

### Server → Client

```json
{"type": "mode", "data": "watch"}
{"type": "turn", "data": "5,2.3,open mailbox"}
{"type": "paused", "data": "true"}
{"type": "gameover", "data": "true"}
```

---

## Related

- [Game Agent Demo](../README.md#ai-plays-text-adventures)
- [Agent Architecture v2](2026-01-04-agent-architecture-v2.md)
- [ZCL_LLM_00_AGENT_T_GAME](../src/)

---

*AI spectator mode - watch Claude play Zork on SAP HANA*
