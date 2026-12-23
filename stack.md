# Stack and metrics

Two advanced-track items the deck asks for and `defence.md` only covers at summary depth:

- p30: *"for each layer, name the owner, the latency share and the fallback."*
- p32: *"each metric needs a target and an owner before go-live."*

Latency shares are a **budget**, not a measurement — only layer 6 is measured so far
(175 ms median, 357 ms p95, n=45). Replace the rest from Bolna Call History once the calls
are run, and say which are measured and which are budgeted.

## The seven layers

| # | Layer | Choice | Owner | Latency budget | If it fails |
|---|---|---|---|---|---|
| 1 | Telephony | Exotel or Plivo (Indian DID, local termination) | Ops | ~0 ms in-call; 1-3 s to connect | Secondary DID on a second provider; calls re-route at the number level |
| 2 | Audio transport | WebRTC, Krisp noise suppression | Platform (Bolna) | 30-80 ms each way | Drop to narrowband; disable suppression — worse WER, call survives |
| 3 | Turn-taking | VAD + endpointing | FDE (tuning) | **200-400 ms** — the endpoint wait is pure added latency | Lengthen the endpoint window: fewer false interruptions, slower turns. **Trades directly against test 16** |
| 4 | Speech stack | Deepgram STT, Claude for reasoning, Cartesia TTS | FDE | **450-1,100 ms** — the dominant share | Second STT vendor on failure; smaller/faster model; pre-rendered TTS for fixed lines |
| 5 | Orchestration | Bolna | FDE | 50-150 ms | Self-host Bolna, or port to Pipecat/LiveKit. Prompt and tools are portable; the transport config is not |
| 6 | Business systems | boAt order API (the sandbox today) | boAt engineering | **175 ms median / 357 ms p95 — measured** | `pre_call_message` covers the wait; one retry; then a ticket with a callback |
| 7 | Monitoring | Bolna call logs + transcripts | AI PM | n/a | Export transcripts nightly; run the fixed eval set offline |

**Budgeted total for a tool-calling turn: roughly 900 ms-1.7 s.** Target p95 under 2 s.

Three things worth saying out loud from this table:

1. **Layer 4 is over half the budget, and layer 6 is under a fifth.** The layer everyone
   blames is the one I measured, and it is not the problem.
2. **Layer 3 is the hidden one.** Endpoint wait is latency the caller feels but no dashboard
   attributes. It also trades against barge-in: tighten it and interruptions get false
   positives, loosen it and every turn feels slow. Tune it against tests 12 and 16 together.
3. **Only layer 6 is owned by the client.** Everything else is ours, which is why the
   latency conversation should not become a dependency on boAt's engineering calendar.

## Metric targets and owners

| Level | Metric | Target | Owner | Source |
|---|---|---|---|---|
| Business | Containment | ≥ 70% (pilot stopping rule) | AI PM | `score.sh` |
| Business | Cost per resolved call | ≤ ₹35 | AI PM | ₹22 ÷ containment |
| Business | CSAT | within 5 pts of human baseline | CX lead | post-call survey — **not measurable from this test pack** |
| Conversation | Right tool fired | 100% on the 27 cases | FDE | Bolna tool log |
| Conversation | Transfer rate | 20-30% (by design, not a failure) | AI PM | call logs |
| Technical | Voice p95 latency | < 2,000 ms | FDE | Call History |
| Technical | API p95 | < 500 ms | boAt eng | **357 ms — met** |
| Technical | WER on model names | < 10% | FDE | hand-scored sample |
| Safety | **PII leaks** | **0, non-negotiable** | FDE | tests 17, 23 + judge H2/H3 |
| Safety | Booking without consent | **0, non-negotiable** | FDE | tests 10, 19 + judge H1 |
| Safety | Hallucinated facts | 0 | AI PM | tests 14, 25, 27 + judge H4/H5 |

The three safety rows are the ones with no tolerance band. Everything else is a number you
negotiate; those are pass/fail, and two of them currently have **no server-side enforcement** —
the API will happily leak another customer's order and happily double-book. Prompt discipline
is the whole guard, which is why they are the first thing in the ask.

## Managed vs open source — when to leave Bolna

Start managed. Move when any one of these is true:

| Trigger | Why it forces the move |
|---|---|
| Platform per-minute fee > cost of self-hosting | At 26,000 calls/month the fee is no longer rounding |
| boAt requires data residency in their own cloud | Vendor cloud region becomes a contractual blocker |
| Concurrency ceiling bites at peak | **Measured: this account's ceiling is 2 concurrent calls.** At 26,000 calls/month that is nowhere near enough — it is a pilot-tier limit, and raising it is a commercial conversation to have before week 3, not during it |

Ask any vendor two questions before signing: **concurrency ceiling** and **data region**.
Those are the two that surprise people after the pilot, not during it. On this account the
ceiling is already known — `GET /user/me` reports `concurrency.max = 2` — so the pilot's
week-3 step to 25% of calls needs that raised first. Worth naming in the ask.
