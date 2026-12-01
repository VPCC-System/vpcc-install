#!/bin/bash
# Internal-name check for this public repo (BUILD-PLAN B-34; P8-a, Q4; REV-23). The names come only
# from two secrets, never from this repo:
#   VPCC_LEAK_LIST       the VPCC owner's private leak list (people, company, games, apps, ...)
#   VPCC_INSTALL_NAMES   internal repo and tool names (e.g. a toolkit repo's name)
# Each non-comment line is a fixed string, matched as a whole word, case ignored, in every file git
# tracks. One line per hit: the file and the line number of the list entry, never the value.
# Without either secret the check fails (exit 2): a pull request from a fork gets no secrets, so it is
# red there, never a silent pass.
# Usage: VPCC_LEAK_LIST="$(cat list)" VPCC_INSTALL_NAMES="$(cat names)" bash tests/names.sh [repo]
root="${1:-$(cd "$(dirname "$0")/.." && pwd -P)}"
[ -n "${VPCC_LEAK_LIST:-}" ] && [ -n "${VPCC_INSTALL_NAMES:-}" ] || {
  echo "names: the VPCC_LEAK_LIST and VPCC_INSTALL_NAMES secrets are needed and one is missing, so nothing was checked → the VPCC owner sets them (vpcc's tools/set-leak-secret.sh); a fork's pull request never has them" >&2
  exit 2; }
cd "$root" || exit 2
git rev-parse --git-dir >/dev/null 2>&1 || { echo "names: $root isn't a git repo" >&2; exit 2; }
rc=0
check() {   # <label> <list text>
  local label="$1" n=0 w f
  while IFS= read -r w; do
    n=$((n + 1))
    w="${w%$'\r'}"
    case "$w" in ''|'#'*) continue ;; esac
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      echo "names: $f holds an internal name ($label entry $n)"
      rc=1
    done <<FILES
$(git ls-files -z | xargs -0 grep -I -i -w -F -l -- "$w" 2>/dev/null)
FILES
  done <<LIST
$2
LIST
}
check "private list" "$VPCC_LEAK_LIST"
check "install names" "$VPCC_INSTALL_NAMES"
[ $rc -eq 0 ] && echo "names: ok (no internal name in $(git ls-files | wc -l | tr -d ' ') files)"
exit $rc
