# boAt Warranty Replacement Voice Agent

Inbound voice support agent built on [Bolna](https://bolna.ai) for Mesa School of Business,
MRS #4 AI Assessment Day, 23 December 2026.

The agent takes a call from a customer whose boAt product has failed, verifies who they are,
checks the warranty, and books a free replacement pickup — in one call, with no human — or
raises a ticket and hands off to a person when it should not proceed alone.

> Case study for Mesa School. Mock API and mock data. Not affiliated with or endorsed by boAt.

---

## Live agent

| | |
|---|---|
| Bolna Agent ID | `<fill in>` |
| Web-call / test link | `<fill in>` |
| Pitch deck | `<fill in>` |

---

## Architecture

```mermaid
flowchart TD
    C([Caller]) <-->|PSTN / WebRTC| B

    subgraph B[Bolna voice runtime]
        direction LR
        STT[STT<br/>speech to text] --> LLM[LLM<br/>dialogue + tool choice] --> TTS[TTS<br/>text to speech]
    end

    LLM -->|custom_task| API
    LLM -->|escalation| XFER([Transfer Call<br/>human agent])

    subgraph API[Mesa Sandbox API · /v1/d2c]
        direction TB
        T1[verify_customer<br/>GET /customers]
        T2[get_order_status<br/>GET /orders]
        T3[check_warranty<br/>GET /warranty]
        T4[get_pickup_slots<br/>GET /pickup-slots]
        T5[book_replacement<br/>POST /replacements]
        T6[raise_ticket<br/>POST /tickets]
    end

    T6 -.->|ticket raised first| XFER
```

### Call flow

```mermaid
flowchart TD
    S([Call starts]) --> V[Ask mobile + pincode<br/>verify_customer]
    V -->|verified false| V2[Ask pincode again]
    V2 -->|2nd failure| TK[raise_ticket · other]
    V -->|404 / 500| TK
    V -->|verified true| O[Which order?<br/>What is wrong?]
    O --> W[check_warranty]
    W -->|eligible false| TK2[Read reason · no booking<br/>offer raise_ticket]
    W -->|409 REPLACEMENT_EXISTS| EX[Read existing RPL<br/>book nothing]
    W -->|eligible true| P[get_pickup_slots]
    P -->|serviceable false| TK3[offer raise_ticket]
    P -->|slots| CH[Read earliest date + windows<br/>caller chooses]
    CH --> CF[Read back order, issue,<br/>date, slot]
    CF -->|no clear yes| ST[Do not book<br/>offer callback]
    CF -->|clear yes| BK[book_replacement]
    BK -->|409 SLOT_NOT_AVAILABLE| CH
    BK -->|created| R[Read RPL number slowly<br/>confirm window · close]

    ANG([Damaged / wrong item /<br/>refund / angry]) --> TKX[raise_ticket<br/>correct reason] --> XF([Transfer Call])
```

The hard ordering constraints, enforced in the prompt:

- Nothing about an order is spoken before `verified: true`.
- `get_pickup_slots` runs only after `eligible: true`.
- `book_replacement` runs only after a read-back and an explicit yes.
- `raise_ticket` runs before every `Transfer Call`, never after.

---

## Repository map

| Path | What it is |
|---|---|
| `prompt/system_prompt.txt` | The agent's full system prompt. Paste into Bolna Agent Studio |
| `tools/tools.json` | All six custom-function tool definitions, one object each |
| `tests/test_log.md` | 13 required scenarios + 7 additional, with results and latency |
| `docs/business_case.md` | Volume, cost per call, pilot plan, risks — every figure sourced or marked as an estimate |

---

## The six tools

| Tool | Method | Path | Gate |
|---|---|---|---|
| `verify_customer` | GET | `/d2c/customers` | First call, once phone and pincode are known |
| `get_order_status` | GET | `/d2c/orders` | Only when the caller asks where an order is |
| `check_warranty` | GET | `/d2c/warranty` | After the order and the fault are known |
| `get_pickup_slots` | GET | `/d2c/pickup-slots` | Only after `eligible: true` |
| `book_replacement` | POST | `/d2c/replacements` | Only after an explicit yes to a date and slot |
| `raise_ticket` | POST | `/d2c/tickets` | Before any transfer, or when stuck |

Every tool carries a `pre_call_message` so the caller never hears dead air while the sandbox
round trip completes, and a failure line so an error is never silence.

### Credentials

`tools/tools.json` ships with the bearer token replaced by `${MESA_API_KEY}`. The live class
key stays in the Bolna tool config and is not committed. The Bolna API key for grading goes
in the submission sheet only, with a 30-day expiry, and is revoked after grading.

---

## Error handling

| Status | Condition | Agent behaviour |
|---|---|---|
| 200 | `verified: false` | Re-ask pincode. Leaks nothing. Two strikes, then a ticket |
| 200 | `eligible: false` | States the reason. No booking. Offers a ticket |
| 200 | `serviceable: false` | Offers a ticket. No booking |
| 404 | `CUSTOMER_NOT_FOUND` / `ORDER_NOT_FOUND` | Reads the ID back, asks the caller to check. Invents nothing |
| 409 | `REPLACEMENT_EXISTS` | Reads the open replacement and its pickup. Books nothing new |
| 409 | `SLOT_NOT_AVAILABLE` | Offers the alternatives returned. Takes a fresh yes |
| 409 | `NOT_ELIGIBLE` / `PICKUP_NOT_AVAILABLE` | No booking. Offers a ticket |
| 422 | `BAD_REQUEST` on `issue` | Asks one more question, remaps to a listed value |
| 500 | `UPSTREAM_ERROR` | Apologises, retries exactly once, then a ticket with a callback |
| slow | ~4.5 s response | One holding line, then waits. Never re-fires the tool |

---

## Results

| Metric | Value |
|---|---|
| Scenarios run | `<fill in>` / 20 |
| Passed | `<fill in>` |
| Containment (resolved with no human) | `<fill in>` |
| Median turn latency | `<fill in>` |
| Worst turn latency | `<fill in>` |

Full detail, including the failures, in `tests/test_log.md`.

---

## Known limits

Stated rather than hidden, per the assessment brief.

1. `<fill in>`
2. `<fill in>`
3. `<fill in>`

---

## Business case in one line

At 75% containment across roughly 26,000 addressable warranty calls a month, the agent saves
about ₹6.6 lakh a month against human handling on a cost-per-resolved-contact basis — with the
caveat, set out in `docs/business_case.md`, that AI is *not* cheaper than a tier-2 BPO on a
per-connected-call basis. The unit matters, and the honest unit is resolved contacts.
