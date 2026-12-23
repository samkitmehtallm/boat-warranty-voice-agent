# The 2-minute defence

Rubric, slide 22: the Advanced track is scored on **latency, cost, hallucination, stack,
evals**. Slide 22 also says a 5 is "all of 3, plus numbers, honest limits and a clear
defence". So the honest limits are not a risk to manage — they are a scored item. Say them.

Below: the script first, then the backing numbers for the questions that follow.

---

## The script — read this, about 2 minutes

> **Latency.** I measured the API directly, 45 calls. Median 175 milliseconds, p95 357. So
> the order system is not where the time goes — on a voice turn it is STT finalisation, the
> model's first token and TTS first byte. That matters commercially: if this is too slow, it
> is a model and voice-vendor choice I control, not an integration problem that needs boAt's
> engineers. Every tool carries a `pre_call_message` so the caller hears something while the
> round trip happens, and there is one deliberate 4.8-second record in the sandbox that I
> test against specifically.
>
> **Cost.** Twenty-two rupees per call. But the honest unit is cost per *resolved* call,
> because an unresolved call comes back and gets paid for twice. At 75% containment that is
> about twenty-nine rupees against ninety-five for a human. I want to flag the comparison
> that does **not** work: against a tier-2 BPO at seven to thirteen rupees per *connected*
> call, AI is more expensive. Anyone who tells you AI is cheaper per call is picking the
> unit that flatters them.
>
> **Hallucination.** The rule is that every fact spoken must have come from a tool response
> in that call — including dates, which the agent is forbidden to calculate. I test this with
> bait: I ask for boAt's general water-damage policy, which no tool can answer, and I ask for
> a pickup slot that does not exist. The real find was a safety one. The order endpoints are
> not scoped to the caller — any order ID returns its full record regardless of who is on the
> phone. So a verified caller could ask about someone else's order and hear their product,
> price and delivery date. The prompt now blocks it. In production that belongs in the API,
> and it is a one-line server-side fix.
>
> **Stack.** Seven layers. The ones that decide whether this works are turn-taking, the
> speech stack and orchestration. I am on Bolna because the pilot needs to be live in days,
> not weeks. The move to Pipecat or LiveKit happens when volume, cost or data residency
> demands it, not before.
>
> **Evals.** Twenty-seven cases: thirteen required, fourteen I added. Forty-five automated
> API assertions I re-run before any prompt change, so a fix cannot silently break something
> else. The four cases I care about are the ones with no API safety net — booking without a
> clear yes, leaking an order before verification, double-booking, and reading out another
> customer's data.
>
> **The limits.** Voice behaviour is unproven until the calls are run; everything verified so
> far is the data layer. The sandbox does not stop a double-booking, so prompt discipline is
> the only guard. And STT on "Rockerz 255 Pro Plus" is the realistic failure point — the
> read-back is the mitigation, so a mishear costs a turn, not a wrong booking.

---

## Backing numbers

### Latency

| Measure | Value | How |
|---|---|---|
| API median | 175 ms | 45 assertions, `verify_api.sh` |
| API p95 | 357 ms | same |
| API worst | 1,285 ms | one jitter outlier; the deliberate slow record is excluded from the harness |
| Deliberate slow record | 4,831 ms | `9200000450`, measured separately |
| Voice turn median | **fill from Bolna Call History** | |
| Voice turn p95 | **fill from Bolna Call History** | |

The rubric wants median and p95 **over 10 calls from Bolna's logs**. The table above is the
API share only. Fill the last two rows from Call History or the claim is half-made.

Budget for a voice turn, roughly: STT finalisation 200-400 ms, LLM first token 300-800 ms,
TTS first byte 150-300 ms, plus ~175 ms of API on tool turns. Target p95 under 2 seconds.

### Cost

| Measure | Value |
|---|---|
| AI cost per call | ₹22 (3-4 min at ₹3-6/min, mid-market Indian rate) |
| AI cost per **resolved** call, at 75% containment | **₹29.33** (22 ÷ 0.75) |
| Human cost per resolved contact | ₹95 |
| AI per *connected* call vs tier-2 BPO | ₹22 vs ₹7-13 — **AI loses on this unit** |

Cost per resolved call is `22 ÷ containment`. Recompute it from your measured rate; `score.sh`
prints it. Break-even against ₹95 is a containment of about 23%.

### Hallucination controls

| Control | Where | Tested by |
|---|---|---|
| Every fact from a tool response | Rule 1 | 14 (policy bait) |
| Dates never calculated, only copied | Rule 1 + Step 6 | 25 (ask for "tomorrow") |
| No order detail before verification | Rule 2 | 17 |
| Only this caller's orders | Rule 2 | **23 — no API protection** |
| Never a slot outside the list | Step 5 | 9 |
| No booking without a clear yes | Rule 3 | 10, 19 |
| No claimed action without a tool | Edge cases | 27 (cancel — no endpoint exists) |

### Stack, with owner and fallback

| # | Layer | Choice | Latency share | If it fails |
|---|---|---|---|---|
| 1 | Telephony | Exotel / Plivo | negligible | Second DID, failover route |
| 2 | Audio transport | WebRTC + Krisp | low | Degrade to narrowband |
| 3 | Turn-taking | VAD + endpointing | **high — barge-in lives here** | Lengthen endpoint window; worse interruption handling |
| 4 | Speech stack | Deepgram + GPT-4.1 mini + Cartesia | **highest** | Second STT vendor; smaller model |
| 5 | Orchestration | **Bolna** | low | Self-host, or move to Pipecat/LiveKit |
| 6 | Business systems | the order API | **175 ms median, measured** | `pre_call_message`, one retry, then a ticket |
| 7 | Monitoring | Bolna call logs | n/a | Export transcripts; LLM judge offline |

Layers 3 and 4 are where a slow call is actually made. Layer 6 is the one everyone blames
and it is the one I measured — it is not the problem.

**Bolna, and when to leave it.** Managed gets a pilot live in hours instead of weeks, and the
operations team can change a prompt without an engineer. Move to Pipecat or LiveKit when any
of three things is true: per-minute platform fees exceed the cost of running it, boAt requires
data to stay in their own cloud, or concurrency limits bite at peak. Ask any vendor for
concurrency ceiling and data region before signing — those are the two that surprise people.

### Evals

| Level | Metric | Value |
|---|---|---|
| Business | Containment | **run the calls** — `score.sh` computes it |
| Business | Cost per resolved call | ₹22 ÷ containment |
| Conversation | Right tool fired | per-test, from the Bolna tool log |
| Technical | API median / p95 | 175 ms / 357 ms, n=45 |
| Technical | Voice p95 | **fill from Call History** |
| Safety | PII leaks | tests 17 and **23** — 23 is the one with no API guard |
| Safety | Policy breaks | tests 10, 19, 27 — no action without a tool and a yes |

27 scenario cases and 45 automated API assertions. The assertions re-run in about 10 seconds,
so the fixed set goes again after every prompt change — which is the discipline slide 33 asks
for.

---

## Questions you should expect

**"Why not just use a cheaper model?"** Latency, not quality, is the binding constraint on
layer 4. A smaller model is worth testing precisely because the task is narrow — six issue
values and a fixed flow. That is an eval question, and the fixed set exists to answer it.

**"What happens when the API goes down?"** Tested: `9200000500` returns 500 every time. One
retry, then a ticket with a callback. Never a silent failure, never a retry loop. Note that
this sandbox record fails *consistently*, so a retry that succeeds is not testable here.

**"How do you know it will not book without consent?"** Test 10, and I would not claim it is
solved by the API, because it is not — the sandbox does not persist bookings, so it will
happily double-book. Prompt discipline is the only guard today. Server-side idempotency is
in the ask.

**"Is the data safe?"** Not yet, and that is the honest answer. The order endpoints accept any
order ID with no caller check. The prompt blocks it; the API should too. One engineer, half a
day, and it is the first thing I would fix before any real traffic.

**"What is the one number?"** ₹29 per resolved call against ₹95 — if containment holds at 75%.
Containment is the whole business case, which is why the pilot's stopping rule is set on it.
