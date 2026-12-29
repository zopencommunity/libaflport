#!/bin/sh
# Smoke test for the libafl port (libafl-baby-fuzzer).
#
# The baby fuzzer fuzzes a harness with an artificial bug (panics when the
# input starts with "abc"). Success = the fuzzer runs, grows the corpus and
# FINDS THE BUG (process aborts with "Artificial bug triggered").
#
# Prints "SMOKE_TOTAL=1 ok" on success.

BIN="${1:-./libafl-baby-fuzzer}"
[ -x "${BIN}" ] || { echo "SMOKE_TOTAL=1 fail: binary not found: ${BIN}"; exit 1; }

TMP=$(mktemp -d)
OUT="${TMP}/out"
touch "${OUT}"
chtag -b "${OUT}"

# z/OS note: the fuzzer runs forever once started; run under timeout and
# check that (a) it produced monitor output, (b) it found the artificial
# bug (panic message) and aborted.
timeout 60 "${BIN}" > "${OUT}" 2>&1
RC=$?

if grep -aq "Testcase" "${OUT}" && grep -aq "Artificial bug triggered" "${OUT}"; then
  echo "SMOKE_TOTAL=1 ok"
  rm -rf "${TMP}"
  exit 0
fi

echo "SMOKE_TOTAL=1 fail: fuzzer did not find the artificial bug (rc=${RC})"
echo "--- output ---"
head -20 "${OUT}"
rm -rf "${TMP}"
exit 1
