#!/usr/bin/env python3
"""Check raw Ollama response format"""

import json
import requests

OLLAMA_URL = "http://192.168.8.107:11434/api/chat"

TOOLS = [{
    "type": "function",
    "function": {
        "name": "get_weather",
        "description": "Get weather",
        "parameters": {"type": "object", "properties": {"location": {"type": "string"}}}
    }
}]

payload = {
    "model": "gpt-oss:20b",
    "messages": [{"role": "user", "content": "What's the weather in Berlin?"}],
    "tools": TOOLS,
    "stream": False
}

resp = requests.post(OLLAMA_URL, json=payload, timeout=120)
data = resp.json()

print("Full response:")
print(json.dumps(data, indent=2))
