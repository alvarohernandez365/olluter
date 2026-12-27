#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# tests/run.sh - all olluter tests. The parts do not depend on each other, so they
# run side by side, each with a private tmux server and a throwaway HOME.
# The default tmux server, the real crontab and systemd are never touched.
#   bash tests/run.sh            everything
#   bash tests/run.sh menu       one part (core, restore, menu, screen, autosave, servers, lost)

cd "$(dirname "$0")" || exit 1
PARTS=("$@"); [ $# -gt 0 ] || PARTS=(core restore menu screen autosave servers lost share move)
LOGS=$(mktemp -d) || exit 1
trap 'rm -rf "$LOGS"' EXIT
PIDS=()
for p in "${PARTS[@]}"; do bash "part-$p.sh" >"$LOGS/$p" 2>&1 & PIDS+=($!); done
bad=0
for i in "${!PARTS[@]}"; do
  wait "${PIDS[$i]}"; rc=$?
  echo "== ${PARTS[$i]}"; cat "$LOGS/${PARTS[$i]}"
  [ $rc -eq 0 ] || { echo "PART FAILED: ${PARTS[$i]}"; bad=1; }
done
[ $bad -eq 0 ] || exit 1
echo "ALL TESTS PASSED"
