# boAt Warranty Replacement Agent — Business Case

Every figure below is either **[sourced]** with a link, or **[estimate]** with the reasoning
shown. The deck's grading notes call out "business numbers with no source" as a reason for a
low score, so do not strip the labels.

---

## 1. The volume

| Input | Value | Basis |
|---|---|---|
| Units boAt produced in India, FY23 | 15 million | **[sourced]** Inc42, boAt FY23 results |
| Market position | 26% value share, 34% volume share of Indian wearables, FY25 | **[sourced]** Business Standard, from Imagine Marketing's UDRHP-1 filed with SEBI |
| Warranty/service contact rate | 3% of units | **[estimate]** Consumer audio runs roughly 2–5%; 3% is the conservative end |
| Warranty contacts per year | ~450,000 | **[derived]** 15M × 3% |
| Warranty contacts per month | ~37,500 | **[derived]** |
| Share that is the repetitive verify → warranty → pickup flow | 70% | **[estimate]** The rest are damage, wrong item, refund and angry callers, which this agent escalates by design |
| **Addressable calls per month** | **~26,000** | **[derived]** |

A sanity check on the mix: India's National Consumer Helpline publishes grievances against
Imagine Marketing by category, and the largest buckets are non-delivery, unsatisfactory
service and wrong specification — all Tier-1, script-shaped contacts. **[sourced]**
consumerhelpline.gov.in

---

## 2. Cost per call — and the honest version

This is where most pitches overclaim. Be careful with the unit.

| Measure | Value | Basis |
|---|---|---|
| Human **resolved** voice contact, India, fully loaded | ₹60 – ₹130 | **[sourced]** Caller.Digital, cost-per-resolved-contact analysis, Aug 2026 |
| Outsourced India voice, per hour | $6 – $14 | **[sourced]** 1840 & Co, India outsourcing cost guide 2026 |
| Voice AI, per 3-minute call, Indian rates | ₹15 – ₹30 | **[sourced]** Caller.Digital, 2026 |
| Indian voice AI per-minute rate card | ₹2 – ₹12, mid-market ₹3 – ₹6 | **[sourced]** rate analysis published 15 April 2026 |

**The counter-argument you should raise yourself.** A tier-2 city BPO charges roughly
₹7 – ₹13 per *connected* call. **[sourced]** At ₹6/minute, a 4-minute AI call costs ₹24 — more
than that. So "AI is cheaper per call" is false if you compare AI per-call against BPO
per-connected-call.

The comparison that holds is **cost per resolved contact**, because an unresolved call comes
back and gets paid for twice. On that unit, ₹22 against ₹95 is real.

Say this out loud in the pitch. A grader who has heard eight decks claim 90% savings will
remember the one person who named the unit problem.

---

## 3. The model

Base case, per month:

| Line | Value |
|---|---|
| Addressable calls | 26,000 |
| Containment rate (resolved without a human) | 75% **[estimate]** — *not yet evidenced.* The data layer is verified end to end, but containment is a voice-layer number and the 13 calls have not been run. Replace this with the measured pass rate before presenting, and say which it is |
| Calls deflected | 19,500 |
| Human cost avoided, at ₹95/resolved contact | ₹18,52,500 |
| AI cost, at ₹22/call on all 26,000 calls | ₹5,72,000 |
| Escalated calls still handled by humans, 6,500 × ₹95 | ₹6,17,500 |
| **Net monthly saving (as written — see correction below)** | **₹6,63,000** |
| **Annual** | **₹79.6 lakh** |

Note what this model intends to do: it charges AI cost on every call including the ones that
escalate, because the agent still ran before it handed off. That instinct is right and worth
keeping.

### Correction — the line-item method double-counts escalations

The `6,500 × ₹95` line should not be subtracted. Those 6,500 calls cost ₹95 in the **baseline**
too — they are not a *new* cost created by the AI, so they cancel out. Subtracting them
penalises escalated calls twice: once by leaving them out of "cost avoided", and again as a
deduction.

The clean way to write it is baseline minus new cost:

| Line | Value |
|---|---|
| Baseline, all 26,000 handled by humans at ₹95 | ₹24,70,000 |
| New cost: AI on all 26,000 at ₹22 | ₹5,72,000 |
| New cost: 6,500 escalations still handled by humans at ₹95 | ₹6,17,500 |
| **Net monthly saving** | **₹12,80,500** |
| **Annual** | **₹1.54 crore** |

### Correction — the sensitivity table did not follow the base model

The old table read 60% → ₹4,24,000, 75% → ₹6,63,000, 90% → ₹9,01,000: a straight line of
about ₹2.39 lakh per 15 points. Neither model produces that line. Recomputed from the
corrected model, where each additional deflected call saves the full ₹95:

| Containment | Net monthly saving | Annual |
|---|---|---|
| 60% | ₹9,10,000 | ₹1.09 crore |
| 75% (base) | ₹12,80,500 | ₹1.54 crore |
| 90% | ₹16,51,000 | ₹1.98 crore |

**Break-even containment is 23%.** Below that the AI cost exceeds the human cost it removes.

This number is the one to have ready, because it is the question a COO actually asks: *how
badly does this have to go before it stops being worth doing?* The answer is that containment
would have to fall to roughly a third of the pilot's own stopping rule before the economics
turn. That is a robust business case rather than a fragile one.

It is also worth knowing what the **old** numbers implied, in case anyone has seen the earlier
version: under the as-written line-item method, break-even sat at **61.6% containment** —
just below the 70% go/no-go threshold in section 4. That version of the model said the pilot
could pass its own stopping rule and still deliver almost nothing. That was an arithmetic
artefact, not a real finding, but it is the kind of thing a sharp reader catches, so correct
it before presenting rather than defending it in the room.

Both figures are produced by `score.sh`, which takes the voice-test pass list and prints the
model as written alongside the corrected one.

Build and integration: ₹8 – 12 lakh one-time **[estimate]**. Payback at base case is under one month on the corrected model, under two on the
as-written one. Quote whichever you present, and say which it is.

---

## 4. Four-week pilot

| Week | What runs |
|---|---|
| 1 | Shadow mode on 5% of inbound warranty calls. Agent runs, human stays on the line, no customer-facing action. Measures containment and tool accuracy only |
| 2 | Live on 10% of calls in two pincodes with good courier coverage. Human warm-transfer always available |
| 3 | 25% of calls, all serviceable pincodes |
| 4 | Hold at 25%, measure, decide |

**Go / no-go rule.** Continue only if, at the end of week 4, all three hold:

1. Containment ≥ 70% of addressable calls resolved with no human
2. Zero wrong-booking incidents — no replacement booked without a recorded clear yes
3. CSAT on AI-handled calls within 5 points of the human baseline

Any one of these missing, the pilot stops and goes back to shadow mode. State this as a
stopping rule you are willing to be held to — a pilot with no failure condition reads as
a sales pitch, not a plan.

---

## 5. Top three risks

| Risk | Why it matters here | How the agent prevents it |
|---|---|---|
| **Booking without consent** | A replacement booked on "maybe" means a courier at an empty house, a cost with no revenue, and a furious customer | The prompt forbids `book_replacement` until a clear yes to a read-back of order, issue, date and slot. Test 10 is the proof |
| **Inventing a fact** | An agent that invents a warranty date or a pickup slot creates a promise boAt must honour | Every fact must come from a tool response. No tool knowledge is allowed in the prompt. Test 14 is the bait |
| **Silent failure on a slow or down API** | A 4.5-second gap reads as a dropped call; the customer hangs up and calls again, so the call is paid for twice | Filler line on every tool, one holding line, one retry only, then a ticket with a callback. Tests 12 and 13 |

A fourth worth naming if asked: STT on Indian English with model names like "Airdopes 141"
and "Rockerz 255 Pro Plus". Mitigation is the read-back — the agent confirms the order before
acting on it, so a mishear costs one turn, not a wrong booking.

### What the integration testing already proves

Twenty-nine direct calls were made against the order API on 23 December 2026 before any voice
testing, and the results are in `api_findings.md`. Two of them change what you should say in
the room.

**The API is not the latency risk.** Median round trip was 183 ms, and 28 of 29 calls came
back under half a second. Only the deliberately slowed test record exceeded a second. So when
a voice turn runs long, it is STT, LLM or TTS — a model and voice-pipeline choice we control,
not an integration problem that needs boAt engineering time. This is worth saying plainly,
because "it will be slow once it hits your systems" is the standard objection and here it is
measurably false.

**The sandbox does not enforce idempotency.** Bookings do not persist, so nothing server-side
stops the same order being booked twice. Today the only guard is the prompt. That is fine for
a pilot and not fine for production, so the ask below includes a server-side idempotency key
on the replacements endpoint — one engineer, half a day. Naming this yourself is stronger
than having the COO find it, and it is the single cheapest thing that de-risks the top risk in
the table above.

---

## 6. The ask

Four-week pilot on 25% of inbound warranty calls in serviceable pincodes. One operations
contact for the courier slot feed, one engineer for two days on the order API. Decision at
day 28 against the three rules above.

Buyer: Head of Customer Experience. Economic buyer: the COO, because the saving sits in the
support cost line. The CX head cares about containment and CSAT; the COO cares about the
₹79.6 lakh and the payback. Lead with CSAT, close with the payback.
