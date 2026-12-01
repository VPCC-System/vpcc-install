#!/bin/bash
# B-34: tests/names.sh, the internal-name check (neutral fixture names only).
PASS=0; FAIL=0; TNAME=""
t() { TNAME="$1"; }
ok() { PASS=$((PASS+1)); printf '  ok   %s\n' "$TNAME"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s: %s\n' "$TNAME" "$*"; }
eq() { if [ "$1" = "$2" ]; then ok; else bad "expected [$2], got [$1]"; fi; }
has() { case "$1" in *"$2"*) ok ;; *) bad "expected to contain [$2], got [$1]" ;; esac; }
hasnt() { case "$1" in *"$2"*) bad "must not contain [$2], got [$1]" ;; *) ok ;; esac; }
NS="$(cd "$(dirname "$0")" && pwd -P)/names.sh"
SB="$(mktemp -d "${TMPDIR:-/tmp}/vi-names.XXXXXX")"; trap 'rm -rf "$SB"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
R="$SB/repo"; mkdir -p "$R"; git -C "$R" init -q
printf '#!/bin/bash\necho install\n' > "$R/install.sh"; printf 'Plain text about toolkits.\n' > "$R/README.md"
git -C "$R" add -A
LIST=$'# private list\nPat Owner\nExample Holdings'
NAMES=$'# install names\nwidget-maker\nhammer'
run() { OUT="$(VPCC_LEAK_LIST="$1" VPCC_INSTALL_NAMES="$2" /bin/bash "$NS" "$R" 2>&1)"; RC=$?; }

run "$LIST" "$NAMES"
t "a clean repo passes";                         eq "$RC" 0; has "$OUT" "names: ok"
printf 'Build it with widget-maker first.\n' >> "$R/README.md"; git -C "$R" add -A
run "$LIST" "$NAMES"
t "a planted internal repo name fails";          eq "$RC" 1; has "$OUT" "names: README.md holds an internal name (install names entry 2)"
t "  the value is never printed";                hasnt "$OUT" "widget-maker"
git -C "$R" checkout -q -- . 2>/dev/null; printf 'Plain text about toolkits.\n' > "$R/README.md"
printf '# by pat owner\n' >> "$R/install.sh"; git -C "$R" add -A
run "$LIST" "$NAMES"
t "a person name from the private list fails (case ignored)"; eq "$RC" 1; has "$OUT" "names: install.sh holds an internal name (private list entry 2)"
t "  the value is never printed";                hasnt "$OUT" "pat owner"
printf '#!/bin/bash\necho install\n' > "$R/install.sh"; git -C "$R" add -A
printf 'Unity hammered ahead; a sledgehammer.\n' > "$R/notes.txt"; git -C "$R" add -A
run "$LIST" "$NAMES"
t "whole words only (hammered, sledgehammer pass)";     eq "$RC" 0
printf 'untracked hammer\n' > "$R/scratch.txt"
run "$LIST" "$NAMES"
t "untracked files aren't checked";              eq "$RC" 0
run "" "$NAMES"
t "no private list: red (exit 2)";               eq "$RC" 2; has "$OUT" "the VPCC_LEAK_LIST and VPCC_INSTALL_NAMES secrets are needed"
run "$LIST" ""
t "no install names: red (exit 2)";              eq "$RC" 2
run $'Pat Owner\r' "$NAMES"
t "a CRLF list still matches nothing here (clean)"; eq "$RC" 0
printf '%s: %d passed, %d failed\n' "$(basename "$0")" "$PASS" "$FAIL"; [ "$FAIL" -eq 0 ]
