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

# z/OS notes:
# - the fuzzer runs forever once started; run under timeout and
#   check that (a) it produced monitor output, (b) it found the artificial
#   bug (panic message).
# - system grep has no -a option (FSUMA930) -- use fgrep on the
#   output file directly.
# - after FINDING the bug, the z/OS crash-reporting path currently
#   aborts with a panic-in-panic (serde_anymap) -- the abort happens
#   AFTER the find, so it is success for our purposes.
timeout 60 "${BIN}" > "${OUT}" 2>&1
RC=$?

# pure-shell scan (the framework check shell has a restricted PATH;
# the shell reads tagged files transparently, unlike external grep)
FOUND=0; CASES=0
while IFS= read -r _line; do
  case "${_line}" in
    *Testcase*) CASES=1;;
    *"Artificial bug triggered"*) FOUND=1;;
  esac
done < "${OUT}"

if [ "${CASES}" = 1 ] && [ "${FOUND}" = 1 ]; then
  echo "SMOKE_TOTAL=1 ok"
  rm -rf "${TMP}"
  exit 0
fi

echo "SMOKE_TOTAL=1 fail: fuzzer did not find the artificial bug (rc=${RC})"
echo "--- output ---"
head -20 "${OUT}"
rm -rf "${TMP}"
exit 1
