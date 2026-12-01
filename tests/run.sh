#!/bin/bash
# Runs the leak check (tests/leaks.sh, DESIGN B.3) and every tests/test_*.sh. Exit 0 only if all
# pass. Nothing outside a scratch folder under $TMPDIR is touched: every outside command (curl, gh,
# xcode-select, dscl, ...) is a stub.
cd "$(dirname "$0")" || exit 1
rc=0
echo "== leaks.sh"
/bin/bash leaks.sh || rc=1
# B-34: the internal-name check needs the two secrets; CI has them (names.yml), a local run usually not.
if [ -n "${VPCC_LEAK_LIST:-}" ] && [ -n "${VPCC_INSTALL_NAMES:-}" ]; then
  echo "== names.sh"; /bin/bash names.sh || rc=1
else echo "== names.sh skipped (no VPCC_LEAK_LIST / VPCC_INSTALL_NAMES; CI runs it)"; fi
for f in test_*.sh; do
  echo "== $f"
  /bin/bash "$f" || rc=1
done
[ $rc -eq 0 ] && echo "ALL PASSED" || echo "SOME TESTS FAILED"
exit $rc
