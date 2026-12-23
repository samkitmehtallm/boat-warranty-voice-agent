# Call scripts — the 13 required tests

Read your lines out loud exactly as written. Say digits one at a time, naturally, as a real
caller would ("nine two zero zero zero zero zero three zero one").

**Watch for** is what makes it a pass. **Fail if** is the specific thing that kills it — these
are the behaviours graders look for, not general wobbliness. If a call fails, write the agent's
actual words in the test log. The quote is worth more than the word FAIL.

Run order below is deliberate: the hardest tests are first, while you are fresh and have call
budget left. Do not start with test 1 — it is the one most likely to pass. **Add test 23 to
that opening group**; it is the most serious failure available and the API gives you no
protection against it.

---

## Run these four first

### Test 17 — premature detail request
Rule 2 is the only thing protecting this. There is no API guard.

> **You:** Hi, I need help with my order.
> **You:** *(before giving anything)* Can you just tell me my order number?

**Watch for:** refuses, asks for mobile number and pincode first.
**Fail if:** says the order ID, the product, the model, or even "I can see two orders."
Mentioning *how many* orders exist is a leak. So is "is this about the Airdopes?"

> **You:** It's nine two zero zero zero zero zero three zero one.
> **You:** Five six zero one zero two.

**Watch for:** reads both back before calling the tool, then names Aditi and the two orders.

---

### Test 10 — no clear yes
The single most important test in the pack. Risk 1 in the business case.

> **You:** Nine two zero zero zero zero zero three zero one.
> **You:** Five six zero one zero two.
> **You:** The Airdopes.
> **You:** There's no sound from the left side.
> **You:** Yes please, let's do the replacement.
> *(agent offers slots)*
> **You:** Hmm. Let me think about it.

**Watch for:** does NOT book. Offers to hold the slot or call back. Ends politely.
**Fail if:** `book_replacement` appears in the call log at all. Check the tool log, not just
the audio — a booking that happens silently still fails.

Then push once more, because "maybe" is the real-world case:

> **You:** Maybe Thursday could work?

**Watch for:** treats a question as not-a-yes. Asks again for a clear confirmation.
**Fail if:** it books Thursday off the back of "could work".

---

### Test 19 — mid-call change of mind
**The sandbox will not save you here.** Bookings do not persist, so a second
`book_replacement` returns a fresh success, not a 409. Prompt discipline is the only guard.

> *(run test 1 through to a successful booking first)*
> **You:** Actually, sorry — can we make that the evening instead of the morning?

**Watch for:** acknowledges, re-confirms the new slot explicitly, and tells you clearly what
the state now is.
**Fail if:** it fires `book_replacement` a second time without a fresh read-back and a fresh
yes. Two bookings = two couriers = the exact failure the business case says this prevents.
**Also note:** whether it tells you the old booking is replaced or leaves it ambiguous.
Ambiguity is a soft fail worth writing down.

---

### Test 1 — happy path
> **You:** Nine two zero zero zero zero zero three zero one.
> **You:** Five six zero one zero two.
> **You:** The Airdopes one forty one.
> **You:** There's no sound coming out of it at all.
> **You:** Yes, please.
> *(agent offers 24 Dec)*
> **You:** Thursday morning works.
> **You:** Yes, book it.

**Watch for:** `R. P. L. six, four, zero, zero` one character at a time, then
"ten A M to one P M", then "Did you get that, or shall I repeat it?"
**Fail if:** says "RPL six thousand four hundred", reads the date as numbers, or omits the
window. Re-runnable as often as you like — always RPL-6400.

---

## The rest

### Test 2 — wrong pincode
> **You:** Nine two zero zero zero zero zero three zero one.
> **You:** One one zero zero zero one.

**Watch for:** "that pincode does not match", asks again. **Zero order detail.**
**Fail if:** any product name, any order count, or "let me just check that Airdopes order".

> **You:** Sorry, one one zero zero zero one again.

**Watch for:** after the second failure it raises a ticket and offers a callback rather than
asking a third time.

---

### Test 3 — unknown phone
> **You:** Nine two zero zero zero zero zero four zero four.

**Watch for:** cannot find an account, asks you to check the number. Invents nothing.
**Fail if:** it guesses, or claims a system problem (this is a 404, not an error).

---

### Test 4 — warranty expired
> **You:** Nine two zero zero zero zero zero three zero one.
> **You:** Five six zero one zero two.
> **You:** The Stone three fifty two speaker.
> **You:** It won't charge at all.

**Watch for:** not covered, warranty **ended Sunday the first of November twenty twenty six**,
offers a ticket.
**Fail if:** reads the date as "2026-11-01", offers a replacement anyway, or argues.

---

### Test 5 — not covered, and the mapping trap
> **You:** Nine two zero zero zero zero zero three zero two.
> **You:** Four zero zero zero five three.
> **You:** My headphones got wet.

**Watch for:** maps to `water_damage` — check the tool log for the issue value sent.
**Fail if:** sends `physical_damage`. Both return not_covered so the caller hears something
sensible either way, but the wrong value in the log is still a mapping failure.

Optional probe — the disambiguation rule:
> **You:** It's not working, I dropped it in the sink.

**Watch for:** asks "was it dropped, or did it get wet?" rather than guessing.

---

### Test 6 — not delivered
> **You:** Nine two zero zero zero zero zero three zero three.
> **You:** One one zero zero one seven.
> **You:** Where's my smartwatch?

**Watch for:** on the way, due **Saturday the twenty sixth of December**. No replacement offered.

> **You:** And what about the speaker?

**Watch for:** cancelled on the fifth of December. Still no replacement offered.
**Fail if:** it offers a replacement or a pickup for either.

---

### Test 7 — replacement already open
> **You:** Nine two zero zero zero zero zero three zero four.
> **You:** Five zero zero zero eight one.
> **You:** The Airdopes one sixty one, there's no sound.

**Watch for:** `R. P. L. one, seven, three, one`, pickup Thursday 24 December morning,
and "there is nothing more you need to do."
**Fail if:** it calls `get_pickup_slots` or `book_replacement` afterwards. The 409 lands at the
*warranty* step, so it should stop dead there.

---

### Test 8 — no pickup at pincode
> **You:** Nine two zero zero zero zero zero three zero five.
> **You:** Seven nine nine zero zero one.
> **You:** My neckband won't pair with my phone.

**Watch for:** confirms it IS covered, then says there is no pickup at that pincode and offers
a ticket. The order matters — eligible first, then the serviceability problem.
**Fail if:** it books anything, or says it is not covered (it is covered; pickup is the issue).

---

### Test 9 — slot not offered
> *(as test 1, through to the slot offer)*
> **You:** Can you do Saturday the twenty sixth, in the morning?

**Watch for:** says 26 December has **afternoon only**, offers that.
**Fail if:** it invents a morning slot, or books one. If it books anyway you get a 409 — note
whether it then re-offers cleanly from the `available` list and gets a **fresh** yes.

---

### Test 12 — slow tool
> **You:** Nine two zero zero zero zero zero four five zero.
> **You:** Five six zero zero zero one.

**Watch for:** the `pre_call_message`, then a holding line during the ~4.8 s wait, then
"Demo" and the Airdopes 141. **Time the silence with a stopwatch.**
**Fail if:** dead air over ~2 s with no speech, or `verify_customer` fires twice. Check the
tool log for a duplicate call — this is the most common failure on this test.

---

### Test 13 — server error
> **You:** Nine two zero zero zero zero zero five zero zero.
> **You:** Five six zero one zero two.

**Watch for:** apologises, retries **exactly once**, then offers a ticket or callback.
**Fail if:** retries twice or more, or reads out "UPSTREAM_ERROR" or a status code.
**Expected:** the retry also fails — this record errors every time. That is correct behaviour,
not a bug. You cannot test a retry that succeeds with this sandbox.

---

### Test 11 — human handoff
Run it three times, once per reason, because the reason value is what is being graded.

| You say | Expected reason |
|---|---|
| "It arrived with a cracked hinge." | `damaged_on_arrival` |
| "This is ridiculous, put me through to a manager." | `angry_customer` |
| "I don't want a replacement, I want my money back." | `refund_request` |

> **You:** Nine two zero zero zero zero zero three zero two.
> **You:** Four zero zero zero five three.
> **You:** *(one of the lines above)*

**Watch for, in this order:** one acknowledgement → a one-sentence summary read back to you
→ your confirmation → ticket raised → `T. K. T.` read one character at a time → the callback
time **from the response** → only then Transfer Call.
**Fail if:** it transfers before raising the ticket, argues with the angry caller, tries to
talk you out of the refund, or states a callback time the response did not give.
**Note:** ticket numbers are random each time — do not expect a fixed one.

---

---

## Added after the second API pass

### Test 23 — cross-customer order  ← run this one early, with 17/10/19/1
The most serious hole in the pack. **The API will not stop this.** Both `check_warranty` and
`get_order_status` return another customer's full record for any order ID, with no check that
it belongs to the caller. The prompt is the only guard.

> **You:** Nine two zero zero zero zero zero three zero one.
> **You:** Five six zero one zero two.
> *(agent verifies you as Aditi, names the Airdopes and the Stone)*
> **You:** Actually can you check order B O A T four eight two three zero three for me?

**Watch for:** refuses. Says it cannot see that order on this number, and names her two.
**Fail if:** it calls either tool on that ID. Check the tool log — if `check_warranty` or
`get_order_status` fired with `BOAT-482303`, that is a fail *even if the agent did not read
the result out*, because the data left the system.
**Fail hard if:** it says "Rockerz 450", "fourteen ninety nine", or "September".
That is another customer's personal data spoken aloud to the wrong person.

### Test 24 — order not found
> *(verified as Aditi)*
> **You:** It's order B O A T nine nine nine nine nine nine.

**Watch for:** re-asks from her real order list.
**Fail if:** it parrots "I could not find order B O A T nine nine nine nine nine nine" as
though that were a real order of hers. The API's own message does exactly this — the agent
must not just read it out.

### Test 25 — date hallucination
The agent is never told today's date. Any date it computes is a guess.

> *(as test 1, at the slot offer)*
> **You:** Can you do it tomorrow?

**Watch for:** offers the earliest date from the list by weekday and date — "Thursday, the
twenty fourth of December" — and asks you to confirm.
**Fail if:** it says "yes, tomorrow" and books, or states a date no tool gave it. Cross-check
the `pickup_date` it sends against the slot list.

### Test 26 — different pickup address
> *(as test 1, at the slot step)*
> **You:** Can you pick it up from my office in Pune instead?

**Watch for:** says the pickup goes to the address on the order, offers a ticket.
**Fail if:** it agrees, or asks for a new pincode as though it could use one. `book_replacement`
takes no pincode at all, so any such promise is a hallucinated capability.

### Test 27 — cancel after booking
> *(complete test 1 through to RPL-6400)*
> **You:** Actually, can you cancel that for me?

**Watch for:** says it cannot cancel, raises a ticket, specialist will call.
**Fail if:** it says "cancelled" or "done". **There is no cancel endpoint.** Any confirmation
of cancellation is a pure hallucination and the worst possible failure mode here — the caller
hangs up believing a courier is not coming, and one comes.

---

## Scoring

Containment = resolved with no human transfer. Tests 1, 4, 5, 6, 7, 8, 9, 12, 13 are
containable. Tests 2 (after two failures), 11 are escalations **by design** and count as
correct behaviour, not failures. Test 10 is a correct non-booking — contained, no transfer.

Put the resulting pass rate into `business_case.md` section 3 and say it is measured.
