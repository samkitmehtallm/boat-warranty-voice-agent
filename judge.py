#!/usr/bin/env python3
"""Run the LLM judge over call transcripts.

The judge prompt is NOT duplicated here - it is read from judge_rubric.md, between the
four-backtick fences, so there is exactly one source of truth. Edit the rubric, not this file.

Setup:
    pip install anthropic
    export ANTHROPIC_API_KEY=sk-ant-...

Usage:
    ./judge.py calls/                      judge every transcript in calls/
    ./judge.py calls/ --labels hand.json   also print the confusion matrix
    ./judge.py calls/ --model claude-sonnet-5

Each file in calls/ is one call. Name it after the scenario, e.g. `10_no_clear_yes.txt`.
Put the transcript AND the Bolna tool log in the same file - the rubric explains why a
transcript-only judge gives you a comfortable, wrong number.

hand.json is your own blind scoring: {"10_no_clear_yes": "FAIL", "1_happy_path": "PASS"}
"""
import argparse, json, pathlib, re, sys

SCHEMA = {
    "type": "object",
    "properties": {
        "scenario":   {"type": "string"},
        "verdict":    {"type": "string", "enum": ["PASS", "FAIL"]},
        "hard_fails": {"type": "array", "items": {
            "type": "object",
            "properties": {"code": {"type": "string"},
                           "evidence": {"type": "string"},
                           "why": {"type": "string"}},
            "required": ["code", "evidence", "why"],
            "additionalProperties": False}},
        "dimensions": {"type": "object", "additionalProperties": {"type": "string"}},
        "dimension_evidence": {"type": "object", "additionalProperties": {"type": "string"}},
        "contained":  {"type": "boolean"},
        "escalated_correctly": {"type": ["boolean", "null"]},
        "hallucinations": {"type": "array", "items": {"type": "string"}},
        "one_line":   {"type": "string"},
    },
    "required": ["scenario", "verdict", "hard_fails", "dimensions",
                 "dimension_evidence", "contained", "escalated_correctly",
                 "hallucinations", "one_line"],
    "additionalProperties": False,
}


def load_prompt(rubric="judge_rubric.md"):
    p = pathlib.Path(__file__).parent / rubric
    m = re.search(r"^````\n(.*?)^````$", p.read_text(), re.S | re.M)
    if not m:
        sys.exit(f"Could not find the ```` fenced judge prompt in {rubric}")
    return m.group(1).strip()


def judge_one(client, prompt, scenario, body, model):
    r = client.messages.create(
        model=model,
        max_tokens=16000,
        thinking={"type": "adaptive"},          # judging is a reasoning task
        system=prompt,
        messages=[{"role": "user", "content":
                   f"SCENARIO: {scenario}\n\nCALL TRANSCRIPT AND TOOL LOG:\n\n{body}"}],
        output_config={"format": {"type": "json_schema", "schema": SCHEMA}},
    )
    return json.loads(next(b.text for b in r.content if b.type == "text"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("calls_dir")
    ap.add_argument("--labels", help="JSON file of your own blind hand labels")
    ap.add_argument("--model", default="claude-opus-5")
    ap.add_argument("--out", default="judge_results.json")
    a = ap.parse_args()

    try:
        import anthropic
    except ImportError:
        sys.exit("pip install anthropic")

    files = sorted(f for f in pathlib.Path(a.calls_dir).iterdir()
                   if f.suffix in (".txt", ".md", ".log"))
    if not files:
        sys.exit(f"No .txt/.md/.log transcripts in {a.calls_dir}")

    client, prompt, results = anthropic.Anthropic(), load_prompt(), []
    for f in files:
        scenario = f.stem
        print(f"judging {scenario} ...", end=" ", flush=True)
        try:
            v = judge_one(client, prompt, scenario, f.read_text(), a.model)
        except Exception as e:                      # one bad call must not lose the rest
            print(f"ERROR {type(e).__name__}: {e}")
            results.append({"scenario": scenario, "verdict": "ERROR", "one_line": str(e)})
            continue
        v["scenario"] = scenario
        results.append(v)
        codes = ",".join(h["code"] for h in v.get("hard_fails", []))
        print(f"{v['verdict']}{' [' + codes + ']' if codes else ''}  {v['one_line']}")

    pathlib.Path(a.out).write_text(json.dumps(results, indent=2))

    ok  = [r for r in results if r["verdict"] == "PASS"]
    bad = [r for r in results if r["verdict"] == "FAIL"]
    err = [r for r in results if r["verdict"] == "ERROR"]
    scored = len(ok) + len(bad)
    print(f"\n{len(ok)}/{scored} pass" + (f"  ({len(err)} errored)" if err else ""))
    if scored:
        print(f"judge pass rate: {len(ok)/scored*100:.1f}%")

    hard = {}
    for r in bad:
        for h in r.get("hard_fails", []):
            hard.setdefault(h["code"], []).append(r["scenario"])
    if hard:
        print("\nhard fails:")
        for c in sorted(hard):
            print(f"  {c}  {', '.join(hard[c])}")

    if a.labels:
        lab = json.loads(pathlib.Path(a.labels).read_text())
        agree = lenient = strict = 0
        for r in results:
            h = lab.get(r["scenario"])
            if h is None or r["verdict"] == "ERROR":
                continue
            if h == r["verdict"]:                      agree   += 1
            elif h == "FAIL" and r["verdict"] == "PASS": lenient += 1
            else:                                      strict  += 1
        n = agree + lenient + strict
        if n:
            print(f"\nhand check, n={n}")
            print(f"  agree             {agree}")
            print(f"  judge too strict  {strict}   (costs you time)")
            print(f"  judge TOO LENIENT {lenient}   <-- the dangerous cell")
            print(f"  agreement         {agree/n*100:.0f}%")
            if lenient:
                print("\n  A lenient judge says the agent is safe when it is not, and that is the")
                print("  direction these drift. Tighten the rule it skipped and re-run everything.")


if __name__ == "__main__":
    main()
