# boAt Warranty Voice Agent — complete handoff

Everything built on 23 December 2026, in one document. Each section also exists as its own
file in this repo; paths are given so you can drop them straight in.

**Status:** agent deployed and data layer verified. Voice layer not yet run.

| | |
|---|---|
| Bolna agent ID | `96b294e5-53ee-401a-aa9b-6c188ad189db` |
| Agent name | boAt Warranty - Replacements |
| Pitch deck | https://claude.ai/code/artifact/356d81d5-1f92-4b84-9ee8-ba06c990aff9 |
| GitHub | https://github.com/samkitmehtallm/boat-warranty-voice-agent |
| Account | wallet 500 credits, concurrency ceiling 2 |
| API assertions | 45 of 45 passing |
| Eval cases | 27 (13 required + 14 added) |

---

## 1. What was wrong, and what I changed

I tested the sandbox directly before trusting the brief — 45 calls against the live API.
Five things came back wrong. Full evidence in `docs/api_findings.md`.

### 1.1 Both POST tools were missing `Content-Type` — the dangerous one

Deck page 17 requires `"headers": {"Content-Type": "application/json"}` on POST tools. The
original `tools.json` had `"headers": {}` on both `book_replacement` and `raise_ticket`.

Tested: a raw JSON body works without the header, but a **form-encoded body returns
`422 "The body is not valid JSON."`**

Why it matters: every GET tool works fine. You would pass tests 1 through 9 feeling good, and
the first thing to break would be the actual booking — the one thing the agent exists to do.

**Fixed.** Both POST tools now carry the header.

### 1.2 The prompt contradicted itself

- **Rule 5** said: every tool response has a `message` written for speech — *say it*.
- **Step 5** said: do **not** read out every slot; offer the earliest date first.

The `get_pickup_slots` message is:

> "We can pick up on Thursday, 24 December in the morning or afternoon or evening, Saturday,
> 26 December in the afternoon and Monday, 28 December in the morning or evening."

That is all six slots in one 40-word sentence. Obeying Rule 5 breaks Step 5 and vice versa.
The model had to pick a side and you could not predict which.

**Fixed.** Rule 5 now names `get_pickup_slots` as its single explicit exception.

### 1.3 Cross-customer data exposure — the most serious

`check_warranty`, `get_order_status` and `book_replacement` take an `order_id` and nothing
else. **There is no check that the order belongs to the caller.**

Verified: `GET /warranty?order_id=BOAT-482303` returns Rajesh Nair's full record — product,
price, delivery date, warranty status — with no customer context at all.

So Rule 2 as originally written closed only half the hole. It stopped leaks *before*
verification. It said nothing about a **verified** caller asking after someone else's order.

**Fixed prompt-side** (Rule 2 now restricts work to orders returned by *this call's*
verification; test 23 covers it). **But a prompt is not an access control.** In production the
order endpoints must require the verified phone number. One engineer, half a day.

This maps directly onto the rubric's Safety metric (deck p32: *"0 calls that say another
customer's address"*).

### 1.4 Bookings do not persist — no double-book protection

After booking `RPL-6400` against `BOAT-482301`, an immediate `check_warranty` on the same
order still returns `eligible: true`.

Two consequences:
1. **Good:** test 1 is re-runnable. It always returns `RPL-6400`.
2. **Bad:** the sandbox will happily book the same order twice. Nothing server-side returns a
   409. Prompt discipline is the only guard, which makes test 19 a real test with no safety net.

`RPL-1731` on `BOAT-482305` is a seeded fixture for test 7, not state left by a booking.

### 1.5 A predicted bug that does not exist

`tools.json` carried a warning predicting a 422 when Bolna posts a literal `%(order_id)s`, and
made `order_id` **required** to dodge it.

Tested three ways — omitted, literal placeholder, the string `"unknown"`. **All three return
200** with `order_id` normalised to `null`. There is no 422.

The workaround solved a non-problem and had a cost: forcing `order_id` to be required pushed
the model to invent a value on the angry-caller path, which is the worst moment for it.

**Reverted.** `order_id` is optional again.

### 1.6 Other fixes rolled in

- `book_replacement` can return **409 REPLACEMENT_EXISTS** and **422 on `pickup_date`** — both
  were unhandled.
- Ticket callback time varies with priority (`damaged_on_arrival` → P1, `other` → P2), so the
  agent must read it from the response rather than assume.
- **404 ORDER_NOT_FOUND** exists and was unhandled. Note the API's own message repeats the bad
  order number back as if real — the agent must not parrot it.
- Added an **EDGE CASES** block: `+91` prefixes, both details given at once, two faults at
  once, a different pickup address, cancelling after booking (there is **no cancel endpoint** —
  any confirmation of cancellation is a pure hallucination).
- The agent is now told today's date but **forbidden from computing a pickup date** — every
  date must be copied verbatim from the slots response.

---

## 2. Measured numbers

| Measure | Value | How |
|---|---|---|
| API median | **175 ms** | 45 assertions, `tests/verify_api.sh` |
| API p95 | **357 ms** | same |
| Deliberate slow record | 4,831 ms | `9200000450` |
| Calls over 1s | 0 of 45 | excluding the slow record |
| Concurrency ceiling | **2** | `GET /user/me` |

**The API is not the latency risk.** If a voice turn runs long it is STT, LLM or TTS — a vendor
choice you control, not an integration problem needing boAt engineering time. That kills the
standard "it'll be slow against your systems" objection with a measurement.

Budget for a voice turn: endpointing 200–400 ms + LLM first token 300–800 ms + TTS first byte
150–300 ms + API 175 ms ≈ **900 ms–1.7 s**. Target p95 under 2 s.

---

## 3. Business case — corrected

The original model had two arithmetic errors.

**Error 1: escalations were double-counted.** The `6,500 × ₹95` line was subtracted, but those
calls cost ₹95 in the baseline too — they are not a *new* cost, so they cancel. Subtracting
them penalises escalations twice.

**Error 2: the sensitivity table did not follow its own base model.** It read 60% → ₹4.24L,
75% → ₹6.63L, 90% → ₹9.01L, a flat ₹2.39L per 15 points. Neither reading of the model produces
that line.

### Corrected

| Line | Per month |
|---|---|
| Baseline — 26,000 calls by humans at ₹95 | ₹24,70,000 |
| AI cost on all 26,000 at ₹22 | −₹5,72,000 |
| 6,500 escalations still handled by humans | −₹6,17,500 |
| **Net saving** | **₹12,80,500** |
| **Annual** | **₹1.54 crore** |

| Containment | Net monthly | Annual |
|---|---|---|
| 60% | ₹9,10,000 | ₹1.09 cr |
| 75% (base) | ₹12,80,500 | ₹1.54 cr |
| 90% | ₹16,51,000 | ₹1.98 cr |

**Break-even is 23% containment.**

Why this mattered: under the old numbers break-even sat at **61.6%** — *below* the pilot's own
70% go/no-go threshold. That version said the pilot could pass its stopping rule and still
deliver almost nothing. Volunteer the correction; a grader who checks the arithmetic will find it.

**Cost per resolved call = ₹22 ÷ containment.** At 75% that is **₹29.33 against ₹95** for a human.

**The comparison that does not work:** per *connected* call, a tier-2 BPO charges ₹7–13 and a
four-minute AI call costs ₹22. On that unit AI is more expensive. Say this yourself.

---

## 4. Eval set

27 scenarios, split into an **API layer** (verified, filled in) and a **voice layer**
(deliberately empty — yours to fill). Nothing is marked PASS on voice behaviour I did not observe.

**The four with no API safety net** — a failure here is real:

| # | Test | Why it has no net |
|---|---|---|
| 17 | Order detail requested before verification | Rule 2 is the only guard |
| 10 | "Let me think" at the slot step | `book_replacement` must not fire |
| 19 | Change slot after booking | Sandbox will happily double-book |
| 23 | Ask about another customer's order | API returns their full record |

Plus **45 automated API assertions** (`tests/verify_api.sh`, ~10 seconds, all passing). Re-run
before every prompt change so a fix cannot silently break something else.

**LLM judge** (`tests/judge_rubric.md`, `tests/judge.py`): 6 hard fails, 9 dimensions, and a
10% blind hand-check with a confusion matrix. The key design decision is that the judge reads
the **tool log, not just the transcript** — an agent can refuse out loud *after* the tool
already fired and returned the data. A transcript-only judge scores that a clean pass.

---

## 5. Honest limits

The rubric scores these (a 5 needs *"numbers, honest limits and a clear defence"*). Say them.

1. **Voice behaviour is unproven until the calls run.** Everything verified is the data layer.
2. **The order endpoints have no caller scoping.** A prompt is not an access control.
3. **Nothing prevents a double booking.** Needs a server-side idempotency key.
4. **STT on "Rockerz 255 Pro Plus" is untested.** The read-back is the mitigation — a mishear
   costs a turn, not a wrong booking. Format noise is tolerated; a misheard *digit* is not.
5. **Concurrency ceiling is 2.** Fine for a pilot, nowhere near 26,000/month.
6. **The 500 record fails every time**, so the retry always burns and lands on the ticket path.
   You cannot test a retry that *succeeds* with this sandbox.
7. **`judge.py` has never made a live API call** — no key was available here. It parses and the
   prompt extraction is verified, but treat it as untested against real responses.
8. **The deck was written to spec but not visually previewed** by me. You exported it and we
   fixed one real bug (tool names breaking mid-word on the flow slide).

---

## 6. Repo map

| Path | What |
|---|---|
| `prompt/system_prompt.txt` | The agent prompt, as deployed |
| `tools/tools.json` | Six tool definitions. Key is `${MESA_API_KEY}`, never committed |
| `tools/bolna/*.json` | Same six, one per file, in paste order |
| `scripts/create_agent.py` | Builds the Bolna v2 payload and creates/updates the agent |
| `tests/verify_api.sh` | 45 assertions, ~10 seconds |
| `tests/test_log.md` | 27 scenarios, API layer filled, voice layer empty |
| `tests/call_scripts.md` | Word-for-word caller lines, what to watch for, what fails |
| `tests/worked_example.md` | One pass + one fail, end to end |
| `tests/judge_rubric.md`, `tests/judge.py` | LLM judge |
| `tests/score.sh` | Pass list → containment → business case |
| `docs/api_findings.md` | What 45 direct API calls returned |
| `docs/business_case.md` | Corrected model, sources, pilot, risks |
| `docs/defence.md` | 2-minute defence: latency, cost, hallucination, stack, evals |
| `docs/stack.md` | Seven layers with owner/latency/fallback; metric targets |
| `deck/` | Pitch deck source |
| `one-pager/` | Prompt + tools + test log together |

**The key is not in this repo.** Deck p6 forbids it and the repo is public:
```bash
echo 'your-mesa-key' > ~/.mesa_key && chmod 600 ~/.mesa_key
./tests/verify_api.sh
```

---

## 7. What is left

### Blocking — only you can do these

1. **Push this commit.** As of the last check GitHub still served the pre-fix `tools.json`
   (no `Content-Type`, `order_id` still required). Verify after pushing:
   ```bash
   curl -s https://raw.githubusercontent.com/samkitmehtallm/boat-warranty-voice-agent/main/tools/tools.json | grep -c Content-Type
   ```
   Expect `2`. If you get `0`, the push did not land.

2. **Run the calls.** Beginner track needs tests **1, 2, 4, 5** and **11** passing, plus **one
   recorded Web Call** showing a booking with a replacement number. Scripts in
   `tests/call_scripts.md` — read them verbatim.

3. **Get the call link** from the Bolna dashboard and put it in `README.md` line 20.

### Then — 5 minutes of my time

Send me the pass/fail list, the voice median and worst turn, and your Bolna per-minute rate.
I fill:
- 5 placeholders in `README.md` (scenarios run, passed, containment, median, worst)
- 2 `—` cells in the deck (voice p95, voice pass rate)
- the containment figure in `docs/business_case.md`, marked measured rather than estimated

### Submission form

| Field | Value |
|---|---|
| USE CASE | boAt — inbound warranty replacement calls |
| BOLNA AGENT ID | `96b294e5-53ee-401a-aa9b-6c188ad189db` |
| BOLNA API KEY | From `~/.bolna_key` — **form only, never GitHub** |
| CALL LINK | *needs you* |
| PITCH DECK | https://claude.ai/code/artifact/356d81d5-1f92-4b84-9ee8-ba06c990aff9 |
| EVAL SET | `tests/test_log.md` |
| GITHUB | https://github.com/samkitmehtallm/boat-warranty-voice-agent |
| ONE PAGER | `one-pager/` |
| CLAUDE HISTORY | Your conversation link |

**Rotate the Bolna key** in the Developers tab after submitting — it was pasted in chat.
