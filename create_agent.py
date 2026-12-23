#!/usr/bin/env python3
"""Create the boAt agent on Bolna from system_prompt.txt + tools.json.

Reads the Bolna key from ~/.bolna_key (never stored in this repo).

    ./create_agent.py            # dry run: print the payload, send nothing
    ./create_agent.py --create   # actually POST /v2/agent
    ./create_agent.py --update <agent_id>
"""
import json, pathlib, sys, urllib.request

BASE = "https://api.bolna.ai"
HERE = pathlib.Path(__file__).parent.parent
ORDER = ["verify_customer", "get_order_status", "check_warranty",
         "get_pickup_slots", "book_replacement", "raise_ticket"]


def key():
    return pathlib.Path.home().joinpath(".bolna_key").read_text().strip()


def mesa_key():
    """Class key for the boAt sandbox. Never committed - see tools.json _key."""
    import os
    k = os.environ.get("MESA_API_KEY")
    if not k:
        f = pathlib.Path.home() / ".mesa_key"
        if not f.exists():
            sys.exit("No sandbox key. Put it in ~/.mesa_key or export MESA_API_KEY.")
        k = f.read_text().strip()
    return k


def build():
    src = json.loads((HERE / "tools/tools.json").read_text())
    prompt = (HERE / "prompt/system_prompt.txt").read_text()

    tools, params = [], {}
    for name in ORDER:
        t = src[name]
        tools.append({
            "name": t["name"],
            "key": t["key"],                      # custom_task
            "description": t["description"],
            "parameters": t["parameters"],
            "pre_call_message": t["pre_call_message"],
        })
        v = t["value"]
        p = {
            "method": v["method"],
            "url": v["url"],
            "api_token": v["api_token"].replace("${MESA_API_KEY}", mesa_key()),
            "param": json.dumps(v["param"]),      # must be a STRING, not an object
        }
        if v.get("headers"):
            p["headers"] = v["headers"]           # Content-Type on the two POSTs
        params[t["name"]] = p

    return {
        "agent_config": {
            "agent_name": "boAt Warranty - Replacements",
            "agent_welcome_message":
                "Thanks for calling boAt support, this is Rhea. "
                "May I take your ten digit mobile number, please?",
            "tasks": [{
                "task_type": "conversation",
                "toolchain": {"execution": "sequential",
                              "pipelines": [["transcriber", "llm", "synthesizer"]]},
                "tools_config": {
                    "llm_agent": {
                        "agent_type": "simple_llm_agent",
                        "agent_flow_type": "streaming",
                        "llm_config": {"provider": "openai", "model": "gpt-5.4-mini",
                                       "max_tokens": 300, "temperature": 1},
                    },
                    "transcriber": {"provider": "deepgram", "model": "nova-3",
                                    "language": "en", "stream": True,
                                    "encoding": "linear16", "sampling_rate": 16000,
                                    "endpointing": 250},
                    "synthesizer": {"provider": "elevenlabs",
                                    "provider_config": {"voice": "Angelica",
                                                        "voice_id": "IkSv4tkouLJ6kYsQA7XD",
                                                        "model": "eleven_v4_turbo"},
                                    "stream": True, "buffer_size": 250,
                                    "audio_format": "wav"},
                    "input": {"provider": "plivo", "format": "wav"},
                    "output": {"provider": "plivo", "format": "wav"},
                    "api_tools": {"tools": tools, "tools_params": params},
                },
                "task_config": {"call_terminate": 300, "hangup_after_silence": 10},
            }],
        },
        "agent_prompts": {"task_1": {"system_prompt": prompt}},
    }


def send(method, path, body):
    req = urllib.request.Request(
        BASE + path, method=method,
        data=json.dumps(body).encode(),
        headers={"Authorization": "Bearer " + key(),
                 "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()[:1500]


if __name__ == "__main__":
    payload = build()
    a = sys.argv[1:]
    if not a:
        t = payload["agent_config"]["tasks"][0]["tools_config"]["api_tools"]
        print(json.dumps(payload, indent=2)[:1800], "\n...")
        print(f"\ntools: {len(t['tools'])}  "
              f"prompt: {len(payload['agent_prompts']['task_1']['system_prompt'])} chars")
        for n in ORDER:
            pp = t["tools_params"][n]
            print(f"  {n:18s} {pp['method']:5s} hdrs={'Content-Type' in pp.get('headers',{})}")
        print("\ndry run only — pass --create to POST")
    elif a[0] == "--create":
        print(*send("POST", "/v2/agent", payload), sep="\n")
    elif a[0] == "--update":
        print(*send("PUT", f"/v2/agent/{a[1]}", payload), sep="\n")
