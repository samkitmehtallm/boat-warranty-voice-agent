#!/usr/bin/env bash
# Turn voice-test results into a containment rate and the business-case saving.
#
#   ./score.sh 1 4 5 6 7 8 9 10 12 13     <- list the test numbers that PASSED
#
# Tests 2 and 11 are escalations by design: correct behaviour, not containment failures.
# Test 10 counts as contained — a correct refusal to book resolves the call without a human.

CONTAINABLE="1 4 5 6 7 8 9 10 12 13"
CALLS=26000; HUMAN=95; AI=22

[ $# -eq 0 ] && { echo "usage: ./score.sh <passed test numbers>"; exit 1; }
passed=" $* "
n=0; p=0; fails=""
for t in $CONTAINABLE; do
  n=$((n+1))
  case "$passed" in *" $t "*) p=$((p+1));; *) fails="$fails $t";; esac
done

awk -v p="$p" -v n="$n" -v C="$CALLS" -v H="$HUMAN" -v A="$AI" -v f="$fails" 'BEGIN{
  c=p/n; d=C*c; esc=C-d
  written   = d*H - C*A - esc*H
  corrected = C*H - (C*A + esc*H)
  printf "\n  containment    %d of %d containable tests passed  =  %.1f%%\n", p, n, c*100
  if (f != "") printf "  failed         tests%s\n", f
  printf "\n  calls/month    %d\n  deflected      %d\n  escalated      %d\n", C, d, esc
  printf "\n  MODEL AS WRITTEN IN business_case.md\n"
  printf "    net monthly  Rs %.0f\n    annual       Rs %.1f lakh\n", written, written*12/100000
  printf "\n  CORRECTED (escalations are not a NEW cost - see business_case.md section 3)\n"
  printf "    net monthly  Rs %.0f\n    annual       Rs %.1f lakh\n", corrected, corrected*12/100000
  printf "\n  go/no-go 1   containment >= 70%%   %s\n", (c>=0.70 ? "PASS" : "FAIL -> back to shadow mode")
  printf "  go/no-go 2   no booking without a clear yes: check tests 10 and 19 by hand\n"
  printf "  go/no-go 3   CSAT within 5 pts: not measurable from this test pack\n\n"
}'
