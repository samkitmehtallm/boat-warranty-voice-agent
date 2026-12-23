#!/usr/bin/env bash
# Regression harness for the boAt warranty sandbox.
# Re-run this before the graded voice run. If the sandbox has drifted, you want to
# find out here and not halfway through call 7.
#
#   ./verify_api.sh              full run, includes POSTs (creates ticket records)
#   ./verify_api.sh --read-only  GETs only, creates nothing

B="https://api-production-ace1b4c4.up.railway.app/v1/d2c"
MESA_KEY="${MESA_API_KEY:-$(cat ~/.mesa_key 2>/dev/null)}"
[ -z "$MESA_KEY" ] && { echo "No sandbox key. Put it in ~/.mesa_key or export MESA_API_KEY."; exit 2; }
A="Authorization: Bearer $MESA_KEY"
PASS=0; FAIL=0; TIMES=()
RO=0; [ "$1" = "--read-only" ] && RO=1

r=$'\e[31m'; g=$'\e[32m'; y=$'\e[33m'; n=$'\e[0m'

# check <label> <expected_http> <method> <path> <body|-> <expected substrings...>
check(){
  local label="$1" ehttp="$2" method="$3" path="$4" body="$5"; shift 5
  local out code ms ok=1
  if [ "$method" = GET ]; then
    out=$(curl -s -w $'\n%{http_code} %{time_total}' -H "$A" "$B/$path")
  else
    out=$(curl -s -w $'\n%{http_code} %{time_total}' -X POST -H "$A" \
          -H "Content-Type: application/json" -d "$body" "$B/$path")
  fi
  local tail=$(printf '%s' "$out" | tail -1)
  local json=$(printf '%s' "$out" | sed '$d')
  code=${tail%% *}; ms=$(awk "BEGIN{printf \"%.0f\", ${tail##* }*1000}")
  TIMES+=("$ms")

  [ "$code" = "$ehttp" ] || { ok=0; local why="HTTP $code, wanted $ehttp"; }
  for want in "$@"; do
    case "$json" in *"$want"*) ;; *) ok=0; why="missing: $want";; esac
  done

  if [ $ok = 1 ]; then
    PASS=$((PASS+1)); printf "${g}  ok${n}  %-44s %4sms\n" "$label" "$ms"
  else
    FAIL=$((FAIL+1)); printf "${r}FAIL${n}  %-44s %4sms  ${r}%s${n}\n" "$label" "$ms" "$why"
    printf "      %s\n" "$(printf '%s' "$json" | cut -c1-150)"
  fi
}

echo; echo "verify_customer"
check "happy path 301"        200 GET "customers?phone=9200000301&pincode=560102" - '"verified":true' 'Aditi Menon' 'BOAT-482301' 'BOAT-482302'
check "wrong pincode"         200 GET "customers?phone=9200000301&pincode=110001" - '"verified":false'
check "wrong pincode: no leak" 200 GET "customers?phone=9200000301&pincode=110001" - '"verified":false'
check "unknown phone 404"     404 GET "customers?phone=9200000404&pincode=560102" - 'CUSTOMER_NOT_FOUND' '"found":false'
check "302 Rajesh"            200 GET "customers?phone=9200000302&pincode=400053" - 'Rajesh Nair' 'Rockerz 450'
check "303 Pooja"             200 GET "customers?phone=9200000303&pincode=110017" - 'Pooja Iyer' '"in_transit"' '"cancelled"'
check "304 Imran"             200 GET "customers?phone=9200000304&pincode=500081" - 'Imran Shaikh' 'Airdopes 161'
check "305 Karan"             200 GET "customers?phone=9200000305&pincode=799001" - 'Karan Bhatia' 'Rockerz 255 Pro Plus'
check "500 upstream error"    500 GET "customers?phone=9200000500&pincode=560102" - 'UPSTREAM_ERROR'

echo; echo "check_warranty"
check "T1 eligible"           200 GET "warranty?order_id=BOAT-482301&issue=no_sound" - '"eligible":true' '2027-06-09'
check "T4 warranty_expired"   200 GET "warranty?order_id=BOAT-482302&issue=not_charging" - 'warranty_expired' '2026-11-01' '1 November 2026'
check "T5 water not_covered"  200 GET "warranty?order_id=BOAT-482303&issue=water_damage" - 'not_covered' 'water damage'
check "T5b phys not_covered"  200 GET "warranty?order_id=BOAT-482303&issue=physical_damage" - 'not_covered' 'physical damage'
check "T6 not_delivered"      200 GET "warranty?order_id=BOAT-482304&issue=no_sound" - 'not_delivered'
check "T7 REPLACEMENT_EXISTS" 409 GET "warranty?order_id=BOAT-482305&issue=no_sound" - 'REPLACEMENT_EXISTS' 'RPL-1731' '2026-12-24' 'morning'
check "T8 eligible bt"        200 GET "warranty?order_id=BOAT-482306&issue=bluetooth_pairing" - '"eligible":true'
check "T21 bad issue 422"     422 GET "warranty?order_id=BOAT-482301&issue=broken_hinge" - 'BAD_REQUEST' '"field":"issue"'
check "T18 bare digits"       200 GET "warranty?order_id=482301&issue=no_sound" - 'BOAT-482301' '"eligible":true'

echo; echo "get_pickup_slots"
check "560102 serviceable"    200 GET "pickup-slots?pincode=560102" - '"serviceable":true' '2026-12-24' '10 AM to 1 PM'
check "26 Dec = afternoon only" 200 GET "pickup-slots?pincode=560102" - '{"date":"2026-12-26","slot":"afternoon"'
check "799001 not serviceable" 200 GET "pickup-slots?pincode=799001" - '"serviceable":false' '"slots":[]'

echo; echo "scoping and normalisation"
check "NO SCOPING: 482303 leaks"  200 GET "orders?order_id=BOAT-482303" - 'Rockerz 450' '1499'
check "NO SCOPING: warranty too"  200 GET "warranty?order_id=BOAT-482303&issue=no_sound" - '"eligible":true'
check "T24 ORDER_NOT_FOUND"       404 GET "warranty?order_id=BOAT-999999&issue=no_sound" - 'ORDER_NOT_FOUND'
check "phone +91 tolerated"       200 GET "customers?phone=%2B919200000301&pincode=560102" - '"phone":"9200000301"'
check "phone 91 tolerated"        200 GET "customers?phone=919200000301&pincode=560102" - '"phone":"9200000301"'
check "pincode space tolerated"   200 GET "customers?phone=9200000301&pincode=560%20102" - '"verified":true'
check "order lowercase tolerated" 200 GET "warranty?order_id=boat-482301&issue=no_sound" - 'BOAT-482301'
check "issue uppercase tolerated" 200 GET "warranty?order_id=BOAT-482301&issue=NO_SOUND" - '"issue":"no_sound"'
check "battery_drain covered"     200 GET "warranty?order_id=BOAT-482301&issue=battery_drain" - '"eligible":true'
check "unknown pincode = service" 200 GET "pickup-slots?pincode=999999" - '"serviceable":true'

echo; echo "get_order_status"
check "T6 watch in transit"   200 GET "orders?order_id=BOAT-482304" - '"in_transit"' '2026-12-26'
check "T6 speaker cancelled"  200 GET "orders?order_id=BOAT-482307" - '"cancelled"' '2026-12-05'

echo; echo "book_replacement"
check "T9 SLOT_NOT_AVAILABLE" 409 POST replacements '{"order_id":"BOAT-482301","issue":"no_sound","pickup_date":"2026-12-26","slot":"morning"}' 'SLOT_NOT_AVAILABLE' '"available"'
check "NOT_ELIGIBLE"          409 POST replacements '{"order_id":"BOAT-482302","issue":"not_charging","pickup_date":"2026-12-24","slot":"morning"}' 'NOT_ELIGIBLE' 'warranty_expired'
check "PICKUP_NOT_AVAILABLE"  409 POST replacements '{"order_id":"BOAT-482306","issue":"bluetooth_pairing","pickup_date":"2026-12-24","slot":"morning"}' 'PICKUP_NOT_AVAILABLE'
check "T7 exists on book"     409 POST replacements '{"order_id":"BOAT-482305","issue":"no_sound","pickup_date":"2026-12-24","slot":"morning"}' 'REPLACEMENT_EXISTS' 'RPL-1731'
check "T22 bad date 422"      422 POST replacements '{"order_id":"BOAT-482301","issue":"no_sound","pickup_date":"24-12-2026","slot":"morning"}' 'BAD_REQUEST' '"field":"pickup_date"'
check "T1 books RPL-6400"     200 POST replacements '{"order_id":"BOAT-482301","issue":"no_sound","pickup_date":"2026-12-24","slot":"morning"}' 'RPL-6400' '10 AM to 1 PM'
check "booking did NOT persist" 200 GET "warranty?order_id=BOAT-482301&issue=no_sound" - '"eligible":true'

if [ $RO = 0 ]; then
echo; echo "raise_ticket  (creates records)"
check "T20 order_id omitted"  200 POST tickets '{"phone":"9200000302","reason":"other","summary":"harness: omitted"}' '"created":true' '"order_id":null'
check "T20 literal placeholder" 200 POST tickets '{"phone":"9200000302","reason":"other","summary":"harness: literal","order_id":"%(order_id)s"}' '"created":true' '"order_id":null'
check "T20 string unknown"    200 POST tickets '{"phone":"9200000302","reason":"other","summary":"harness: unknown","order_id":"unknown"}' '"created":true' '"order_id":null'
check "T11 damaged -> P1"     200 POST tickets '{"phone":"9200000302","reason":"damaged_on_arrival","summary":"harness: damaged","order_id":"BOAT-482303"}' '"created":true' '"priority":"P1"'
check "bad reason 422"        422 POST tickets '{"phone":"9200000302","reason":"shouting","summary":"harness","order_id":"unknown"}' 'BAD_REQUEST' '"field":"reason"'
else
echo; echo "${y}raise_ticket POSTs skipped (--read-only)${n}"
fi

echo
printf '%s\n' "${TIMES[@]}" | sort -n | awk '
  {a[NR]=$1; s+=$1}
  END{
    p95 = a[int(NR*0.95 + 0.999)]
    printf "API latency, n=%d   median %dms   p95 %dms   worst %dms   mean %dms\n", NR, a[int((NR+1)/2)], p95, a[NR], s/NR;
    slow=0; for(i=1;i<=NR;i++) if(a[i]>1000) slow++;
    printf "                     over 1s: %d   (rubric wants p95 from Bolna call logs too - this is the API share only)\n", slow
  }'
echo
if [ $FAIL -eq 0 ]; then
  printf "${g}%d passed, 0 failed — sandbox matches api_findings.md${n}\n\n" "$PASS"; exit 0
else
  printf "${r}%d passed, %d FAILED — sandbox has drifted, re-check api_findings.md${n}\n\n" "$PASS" "$FAIL"; exit 1
fi
