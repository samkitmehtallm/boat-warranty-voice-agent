# One pager — boAt warranty replacement agent

The three files the exam asks for, together in one folder.

| File | What it is |
|---|---|
| `system_prompt.txt` | The agent prompt, as deployed to Bolna |
| `tools.json` | All six tool definitions. **The class key is not here** — deck p6 says do not post it on GitHub. `api_token` carries `MESA_KEY_PLACEHOLDER`; put the real key in `~/.mesa_key` |
| `test_log.md` | 27 eval cases, split into API layer (verified) and voice layer |

**Use case** — boAt, consumer audio. Inbound warranty calls. Rhea verifies the caller on
mobile + pincode, checks the warranty, and books a free replacement pickup in one call.

**Bolna agent** — `96b294e5-53ee-401a-aa9b-6c188ad189db`, "boAt Warranty - Replacements".
Created through the Bolna v2 API, not the dashboard; `../create_agent.py` rebuilds it.

**Six tools** — verify_customer, get_order_status, check_warranty, get_pickup_slots,
book_replacement, raise_ticket. Four GET, two POST. Every one carries a `pre_call_message`.

**What testing found before the agent was built** (full detail in `../api_findings.md`):

1. Both POST tools were missing `Content-Type` — a form-encoded body 422s. Silent trap: every
   GET works, so the first thing to break would have been the booking itself.
2. The prompt contradicted itself — Rule 5 said "say the tool's message", Step 5 said "don't
   read every slot", and the slots message *is* every slot.
3. The order endpoints are not scoped to the caller. Any order ID returns its full record
   regardless of who is on the phone. The prompt is the only guard.
4. Bookings do not persist, so nothing server-side prevents a double booking.
5. The predicted `raise_ticket` 422 does not exist — tested three ways, all return 200.

**Evidence** — `../verify_api.sh` runs 45 assertions against the live sandbox in about ten
seconds. All 45 pass. API median 175 ms, p95 357 ms.

**Not yet measured** — every voice-layer number. Containment and voice p95 need the calls.
