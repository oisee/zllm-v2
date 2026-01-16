#!/usr/bin/env python3
"""Test Ollama tool calling capability"""

import json
import requests

OLLAMA_URL = "http://192.168.8.107:11434/api/chat"

# Test models
MODELS = [
    "gpt-oss:20b",
    "llama3.1:8b",
    "devstral-small-2",
    "mistral:7b",
]

# Simple tool definition
TOOLS = [
    {
        "type": "function",
        "function": {
            "name": "get_weather",
            "description": "Get the current weather in a location",
            "parameters": {
                "type": "object",
                "properties": {
                    "location": {
                        "type": "string",
                        "description": "The city name"
                    }
                },
                "required": ["location"]
            }
        }
    }
]

def test_model(model: str):
    print(f"\n{'='*60}")
    print(f"Testing: {model}")
    print('='*60)

    payload = {
        "model": model,
        "messages": [
            {"role": "user", "content": "What's the weather in Berlin?"}
        ],
        "tools": TOOLS,
        "stream": False
    }

    try:
        resp = requests.post(OLLAMA_URL, json=payload, timeout=60)
        resp.raise_for_status()
        data = resp.json()

        message = data.get("message", {})
        content = message.get("content", "")
        tool_calls = message.get("tool_calls", [])

        print(f"Content: {content[:200]}..." if len(content) > 200 else f"Content: {content}")
        print(f"Tool calls: {json.dumps(tool_calls, indent=2) if tool_calls else 'NONE'}")

        if tool_calls:
            print("✅ TOOL CALLING WORKS!")
            return True
        else:
            print("❌ No tool calls - model responded with text only")
            return False

    except requests.exceptions.ConnectionError:
        print(f"❌ Cannot connect to Ollama at {OLLAMA_URL}")
        return False
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

if __name__ == "__main__":
    print("Ollama Tool Calling Test")
    print("=" * 60)

    results = {}
    for model in MODELS:
        results[model] = test_model(model)

    print("\n" + "=" * 60)
    print("SUMMARY")
    print("=" * 60)
    for model, success in results.items():
        status = "✅" if success else "❌"
        print(f"{status} {model}")
