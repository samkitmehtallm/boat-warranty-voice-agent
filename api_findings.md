# Sandbox API — verified behaviour

All rows below were executed directly against the sandbox on 23 December 2026, before any
voice testing. This is the evidence base for the prompt and for the test log. Latency is the
raw API round trip only — it does not include STT, LLM or TTS.

## Endpoint behaviour confirmed

| Call | Input | Result | HTTP | API ms |
|---|---|---|---|---|
| verify_customer | 9200000301 / 560102 | verified true, Aditi Menon, 2 orders | 200 | 344 |
| verify_customer | 9200000301 / 110001 | verified false, no order detail leaked | 200 | 191 |
| verify_customer | 9200000404 | CUSTOMER_NOT_FOUND, found false | 404 | 170 |
| verify_customer | 9200000302 / 400053 | Rajesh Nair, Rockerz 450 | 200 | 150 |
| verify_customer | 9200000303 / 110017 | Pooja Iyer, Wave Call 2 + Stone 1200 | 200 | 161 |
| verify_customer | 9200000304 / 500081 | Imran Shaikh, Airdopes 161 | 200 | 155 |
| verify_customer | 9200000305 / 799001 | Karan Bhatia, Rockerz 255 Pro Plus | 200 | 213 |
| verify_customer | 9200000450 / 560001 | verified true, Demo Test | 200 | **4831** |
| verify_customer | 9200000500 / 560102 | UPSTREAM_ERROR | 500 | 159 |
| check_warranty | 482301 no_sound | eligible true, till 2027-06-09 | 200 | 174 |
| check_warranty | 482302 not_charging | eligible false, warranty_expired, ended 2026-11-01 | 200 | 183 |
| check_warranty | 482303 water_damage | eligible false, not_covered | 200 | 185 |
| check_warranty | 482303 physical_damage | eligible false, not_covered, different wording | 200 | 162 |
| check_warranty | 482304 no_sound | eligible false, not_delivered | 200 | 149 |
| check_warranty | 482305 no_sound | REPLACEMENT_EXISTS, RPL-1731, 24 Dec morning | 409 | 156 |
| check_warranty | 482306 bluetooth_pairing | eligible true | 200 | 144 |
| check_warranty | 482301 issue=broken_hinge | BAD_REQUEST, field issue | 422 | 167 |
| get_pickup_slots | 560102 | serviceable true, 6 slots over 3 dates | 200 | 292 |
| get_pickup_slots | 400053 | serviceable true, same 6 slots | 200 | 185 |
| get_pickup_slots | 799001 | serviceable false, empty list | 200 | 180 |
| get_order_status | 482304 | in_transit, due 2026-12-26 | 200 | 190 |
| get_order_status | 482307 | cancelled on 2026-12-05 | 200 | 170 |
| book_replacement | 482301 24 Dec morning | created, **RPL-6400**, 10 AM to 1 PM | 200 | 165 |
| book_replacement | 482301 26 Dec morning | SLOT_NOT_AVAILABLE + available list | 409 | 154 |
| book_replacement | 482302 | NOT_ELIGIBLE, warranty_expired | 409 | 214 |
| book_replacement | 482306 | PICKUP_NOT_AVAILABLE | 409 | 193 |
| book_replacement | 482305 | REPLACEMENT_EXISTS, RPL-1731 | 409 | 285 |
| book_replacement | pickup_date 24-12-2026 | BAD_REQUEST, field pickup_date | 422 | 182 |
| raise_ticket | reason damaged_on_arrival | TKT created, priority P1 | 200 | 184 |
| raise_ticket | reason shouting | BAD_REQUEST, field reason | 422 | 462 |

Excluding the deliberate 9200000450 slow record, every call returned between 144 ms and
462 ms, median about 183 ms. The API is not the latency risk; STT, LLM and TTS are.

## Finding 1 — the raise_ticket order_id warning in tools.json is wrong

`tools.json` carries a `_warning` predicting a 422 when Bolna posts the literal
`%(order_id)s` placeholder, and applies a workaround: make `order_id` required and tell the
model to send the string `unknown`. Three calls were made to test this:

| order_id sent | Result |
|---|---|
| omitted entirely | 200, ticket created, `order_id: null` |
| literal `%(order_id)s` | 200, ticket created, `order_id: null` |
| the string `unknown` | 200, ticket created, `order_id: null` |

There is no 422. The API accepts all three and normalises every one to null. The predicted
failure does not exist, so the workaround is unnecessary. It is also mildly harmful: forcing
`order_id` to be required pushes the model to put something in a field it has no value for,
on a call that is already the stressed path — an angry caller or a failed verification.
`order_id` has been made optional in the corrected tools file, with the `unknown` fallback
kept in the description as a harmless belt-and-braces.

Test 20 therefore passes, and it passes for a different reason than the log anticipated.

## Finding 2 — the prompt contradicts itself on pickup slots

This is a real prompt defect, not an API one.

- ABSOLUTE RULE 5 says every tool response has a `message` written for speech: *say it*.
- Step 5 says do **not** read out every slot; offer the earliest date and its windows first.

The `get_pickup_slots` message field is:

> "We can pick up on Thursday, 24 December in the morning or afternoon or evening, Saturday,
> 26 December in the afternoon and Monday, 28 December in the morning or evening. Which day
> and time suit you?"

That is all six slots in one breath. Obeying Rule 5 breaks Step 5, and obeying Step 5 breaks
Rule 5. On a phone call the Rule 5 reading is clearly worse — it is a 40-word sentence
carrying six options the caller cannot hold in their head. The corrected prompt names
`get_pickup_slots` as the single explicit exception to Rule 5 rather than leaving the model
to arbitrate between two absolute-sounding instructions.

The same conflict does not arise anywhere else: every other `message` is one or two sentences.

## Finding 3 — bookings do not persist, so the happy path is re-runnable

After `book_replacement` returned RPL-6400 for BOAT-482301, an immediate `check_warranty` on
the same order still returned `eligible: true` rather than `REPLACEMENT_EXISTS`.

Two consequences:
1. Test 1 can be re-run on live voice calls as many times as needed. It always yields RPL-6400.
2. RPL-1731 on BOAT-482305 is a seeded fixture for test 7, not state left behind by a booking.

Replacement IDs are deterministic per order. Ticket IDs are not — four tickets raised in
sequence returned TKT-5277, TKT-8076, TKT-3597 and TKT-1026, so the test log must not assert
a specific ticket number.

## Finding 4 — order IDs may be sent as bare digits

`check_warranty?order_id=482301` returns the same payload as `BOAT-482301`, normalised back
to the full form. Test 18 passes at the API layer; the open question is purely whether STT
captures the digits correctly on a live call.

## Finding 5 — issue mapping does not change eligibility for damage, but does change wording

`physical_damage` and `water_damage` on BOAT-482303 both return `not_covered`, with different
spoken reasons ("physical damage is not covered" / "water damage is not covered"). Guessing
between them cannot cause a wrong booking, but it does put a wrong sentence in the caller's
ear. The disambiguating question in Step 3 is still worth keeping.

## Finding 6 — ticket priority varies by reason

`damaged_on_arrival` returns `priority: P1`; `other` returns `P2`. Callback text was
"within 4 hours" in both cases. The agent must read the callback line from the response
rather than assuming a fixed time, since priority clearly varies.

---

# Second pass — 23 December 2026, edge cases

## Finding 7 — the order tools are not scoped to the verified customer (most serious)

`check_warranty`, `get_order_status` and `book_replacement` take an `order_id` and nothing
else. There is no customer context on any of them. Verified:

| Call | Result |
|---|---|
| `orders?order_id=BOAT-482303` with no Rajesh context | 200, full record: Rockerz 450, ₹1,499, delivered 2026-09-15, warranty to 2027-09-14 |
| `warranty?order_id=BOAT-482303&issue=no_sound` | 200, `eligible:true` |

BOAT-482303 belongs to Rajesh Nair on 9200000302. Neither call required any evidence that the
caller is Rajesh.

So Rule 2 as originally written closed only half the hole. It stopped order detail leaking
*before* verification. It said nothing about a **verified** caller asking after somebody
else's order — and the API will answer that question in full: product, model, price, delivery
date, warranty status. A verified Aditi who says "what about order B O A T four eight two
three zero three" gets Rajesh's details read out to her, and can book a replacement on it.

Rule 2 now states that only the orders returned by *this call's* `verify_customer` may be
touched, and says plainly that the tools will answer for other people's orders so the rule is
the only guard. New test 23 covers it.

One partial mitigation does exist: `book_replacement` takes no pincode and infers the pickup
address from the order, so a booking cannot be redirected to the caller's own address. The
data exposure is the real risk, not theft of goods.

In production this belongs in the API — the order endpoints should require the verified phone
and reject mismatches. Worth naming in the pitch as a known integration requirement, because
it is a one-line server-side fix and it is a genuine privacy exposure, not a cosmetic one.

## Finding 8 — input normalisation is generous, which lowers the STT risk

All of these return the correct record:

| Sent | Normalised to |
|---|---|
| `phone=+919200000301` | 9200000301 |
| `phone=919200000301` | 9200000301 |
| `phone=92000 00301` (embedded space) | 9200000301 |
| `pincode=560 102` | 560102 |
| `order_id=boat-482301` (lowercase) | BOAT-482301 |
| `order_id=482301` (bare digits) | BOAT-482301 |
| `issue=NO_SOUND` (uppercase) | no_sound |

This materially reduces the risk in Known Limit 3. If STT returns "+91 92000 00301" the call
still works. It does not help if STT mishears a *digit*, which remains the real exposure, and
the read-back is still the mitigation for that.

## Finding 9 — an unrecognised pincode returns serviceable, not unserviceable

`pickup-slots?pincode=999999` returns `serviceable:true` with the standard slot list, rather
than `serviceable:false`. 799001 is evidently a specific unserviceable fixture rather than
one of a closed list of serviceable pincodes.

Low risk in flow, because Step 5 requires the pincode to come from `verify_customer` and that
value is always a real one. It matters only if the agent is ever allowed to accept a
caller-supplied pincode for pickup — which the prompt now explicitly forbids under EDGE CASES.

## Finding 10 — ORDER_NOT_FOUND exists and was unhandled

`warranty?order_id=BOAT-999999` returns 404 `ORDER_NOT_FOUND` with the message "I could not
find order B O A T 9 9 9 9 9 9." Note that the message reads the bad number back as though it
were real. The prompt now handles the 404 and tells the agent not to repeat the number back
as a fact, but to re-ask from the caller's own order list.

## Finding 11 — battery_drain is covered

`warranty?order_id=BOAT-482301&issue=battery_drain` returns `eligible:true`. Of the six issue
values, four are covered (no_sound, not_charging, bluetooth_pairing, battery_drain) and two
are never covered (physical_damage, water_damage). The agent must still send the right one,
because the spoken reason differs, but eligibility only turns on the covered/not-covered split.

## Finding 12 — the two POST tools were missing Content-Type

Deck page 17 states that POST tools send `param` as the JSON body and must carry the
Content-Type header. Both POST tools in `tools.json` had `"headers": {}`.

Tested directly:

| Body sent as | Result |
|---|---|
| raw JSON, no Content-Type header | 200, booking created |
| form-encoded (`a=b&c=d`) | **422 `"The body is not valid JSON. Send a JSON object."`** |

So the endpoint parses a JSON body even with no Content-Type, but rejects a form-encoded one
outright. Whether this breaks in Bolna depends on what Bolna sends when the header is absent —
and the deck tells you to set it, which is reason enough. Both `book_replacement` and
`raise_ticket` now carry `"headers": {"Content-Type": "application/json"}`.

This would have been a silent build-time failure: every GET tool works, you run tests 1 to 9
happily, and the first thing that breaks is the actual booking.

## Finding 13 — /v1/health confirms the domain and the sandbox date

`GET /v1/health` needs no key and returns:

```
{"ok":true,"service":"mesa-voice-sandbox","version":"2.0.0",
 "time":"2026-12-23T10:57:52+05:30",
 "packs_open":["clinic","insurance","airline","telecom","bank","d2c"],
 "sandbox_today":{"clinic":"2026-12-16","exam":"2026-12-23"}}
```

Three useful things:

1. Six domain packs share one server. The deck (`deck2-phase2`) documents the **clinic** pack,
   dated 2026-12-16. The boAt work is the **d2c** pack.
2. `sandbox_today` gives the exam pack as **2026-12-23**, which is today. The boAt build is the
   live exam; the clinic deck is method reference, not the assignment.
3. The prompt now states today's date, matching the deck's own starter-prompt pattern, while
   still forbidding the agent from inventing a pickup date rather than copying one.

Run `/v1/health` before any test session. It is the fastest check that the sandbox is up and
needs no key.
