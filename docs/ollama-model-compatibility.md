# Ollama Model Compatibility for ZLLM Research Agent

**Last Updated:** 2026-01-03

## Summary

The ZLLM Research Agent requires models that support:
1. **Tool/Function Calling** - via Ollama's native tool API
2. **Multi-turn Conversations** - maintaining context after tool results
3. **Final Answer Generation** - synthesizing findings into coherent response

## Model Compatibility Matrix

| Model | Tool Calling | Multi-turn | Final Answer | Recommended |
|-------|-------------|------------|--------------|-------------|
| **qwen3** | ✅ | ✅ | ✅ Excellent | ⭐⭐⭐ **Best** |
| **gpt-oss:20b** | ✅ | ✅ | ✅ Good | ⭐⭐⭐ |
| **llama3.1:8b** | ✅ | ✅ | ✅ Good | ⭐⭐⭐ |
| **llama3.1:70b** | ✅ | ✅ | ✅ Excellent | ⭐⭐⭐ (needs resources) |
| **mistral:7b** | ✅ | ✅ | ✅ Good | ⭐⭐ |
| **devstral-small-2** | ✅ | ⚠️ | ❌ Empty | ⭐ (coding only) |
| **nemotron-3-nano** | ✅ | ⚠️ | ❌ Empty | ⭐ (findings work) |

## Recommended Models

### Tier 1: Full Agent Support
Best for research agent workflows with complete tool chains:

```bash
ollama pull qwen3
ollama pull gpt-oss:20b
ollama pull llama3.1:8b
```

### Tier 2: Good Support
Work well but may need more iterations:

```bash
ollama pull mistral:7b
ollama pull mixtral:8x7b
```

### Tier 3: Limited Support
Tool calling works but final synthesis fails:

```bash
# These call tools correctly but return empty final answers
# Use for simple single-tool tasks only
ollama pull devstral-small-2
ollama pull nemotron-3-nano
```

## Configuration Examples

### Best: Qwen3
```env
API_URL=http://localhost:11434/
API_KEY=ollama
API_MODEL=qwen3
MODEL_TYPE=GPT
```

### Alternative: GPT-OSS
```env
API_URL=http://localhost:11434/
API_KEY=ollama
API_MODEL=gpt-oss:20b
MODEL_TYPE=GPT
```

### Lightweight: Llama 3.1
```env
API_URL=http://localhost:11434/
API_KEY=ollama
API_MODEL=llama3.1:8b
MODEL_TYPE=GPT
```

## Known Issues

### Empty Final Answers
Some models (devstral, nemotron) return empty `content` after tool results:
```json
{"choices":[{"message":{"content":""},"finish_reason":"stop"}]}
```

**Workaround:** These models still populate findings correctly. For simple investigations, findings may be sufficient.

### Response Format Variations
Ollama returns two different formats depending on the model:

1. **Native Ollama Format** (e.g., older models):
   ```json
   {"message":{"role":"assistant","content":"...","tool_calls":[...]}}
   ```

2. **OpenAI-Compatible Format** (e.g., gpt-oss, qwen):
   ```json
   {"choices":[{"message":{"role":"assistant","content":"..."},"finish_reason":"stop"}]}
   ```

The ZLLM executor handles both formats automatically.

## Testing a Model

Quick test to verify tool calling works:

```python
import requests
import json

TOOLS = [{
    "type": "function",
    "function": {
        "name": "test_tool",
        "description": "Test tool",
        "parameters": {"type": "object", "properties": {}}
    }
}]

resp = requests.post("http://localhost:11434/api/chat", json={
    "model": "YOUR_MODEL_HERE",
    "messages": [{"role": "user", "content": "Call the test tool"}],
    "tools": TOOLS,
    "stream": False
})

data = resp.json()
tool_calls = data.get("message", {}).get("tool_calls", [])
if not tool_calls:
    # Check OpenAI format
    choices = data.get("choices", [])
    if choices:
        tool_calls = choices[0].get("message", {}).get("tool_calls", [])

print("Tool calls:", tool_calls)
print("✅ Works!" if tool_calls else "❌ No tool calls")
```

## Hardware Requirements

| Model | VRAM | RAM | Notes |
|-------|------|-----|-------|
| qwen3:8b | 8GB | 16GB | Good balance |
| gpt-oss:20b | 16GB | 24GB | Best quality/size |
| llama3.1:8b | 8GB | 16GB | Efficient |
| llama3.1:70b | 48GB | 64GB | Best quality |

## References

- [Ollama Tool Calling Docs](https://docs.ollama.com/capabilities/tool-calling)
- [Ollama Models with Tools](https://ollama.com/search?c=tools)
- [Ollama Blog: Tool Support](https://ollama.com/blog/tool-support)
