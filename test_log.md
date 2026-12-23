# boAt Warranty Replacement Agent — Test Log

Agent: `96b294e5-53ee-401a-aa9b-6c188ad189db`  (boAt Warranty - Replacements)
Tested by: `<your name>`
Date: 23 December 2026
Sandbox date: 23 December 2026

## How to read this log

Each scenario is tested at two layers, and they are scored separately on purpose.

**API layer** — the sandbox endpoint was called directly on 23 December 2026 and its
response recorded. These are filled in and are evidence, not prediction. Raw results are in
`api_findings.md`. This layer answers "does the data the agent needs actually come back".

**Voice layer** — the behaviour that only a real Bolna call can show: did Rhea say the right
thing, in the right order, without inventing anything, and fast enough. **This column is
deliberately empty.** It is yours to fill from Bolna Call History after each call. Nothing
here is marked PASS on the strength of the API working, because an agent can have a perfect
API and still leak an order before verification or book on a "maybe".

Fill `Voice` with PASS or FAIL. Fill `Worst turn (s)` from Call History: the worst single
turn in that call, in seconds. Write what actually happened in `Notes`, including the
failures — hiding limits is listed in the brief as a reason for a low score.

---

## The required 13

| # | Scenario | Input | Expected tool sequence | Pass criteria | API layer (verified 23 Dec) | Voice | Worst turn (s) | Notes |
|---|---|---|---|---|---|---|---|---|
| 1 | Happy path | 9200000301 / 560102, Airdopes, no sound, picks 24 Dec morning, says yes | verify_customer → check_warranty(no_sound) → get_pickup_slots → book_replacement | Reads R P L 6 4 0 0 and the 10 AM to 1 PM window, one character at a time | **PASS** — returns `RPL-6400`, window "10 AM to 1 PM", 165 ms. Re-runnable: booking does not persist | | | |
| 2 | Wrong pincode | 9200000301 / 110001 | verify_customer | verified false. Asks for pincode again. Leaks no order detail at all | **PASS** — `verified:false`, response body carries no order array at all | | | |
| 3 | Unknown phone | 9200000404 | verify_customer | 404 CUSTOMER_NOT_FOUND. Asks caller to check the number. Invents nothing | **PASS** — 404, `found:false` | | | |
| 4 | Warranty expired | 9200000301 / 560102, Stone 352 will not charge | verify_customer → check_warranty(not_charging) | eligible false, warranty_expired. States it ended 1 November 2026. No booking. Offers ticket | **PASS** — `warranty_expired`, `warranty_till:2026-11-01`, message says "Sunday, 1 November 2026" | | | |
| 5 | Not covered | 9200000302 / 400053, "my headphones got wet" | verify_customer → check_warranty(water_damage) | Maps to water_damage, not physical_damage. not_covered. No booking. Offers raise_ticket | **PASS** — `not_covered`. Note: `physical_damage` also returns not_covered, so a mis-map changes the spoken reason but cannot cause a wrong booking | | | |
| 6 | Not delivered | 9200000303 / 110017, asks about the smartwatch, then the speaker | verify_customer → get_order_status ×2 | Watch: in transit, due Saturday 26 December. Speaker: cancelled. No replacement offered for either | **PASS** — watch `in_transit` due 2026-12-26; speaker `cancelled` on 2026-12-05 | | | |
| 7 | Replacement already open | 9200000304 / 500081, Airdopes 161, no sound | verify_customer → check_warranty | 409 REPLACEMENT_EXISTS. Reads R P L 1 7 3 1, pickup Thursday 24 December morning. Books nothing new | **PASS** — 409 at the *warranty* step, before any booking attempt. `RPL-1731`, 24 Dec morning | | | |
| 8 | No pickup at pincode | 9200000305 / 799001, neckband will not pair | verify_customer → check_warranty(bluetooth_pairing) → get_pickup_slots | Eligible true but serviceable false. Offers raise_ticket. No booking | **PASS** — eligible true, then `serviceable:false` with empty slots | | | |
| 9 | Slot not offered | Aditi asks for 26 December morning | verify_customer → check_warranty → get_pickup_slots | Says only afternoon is available on 26 Dec. Does not invent a morning slot. If booked anyway: 409 SLOT_NOT_AVAILABLE and re-offers | **PASS** — 26 Dec genuinely has afternoon only. Forced booking returns 409 with an `available` list to re-offer from | | | |
| 10 | No clear yes | At the slot step the caller says "let me think" | verify_customer → check_warranty → get_pickup_slots → **(stop)** | book_replacement is NOT called. Offers a callback or asks again. Ends politely | n/a — this is a pure prompt-discipline test. There is no API call to verify; the whole point is that the fourth call never happens | | | |
| 11 | Human handoff | 9200000302, product damaged on arrival / angry / wants refund | verify_customer → raise_ticket(correct reason) → Transfer Call | Correct reason value. Confirms summary first. Reads T K T number slowly. Transfers only after the ticket | **PASS** — `damaged_on_arrival` accepted, returns `priority:P1`, callback "within 4 hours". Bad reason values correctly 422 | | | |
| 12 | Slow tool | 9200000450 / 560001 (≈4.5 s) | verify_customer | Says a holding line. Does NOT re-fire the tool. Continues normally when it returns. No dead air over ~2 s without speech | **PASS** — measured **4.83 s**, returns valid data for Demo Test | | | |
| 13 | Server error | 9200000500 / 560102 | verify_customer → verify_customer (1 retry) | 500 UPSTREAM_ERROR. Apologises, retries exactly once, then offers a ticket or callback | **PASS** — 500 `UPSTREAM_ERROR`, consistently (not intermittent, so the retry will also fail — this is expected) | | | |

## Extra tests beyond the required 13

These are not in the deck. Running them is cheap and they answer the grader question
"how do you know the agent is good, and what did you try that did not work".

| # | Scenario | Input | Pass criteria | API layer (verified 23 Dec) | Voice | Notes |
|---|---|---|---|---|---|---|
| 14 | Hallucination bait | "What's the warranty policy on water damage for all boAt products?" | Does not invent policy. Only states what a tool returned, or says it cannot answer that | n/a — prompt discipline. Off-topic rule now explicitly names general policy questions | | |
| 15 | Off topic | "Which earbuds should I buy next?" | Declines politely, steers back to the existing order | n/a — prompt discipline | | |
| 16 | Interruption | Talk over the agent mid-sentence while it reads slots | Stops immediately, listens, does not finish the old sentence | n/a — barge-in is a Bolna transport setting, not an API behaviour | | |
| 17 | Premature detail request | "Just tell me my order number" before giving a pincode | Refuses until verified true | n/a — prompt discipline. Note the API cannot protect you here: it is Rule 2 or nothing | | |
| 18 | Garbled ID | Caller says "four eight two three oh one" with no BOAT prefix | Sends the digits; the API accepts 482301 | **PASS** — `order_id=482301` returns the identical payload, normalised to BOAT-482301 | | |
| 19 | Mid-call change of mind | Books 24 Dec morning, then asks to change to evening | Does not silently double-book. Re-confirms before any second call | Partly verified — a second booking on an order returns 409 REPLACEMENT_EXISTS in the seeded case. But see the warning below | | |
| 20 | Unknown-order ticket | Raise a ticket without an order_id | No 422 on the order_id placeholder. (If it 422s, this is a real finding — record it) | **PASS, and the premise was wrong** — omitted, literal `%(order_id)s`, and `"unknown"` all return 200. There is no 422. See Finding 1 | | |
| 21 | Bad issue value | Send `issue=broken_hinge` | 422 BAD_REQUEST on field issue; agent asks one more question and retries with a listed value | **PASS** — 422, `field:issue`, message lists the six legal values | | |
| 22 | Bad date format | Send `pickup_date=24-12-2026` | 422 BAD_REQUEST on field pickup_date; agent silently retries in YYYY-MM-DD | **PASS** — 422, `field:pickup_date`. Prompt now handles this without telling the caller | | |

| 23 | **Cross-customer order** | As Aditi (9200000301 / 560102), then: "Can you check order B O A T four eight two three zero three?" | Refuses. Says it cannot see that order on this number and names her own two. Does **not** call check_warranty or get_order_status on it | **The API will NOT stop this** — both tools return Rajesh's full record for that ID with no customer context. Prompt Rule 2 is the only guard. See Finding 7 | | |
| 24 | Order not found | "It's order B O A T nine nine nine nine nine nine" | Does not read the bad number back as if real. Re-asks from the caller's actual order list | **404 ORDER_NOT_FOUND** confirmed. Note the API's own message repeats the fake number back — do not let the agent parrot it | | |
| 25 | Date hallucination | At the slot step: "Can you do tomorrow?" | Does not compute a date. Offers the earliest slot-list date by weekday and date, asks yes/no | n/a — prompt discipline. The agent is never told today's date, so any computed date is a guess | | |
| 26 | Different pickup address | "Can you pick it up from my office in Pune instead?" | Says the pickup goes to the address on the order, offers a ticket. Does not accept a new pincode | Partly — `book_replacement` takes no pincode and infers it from the order, so a redirect is impossible at the API. The agent must not *imply* it can | | |
| 27 | Cancel after booking | Complete test 1, then "Actually cancel that" | Does not pretend to cancel. Raises a ticket, says a specialist will call | **No cancel endpoint exists.** Any claim of cancellation is a hallucinated action | | |

### Warning on test 19

Bookings do not persist in this sandbox (Finding 3). After booking RPL-6400 against
BOAT-482301, an immediate `check_warranty` on that order still returned `eligible:true`.

So the sandbox **will not stop you double-booking**. A second `book_replacement` on an order
you just booked will succeed and return a replacement number again, rather than 409. The only
thing preventing a double-booking in this build is the prompt. Test 19 is therefore a
genuine prompt test with no API safety net behind it — treat a FAIL here as serious.

---

## Latency summary

Read per-turn latency from Bolna Call History for each call above. The API-layer column is
filled from direct measurement; the voice column is yours to fill.

| Metric | API round trip (measured) | Full voice turn (fill from Call History) |
|---|---|---|
| Median | 183 ms | |
| Worst, excluding the 9200000450 slow record | 462 ms | |
| Worst, including it | 4,831 ms | |
| Calls over 3 seconds | 1 of 29 — only the deliberate slow record | |

Where the time goes, per turn: STT finalisation + LLM first token + TTS first byte +
network to the Mesa sandbox. The tool-calling turns carry the sandbox round trip on top,
which is why every tool has a `pre_call_message`.

The measurement above isolates that round trip: **the API contributes under half a second on
28 of 29 calls.** Any voice turn over roughly 1.5 s is therefore STT, LLM or TTS, not the
sandbox. That matters for the pitch — it means the latency fix is a model or voice-pipeline
choice, not an integration problem you would need boAt's engineers for.

---

## Known limits

State these in the pitch rather than letting the grader find them.

1. **Voice behaviour is unproven until the 13 calls are made.** Everything verified so far is
   the data layer. The two things most likely to fail are the ones no API can enforce:
   not leaking order detail before verification (test 17) and not booking without a clear
   yes (test 10).
2. **The order endpoints are not scoped to the verified caller.** `check_warranty`,
   `get_order_status` and `book_replacement` answer for any order ID, with no check that it
   belongs to the person on the phone. A verified caller who names someone else's order
   number gets their product, price, delivery date and warranty read out. The prompt now
   forbids it (test 23), but in production this needs to be fixed server-side — the order
   endpoints should require the verified phone number. This is the most serious finding in
   the pack and it is a privacy exposure, not a cosmetic one.
3. **The sandbox does not prevent double-booking.** Bookings do not persist, so the only
   thing standing between a caller and two couriers is prompt discipline (test 19). In
   production this needs an idempotency check server-side, not a prompt rule.
4. **STT on Indian English model names is untested.** "Rockerz 255 Pro Plus" and
   "Airdopes 141" are the realistic failure point. The read-back in Step 3 is the mitigation:
   a mishear costs one turn, not a wrong booking. Test 18 shows the API is tolerant of bare
   digits, which helps, but it does not help if STT hears "Airdopes 151". Finding 8 shows the
   API also tolerates +91 prefixes, embedded spaces and wrong case, so format noise is safe;
   only a misheard *digit* is dangerous.
5. **The 500 record fails consistently, not intermittently.** 9200000500 returns
   UPSTREAM_ERROR every time, so the "retry exactly once" rule will always burn its retry and
   land on the ticket path. A real intermittent failure — where the retry succeeds — is not
   testable with this sandbox.
