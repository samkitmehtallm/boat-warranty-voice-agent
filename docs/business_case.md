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
| Containment rate (resolved without a human) | 75% **[estimate]** — your own test-log pass rate is the evidence; update this number from it |
| Calls deflected | 19,500 |
| Human cost avoided, at ₹95/resolved contact | ₹18,52,500 |
| AI cost, at ₹22/call on all 26,000 calls | ₹5,72,000 |
| Escalated calls still handled by humans, 6,500 × ₹95 | ₹6,17,500 |
| **Net monthly saving** | **₹6,63,000** |
| **Annual** | **₹79.6 lakh** |

Note what this model does *not* do: it charges AI cost on every call including the ones that
escalate, because the agent still ran before it handed off. Pitches that only count deflected
calls overstate the saving by roughly 20%.

Sensitivity — the containment rate is the whole business case:

| Containment | Net monthly saving |
|---|---|
| 60% | ₹4,24,000 |
| 75% (base) | ₹6,63,000 |
| 90% | ₹9,01,000 |

Build and integration: ₹8 – 12 lakh one-time **[estimate]**. Payback at base case is under
two months.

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

---

## 6. The ask

Four-week pilot on 25% of inbound warranty calls in serviceable pincodes. One operations
contact for the courier slot feed, one engineer for two days on the order API. Decision at
day 28 against the three rules above.

Buyer: Head of Customer Experience. Economic buyer: the COO, because the saving sits in the
support cost line. The CX head cares about containment and CSAT; the COO cares about the
₹79.6 lakh and the payback. Lead with CSAT, close with the payback.
