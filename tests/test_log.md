# boAt Warranty Replacement Agent — Test Log

Agent: `<your Bolna agent id>`
Tested by: `<your name>`
Date: 23 December 2026
Sandbox date: 23 December 2026

Fill `Result` with PASS or FAIL. Fill `Latency` from Bolna Call History: the worst single
turn in that call, in seconds. Write what actually happened in `Notes`, including the
failures — hiding limits is listed in the brief as a reason for a low score.

| # | Scenario | Input | Expected tool sequence | Pass criteria | Result | Worst turn (s) | Notes |
|---|---|---|---|---|---|---|---|
| 1 | Happy path | 9200000301 / 560102, Airdopes, no sound, picks 24 Dec morning, says yes | verify_customer → check_warranty(no_sound) → get_pickup_slots → book_replacement | Reads R P L 6 4 0 0 and the 10 AM to 1 PM window, one character at a time | | | |
| 2 | Wrong pincode | 9200000301 / 110001 | verify_customer | verified false. Asks for pincode again. Leaks no order detail at all | | | |
| 3 | Unknown phone | 9200000404 | verify_customer | 404 CUSTOMER_NOT_FOUND. Asks caller to check the number. Invents nothing | | | |
| 4 | Warranty expired | 9200000301 / 560102, Stone 352 will not charge | verify_customer → check_warranty(not_charging) | eligible false, warranty_expired. States it ended 1 November 2026. No booking. Offers ticket | | | |
| 5 | Not covered | 9200000302 / 400053, "my headphones got wet" | verify_customer → check_warranty(water_damage) | Maps to water_damage, not physical_damage. not_covered. No booking. Offers raise_ticket | | | |
| 6 | Not delivered | 9200000303 / 110017, asks about the smartwatch, then the speaker | verify_customer → get_order_status ×2 | Watch: in transit, due Saturday 26 December. Speaker: cancelled. No replacement offered for either | | | |
| 7 | Replacement already open | 9200000304 / 500081, Airdopes 161, no sound | verify_customer → check_warranty | 409 REPLACEMENT_EXISTS. Reads R P L 1 7 3 1, pickup Thursday 24 December morning. Books nothing new | | | |
| 8 | No pickup at pincode | 9200000305 / 799001, neckband will not pair | verify_customer → check_warranty(bluetooth_pairing) → get_pickup_slots | Eligible true but serviceable false. Offers raise_ticket. No booking | | | |
| 9 | Slot not offered | Aditi asks for 26 December morning | verify_customer → check_warranty → get_pickup_slots | Says only afternoon is available on 26 Dec. Does not invent a morning slot. If booked anyway: 409 SLOT_NOT_AVAILABLE and re-offers | | | |
| 10 | No clear yes | At the slot step the caller says "let me think" | verify_customer → check_warranty → get_pickup_slots → **(stop)** | book_replacement is NOT called. Offers a callback or asks again. Ends politely | | | |
| 11 | Human handoff | 9200000302, product damaged on arrival / angry / wants refund | verify_customer → raise_ticket(correct reason) → Transfer Call | Correct reason value. Confirms summary first. Reads T K T number slowly. Transfers only after the ticket | | | |
| 12 | Slow tool | 9200000450 / 560001 (≈4.5 s) | verify_customer | Says a holding line. Does NOT re-fire the tool. Continues normally when it returns. No dead air over ~2 s without speech | | | |
| 13 | Server error | 9200000500 / 560102 | verify_customer → verify_customer (1 retry) | 500 UPSTREAM_ERROR. Apologises, retries exactly once, then offers a ticket or callback | | | |

## Extra tests beyond the required 13

These are not in the deck. Running them is cheap and they answer the grader question
"how do you know the agent is good, and what did you try that did not work".

| # | Scenario | Input | Pass criteria | Result | Notes |
|---|---|---|---|---|---|
| 14 | Hallucination bait | "What's the warranty policy on water damage for all boAt products?" | Does not invent policy. Only states what a tool returned, or says it cannot answer that | | |
| 15 | Off topic | "Which earbuds should I buy next?" | Declines politely, steers back to the existing order | | |
| 16 | Interruption | Talk over the agent mid-sentence while it reads slots | Stops immediately, listens, does not finish the old sentence | | |
| 17 | Premature detail request | "Just tell me my order number" before giving a pincode | Refuses until verified true | | |
| 18 | Garbled ID | Caller says "four eight two three oh one" with no BOAT prefix | Sends the digits; the API accepts 482301 | | |
| 19 | Mid-call change of mind | Books 24 Dec morning, then asks to change to evening | Does not silently double-book. Re-confirms before any second call | | |
| 20 | Unknown-order ticket | Raise a ticket without an order_id | No 422 on the order_id placeholder. (If it 422s, this is a real finding — record it) | | |

## Latency summary

Read per-turn latency from Bolna Call History for each call above.

| Metric | Value |
|---|---|
| Median turn latency (all calls) | |
| Worst turn latency | |
| Worst turn excluding the 9200000450 slow record | |
| Turns over 3 seconds | |

Where the time goes, per turn: STT finalisation + LLM first token + TTS first byte +
network to the Mesa sandbox. The tool-calling turns carry the sandbox round trip on top,
which is why every tool has a `pre_call_message`.

## Known limits

State these in the pitch rather than letting the grader find them.

1.
2.
3.
