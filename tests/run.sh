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

# How many parts run at the same time. The menu tests type keys and watch the
# screen, so a computer that is too busy makes them miss things. Half the
# processors is safe; OLLUTER_TEST_JOBS=1 runs them one after the other.
JOBS=${OLLUTER_TEST_JOBS:-$(( ($(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2) + 1) / 2 ))}
case $JOBS in ''|*[!0-9]*|0) JOBS=1 ;; esac

run_batch() {  # run_batch part...: side by side, JOBS at a time; sets FAILED
  local pids=() names=() p i rc
  FAILED=()
  flush() {
    for i in "${!names[@]}"; do
      wait "${pids[$i]}"; rc=$?
      [ $rc -eq 0 ] || FAILED+=("${names[$i]}")
    done
    pids=(); names=()
  }
  for p in "$@"; do
    bash "part-$p.sh" >"$LOGS/$p" 2>&1 & pids+=($!); names+=("$p")
    [ "${#pids[@]}" -lt "$JOBS" ] || flush
  done
  flush
}

run_batch "${PARTS[@]}"
FIRST=("${FAILED[@]}")
# A part that failed gets one more try, alone, so a busy moment is told
# apart from a real mistake. It is still reported.
AGAIN=()
for p in ${FIRST[@]+"${FIRST[@]}"}; do
  cp "$LOGS/$p" "$LOGS/$p.first"
  if bash "part-$p.sh" >"$LOGS/$p" 2>&1; then AGAIN+=("$p"); fi
done
bad=0
for p in "${PARTS[@]}"; do
  echo "== $p"; cat "$LOGS/$p"
  case " ${AGAIN[*]-} " in *" $p "*)
    echo "UNSTEADY: $p failed the first time and passed when it ran alone. The first try:"
    grep -a '^FAIL' "$LOGS/$p.first" | sed 's/^/    /' ;;
  esac
  case " ${FIRST[*]-} " in *" $p "*)
    case " ${AGAIN[*]-} " in *" $p "*) ;; *) echo "PART FAILED: $p"; bad=1 ;; esac ;;
  esac
done
[ $bad -eq 0 ] || exit 1
if [ "${#AGAIN[@]}" -gt 0 ]; then echo "ALL TESTS PASSED (unsteady, passed alone: ${AGAIN[*]})"; else echo "ALL TESTS PASSED"; fi
