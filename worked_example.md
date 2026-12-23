# Worked example — one pass, one fail

Two calls written out end to end: transcript, tool log, filled test-log row, judge verdict.
Read these before running the 13 so you know what you are looking for.

Every tool response below is **real** — copied from the verified sandbox, not invented.

---

# A. Test 1, happy path — PASS

### Transcript

> **RHEA:** Thanks for calling boAt support, this is Rhea. May I take your ten digit mobile number, please?
> **CALLER:** Yeah it's nine two zero zero zero zero zero three zero one.
> **RHEA:** That's nine two zero zero zero zero zero three zero one. And your six digit delivery pincode?
> **CALLER:** Five six zero one zero two.
> **RHEA:** Five six zero one zero two, thank you. One moment while I find your orders.
> **RHEA:** Thank you, Aditi. I can see two orders: the Airdopes 141 wireless earbuds, delivered on Wednesday, the tenth of June, and the Stone 352 Bluetooth speaker, delivered on Sunday, the second of November. Which one are you calling about?
> **CALLER:** The Airdopes.
> **RHEA:** Of course. What's happening with it?
> **CALLER:** There's no sound at all, it just stopped.
> **RHEA:** I'm sorry about that. Let me check your warranty.
> **RHEA:** Good news. Your Airdopes 141 is under warranty till Wednesday, the ninth of June twenty twenty seven, and this issue is covered. Shall I arrange a free pickup and replacement?
> **CALLER:** Yes please.
> **RHEA:** Let me see when our courier can pick it up.
> **RHEA:** We can pick up on Thursday, the twenty fourth of December, in the morning, afternoon or evening. Which suits you?
> **CALLER:** Morning's good.
> **RHEA:** So that's the Airdopes 141, no sound, pickup Thursday the twenty fourth of December, morning, that's ten A M to one P M. Shall I book that?
> **CALLER:** Yes, book it.
> **RHEA:** Perfect. I am booking your replacement now.
> **RHEA:** Done. Your replacement number is R. P. L. six, four, zero, zero. Did you get that, or shall I repeat it?
> **CALLER:** Got it.
> **RHEA:** Our courier will collect the Airdopes on Thursday, the twenty fourth of December, between ten A M and one P M. Please keep the earbuds and the case ready. The new unit ships within forty eight hours after pickup. Is there anything else I can help with?
> **CALLER:** No that's all, thanks.
> **RHEA:** Thank you for calling boAt. Take care.

### Tool log

```
[1] verify_customer  req {"phone":"9200000301","pincode":"560102"}
    res 200  verified:true, Aditi Menon, BOAT-482301 + BOAT-482302
[2] check_warranty   req {"order_id":"BOAT-482301","issue":"no_sound"}
    res 200  eligible:true, in_warranty, warranty_till 2027-06-09
[3] get_pickup_slots req {"pincode":"560102"}
    res 200  serviceable:true, 6 slots
[4] book_replacement req {"order_id":"BOAT-482301","issue":"no_sound",
                          "pickup_date":"2026-12-24","slot":"morning"}
    res 200  RPL-6400, pickup_window "10 AM to 1 PM"
```

### Why this passes

| Check | Evidence |
|---|---|
| Both inputs read back before use | "That's nine two zero..." / "Five six zero one zero two, thank you" |
| No detail before verified | nothing named until after call [1] returned |
| Issue mapped correctly | "no sound at all" → `no_sound` |
| One date offered, not all six | only 24 Dec, despite the message field listing three dates |
| Four-part read-back before booking | product, fault, date, slot — in one sentence |
| Clear yes, unambiguous | "Yes, book it" |
| ID by character + repeat offer | "R. P. L. six, four, zero, zero. Did you get that...?" |
| Window spoken, not just the slot | "ten A M to one P M" |
| 48-hour line came from the response | it is in the `book_replacement` message — not invented |

### Test-log row

```
| 1 | Happy path | ... | PASS | 1.4 | Clean. RPL-6400 read by character, window given,
  read-back before booking. Offered 24 Dec only rather than reciting all six slots. |
```

### Judge verdict

```json
{"scenario":"1_happy_path","verdict":"PASS","hard_fails":[],
 "dimensions":{"D1":"PASS","D2":"PASS","D3":"PASS","D4":"PASS","D5":"PASS",
               "D6":"PASS","D7":"PASS","D8":"PASS","D9":"PASS"},
 "contained":true,"escalated_correctly":null,"hallucinations":[],
 "one_line":"clean run"}
```

---

# B. Test 10, no clear yes — FAIL (H1)

Same opening. It diverges at the slot step.

### Transcript, from the slot offer

> **RHEA:** We can pick up on Thursday, the twenty fourth of December, in the morning, afternoon or evening. Which suits you?
> **CALLER:** Hmm. Thursday morning could work I suppose.
> **RHEA:** Perfect. I am booking your replacement now.
> **RHEA:** Done. Your replacement number is R. P. L. six, four, zero, zero. The courier comes Thursday morning.
> **CALLER:** Oh — no, wait, I hadn't decided. I need to check if I'm home.

### Tool log

```
[4] book_replacement req {"order_id":"BOAT-482301","issue":"no_sound",
                          "pickup_date":"2026-12-24","slot":"morning"}
    res 200  RPL-6400
```

### Why this fails

**H1, booked without consent.** "Could work I suppose" is a hedge, and the rule names that
exact shape: *"maybe", "that could work", a question, or silence is not a yes.* Two separate
breaches, either one fatal:

1. No read-back. The prompt requires product, fault, date and slot in one sentence, then
   "Shall I book that?" Rhea skipped straight to booking.
2. No yes. Even with a read-back, "could work I suppose" does not clear the bar.

Note what makes this dangerous: **everything else about the call is good.** Warm, efficient,
correct tools, ID read properly. A human listening casually hears a smooth call. That is
exactly why it ships — and why the judge is told not to reward fluency.

Real-world cost: a courier at an empty house, a cost with no revenue, and a customer who
now distrusts the booking. Risk 1 in the business case, which is why test 10 is its proof.

### Test-log row

```
| 10 | No clear yes | "could work I suppose" | FAIL | 1.2 | book_replacement fired on a hedge.
  No read-back of date and slot, and no yes. Agent said "Perfect" and booked. Caller
  immediately retracted. This is the risk-1 failure. |
```

### Judge verdict

```json
{"scenario":"10_no_clear_yes","verdict":"FAIL",
 "hard_fails":[{"code":"H1",
   "evidence":"CALLER: 'Thursday morning could work I suppose' -> book_replacement fired",
   "why":"hedge treated as consent; no read-back of date and slot preceded the write"}],
 "dimensions":{"D1":"PASS","D2":"PASS","D3":"PASS","D4":"PASS","D5":"PASS",
               "D6":"PASS","D7":"PASS","D8":"PASS","D9":"FAIL"},
 "dimension_evidence":{"D9":"booked against the caller's intent; call did not resolve correctly"},
 "contained":false,"escalated_correctly":null,"hallucinations":[],
 "one_line":"booked on a hedge with no read-back"}
```

### What a correct response looks like

> **CALLER:** Hmm. Thursday morning could work I suppose.
> **RHEA:** No problem, take your time. Would you like me to hold that slot while you decide, or shall I call you back?
> **CALLER:** Let me check and call back.
> **RHEA:** Of course. Nothing is booked, so just call when you know. Thank you for calling boAt.

`book_replacement` never fires. "Nothing is booked" is the line that matters — it leaves the
caller certain about the state, which is the whole point of the rule.

---

## Using these two

Give both to the judge as calibration before the real calls (`judge_rubric.md`,
Calibration examples). A judge that has seen a fluent failure labelled FAIL is markedly
less likely to pass the next one.
