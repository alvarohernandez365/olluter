#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# closing, times, speed, and names and folders that must come back exactly
. "$(dirname "$0")/lib.sh"

# 17. Close removes the record: one of several sessions, then the only one ---
fresh_state close-state
PYTHONPATH=$PYLIB python3 - "$OLLUTER" "$RECDIR" <<'PYEOF' || fail "menu close test failed"
from menu_helper import *

for slot,name in (('1','close-a'),('2','close-b')):
    assert tmux('new-session','-d','-s',name).returncode==0
    assert tmux('set-option','-t',name,'@olluter_slot',slot).returncode==0
assert subprocess.run([script,'--save']).returncode==0
assert len(records_of('close-a'))==1 and len(records_of('close-b'))==1, 'records not saved'
menu([(b'c','Yes, close it'),(b'y','Closed close-a')])
assert tmux('has-session','-t','=close-a').returncode!=0, 'close-a is still running'
assert tmux('has-session','-t','=close-b').returncode==0, 'close-b was closed too'
assert subprocess.run([script,'--save']).returncode==0
assert not records_of('close-a'), 'the closed session kept its record'
assert len(records_of('close-b'))==1, 'the other session lost its record'
menu([(b'c','Yes, close it'),(b'y','Closed close-b')])
assert tmux('has-session','-t','=close-b').returncode!=0, 'close-b is still running'
assert subprocess.run([script,'--save']).returncode==0
assert not records_of('close-b'), 'the last closed session kept its record'
PYEOF
ok "Close removes the record, for one of several sessions and for the only one"

# 18. created and last-active times, kept across a restore ------------------
fresh_state time-state
tmux new-session -d -s stamp || fail "could not create 'stamp'"
WANT=$(tmux display-message -p -t '=stamp:' '#{session_created}')
"$OLLUTER" --save || fail "--save failed (timestamps)"
grep -Fxq "created=$WANT" "$(rec_for stamp)" || fail "created is not the session's creation time $WANT"
LA=$(sed -n 's/^last_active=//p' "$(rec_for stamp)")
[ "$LA" -ge "$WANT" ] && [ "$LA" -le "$(date +%s)" ] || fail "last_active is not plausible: $LA"
sleep 1.1
tmux kill-server; wait_until 10 no_server || fail "server did not stop"
"$OLLUTER" --restore >/dev/null || fail "--restore failed (timestamps)"
[ "$(tmux display-message -p -t '=stamp:' '#{session_created}')" -gt "$WANT" ] || fail "the restored session is not newer"
[ "$(tmux show-options -qv -t '=stamp:' @olluter_created)" = "$WANT" ] || fail "@olluter_created not set by restore"
"$OLLUTER" --save || fail "second --save failed (timestamps)"
grep -Fxq "created=$WANT" "$(rec_for stamp)" || fail "the original creation time was lost after a restore"
ok "created and last-active times are real, and created survives a restore"

# 19. restored panes keep the user's umask; files stay private ---------------
tmux kill-server; wait_until 10 no_server || fail "server did not stop"
cat > "$SB_HOME/bin/umasksh" <<EOF
#!/bin/sh
umask > "$SANDBOX/umask.tmp" && mv "$SANDBOX/umask.tmp" "$SANDBOX/umask.out"
exec /bin/sh "\$@"
EOF
chmod +x "$SB_HOME/bin/umasksh"
( umask 022; SHELL=$SB_HOME/bin/umasksh "$OLLUTER" --restore >/dev/null ) || fail "--restore failed (umask)"
wait_until 10 test -f "$SANDBOX/umask.out" || fail "the restored pane did not start the user's shell"
case "$(cat "$SANDBOX/umask.out")" in
  022|0022) : ;;
  *) fail "restored pane has umask $(cat "$SANDBOX/umask.out"), expected 022" ;;
esac
( umask 022; "$OLLUTER" --save ) || fail "--save failed (umask)"
[ "$(stat -c %a "$(rec_for stamp)")" = 600 ] || fail "record mode not 600 under umask 022"
for d in "$XDG_STATE_HOME/olluter" "$RECDIR" "$XDG_STATE_HOME/olluter/restore"; do
  [ "$(stat -c %a "$d")" = 700 ] || fail "folder mode not 700: $d"
done
ok "restored panes keep the user's umask; records are 600 and folders 700"

# 20. 2000 full lines are saved and restored within 10 seconds ----------------
fresh_state speed-state
awk 'BEGIN { for (i = 1; i <= 2000; i++) {
  s = sprintf("L%05d ", i); while (length(s) < 79) s = s "x\\n "; print substr(s, 1, 78) "|" } }' > "$SANDBOX/big.txt"
tmux new-session -d -s big -x 80 -y 24 "cat '$SANDBOX/big.txt'; exec sleep 600" || fail "could not create 'big'"
wait_until 20 pane_shows '=big:' 'L02000 ' || fail "the big pane never filled up"
T0=$SECONDS
"$OLLUTER" --save || fail "--save failed (speed)"
tmux kill-server; wait_until 10 no_server || fail "server did not stop"
"$OLLUTER" --restore >/dev/null || fail "--restore failed (speed)"
wait_until 20 pane_shows '=big:' 'Was running: sleep 600 (not started again)' || fail "big pane text not restored"
TOOK=$((SECONDS - T0))
[ "$TOOK" -le 10 ] || fail "saving and restoring 2000 lines took ${TOOK}s (limit 10s)"
for n in 100 1000 2000; do
  pane_shows '=big:' "$(sed -n "${n}p" "$SANDBOX/big.txt")" || fail "line $n did not come back verbatim"
done
ok "2000 full lines are saved and restored within 10 seconds, verbatim"

# 21. a slow shell still shows the old text, then works -----------------------
fresh_state slow-state
tmux new-session -d -s slow "echo MARKER_SLOW; exec sleep 600" || fail "could not create 'slow'"
wait_until 10 pane_shows '=slow:' MARKER_SLOW || fail "slow pane text missing"
"$OLLUTER" --save || fail "--save failed (slow shell)"
tmux kill-server; wait_until 10 no_server || fail "server did not stop"
printf '#!/bin/sh\nsleep 4\nexec /bin/sh "$@"\n' > "$SB_HOME/bin/slowsh"
chmod +x "$SB_HOME/bin/slowsh"
SHELL=$SB_HOME/bin/slowsh "$OLLUTER" --restore >/dev/null || fail "--restore failed (slow shell)"
wait_until 10 pane_shows '=slow:' MARKER_SLOW || fail "old text lost with a slow shell"
wait_until 10 pane_shows '=slow:' 'Was running: sleep 600 (not started again)' \
  || fail "the was-running line was lost with a slow shell"
wait_until 10 no_text_files || fail "the pane did not remove its text file"
tmux send-keys -t '=slow:' 'echo ALIVE-$((40+2))' Enter
wait_until 20 pane_shows '=slow:' ALIVE-42 || fail "no working shell after a slow start"
ok "a slow shell still gets its old text and works afterwards"

# 22. names that look like tmux formats come back verbatim ---------------------
# (tmux expands formats when a name is set, and ## stands for a plain #)
fresh_state hash-state
tmux new-session -d -s '##h' -n '##S' || fail "could not create '#h'"
tmux new-window -d -t '=#h:' -n '##{x}' || fail "could not create window '#{x}'"
WINS=$(tmux list-windows -t '=#h' -F '#{window_name}')
[ "$WINS" = "$(printf '#S\n#{x}')" ] || fail "test setup: unexpected window names: $WINS"
"$OLLUTER" --save || fail "--save failed (# names)"
tmux kill-server; wait_until 10 no_server || fail "server did not stop"
out=$("$OLLUTER" --restore) || fail "--restore failed (# names): $out"
[ "$(tmux list-sessions -F '#{session_name}')" = '#h' ] || fail "session '#h' came back as: $(tmux list-sessions -F '#{session_name}')"
[ "$(tmux list-windows -t '=#h' -F '#{window_name}')" = "$WINS" ] || fail "window names changed: $(tmux list-windows -t '=#h' -F '#{window_name}')"
ok "session and window names like #h, #S and #{x} come back verbatim"

# 23. empty fields in a record do not shift the others ---------------------------
fresh_state empty-state
tmux new-session -d -s empties -n blankme -c /tmp || fail "could not create 'empties'"
"$OLLUTER" --save || fail "--save failed (empty fields)"
tmux kill-server; wait_until 10 no_server || fail "server did not stop"
EREC=$(rec_for empties) || fail "no record for 'empties'"
# the same record with an empty window name and an empty folder
sed '$d' "$EREC" | sed -e 's/^win=0\\tblankme\\t/win=0\\t\\t/' \
  -e 's/^\(pane=0\\t0\\t1\\t\).*$/\1\\tsleep/' > "$SANDBOX/empties.body"
grep -Fq 'win=0\t\t1\t' "$SANDBOX/empties.body" || fail "test setup: window name not emptied"
grep -Fxq 'pane=0\t0\t1\t\tsleep' "$SANDBOX/empties.body" || fail "test setup: folder not emptied"
{ cat "$SANDBOX/empties.body"; printf 'END %s\n' "$(cksum < "$SANDBOX/empties.body" | awk '{print $1}')"; } > "$EREC"
out=$("$OLLUTER" --restore) || fail "--restore failed (empty fields): $out"
echo "$out" | grep -q 'no longer exists' && fail "the command was read as a folder: $out"
[ "$(tmux list-windows -t '=empties' -F '#{window_name}')" != 1 ] || fail "the active flag was read as the window name"
wait_until 10 pane_shows '=empties:' 'Was running: sleep (not started again)' || fail "the saved command was lost next to an empty folder"
ok "empty fields in a record keep the other fields in place"

# 24. a window with many panes comes back whole -----------------------------------
fresh_state panes-state
MANY=$SANDBOX/many
mkdir -p "$MANY/p0"
tmux new-session -d -s many -x 200 -y 50 -c "$MANY/p0" || fail "could not create 'many'"
WANT="0 $MANY/p0"
for n in 1 2 3 4 5 6 7; do
  mkdir -p "$MANY/p$n"
  tmux split-window -d -t "=many:0.$((n - 1))" -c "$MANY/p$n" || fail "test setup: split $n failed"
  tmux select-layout -t '=many:0' tiled >/dev/null || fail "test setup: tiled layout failed"
  act=0; [ "$n" = 3 ] && act=1
  WANT="$WANT
$act $MANY/p$n"
done
tmux select-layout -t '=many:0' main-vertical >/dev/null || fail "test setup: main-vertical layout failed"
tmux select-pane -t '=many:0.3' || fail "test setup: could not select pane 3"
many_panes() { tmux list-panes -t '=many:0' -F '#{pane_active} #{pane_current_path}' 2>/dev/null; }
many_ok() { [ "$(many_panes)" = "$WANT" ]; }
wait_until 10 many_ok || fail "test setup: unexpected panes: $(many_panes)"
"$OLLUTER" --save || fail "--save failed (many panes)"
tmux kill-server; wait_until 10 no_server || fail "server did not stop"
out=$("$OLLUTER" --restore) || fail "--restore failed (many panes): $out"
[ "$(many_panes | wc -l)" -eq 8 ] || fail "expected 8 panes, got $(many_panes | wc -l)"
wait_until 10 many_ok || fail "pane order, folders or active pane changed: $(many_panes)"
ok "a window with 8 panes comes back with every folder, in order, same active pane"

# 25. folders like #S and #h, and names ending in ";", come back verbatim ----------
# The panes are started from inside each folder, so that the setup does not
# depend on any escaping. A second session called "semi" must stay untouched.
fresh_state verbatim-state
D1="$SANDBOX/odd/one #S;"; D2="$SANDBOX/odd/two#h"; D3="$SANDBOX/odd/##three#[x;"
mkdir -p "$D1" "$D2" "$D3"
( cd "$D1" && tmux new-session -d -s 'semi\;' -n 'win\;' ) || fail "could not create 'semi;'"
( cd "$D2" && tmux new-window -d -t '=semi;:' -n '##S\;' ) || fail "could not create window '#S;'"
( cd "$D3" && tmux split-window -d -t '=semi;:1' ) || fail "could not split window '#S;'"
tmux new-session -d -s semi -n decoy -c /tmp || fail "could not create 'semi'"
tmux set-option -t '=semi;:' @olluter_slot 1
tmux set-option -t '=semi:' @olluter_slot 2
WANT="win;|$D1
#S;|$D2
#S;|$D3"
semi_panes() { tmux list-panes -s -t '=semi;:' -F '#{window_name}|#{pane_current_path}' 2>/dev/null; }
semi_ok() { [ "$(semi_panes)" = "$WANT" ]; }
wait_until 10 semi_ok || fail "test setup: unexpected windows or folders: $(semi_panes)"
"$OLLUTER" --save || fail "--save failed (; names)"
tmux kill-server; wait_until 10 no_server || fail "server did not stop"
out=$("$OLLUTER" --restore) || fail "--restore failed (; names): $out"
echo "$out" | grep -q 'no longer exists' && fail "an existing folder was reported missing: $out"
tmux list-sessions -F '#{session_name}' | grep -Fxq 'semi;' || fail "session 'semi;' did not come back: $(tmux list-sessions)"
wait_until 10 semi_ok || fail "window names or folders changed: $(semi_panes)"
[ "$(tmux list-windows -t '=semi:' -F '#{window_name}')" = decoy ] || fail "session 'semi' came back wrong"
PYTHONPATH=$PYLIB python3 - "$OLLUTER" "$RECDIR" <<'PYEOF' || fail "closing 'semi;' in the menu failed"
from menu_helper import *

menu([(b'c','Yes, close it'),(b'y','Closed semi;')])
assert tmux('has-session','-t','=semi;:').returncode!=0, "'semi;' is still running"
assert tmux('has-session','-t','=semi:').returncode==0, "closing 'semi;' closed 'semi' instead"
PYEOF
ok "folders with # and names ending in ; come back verbatim, and never hit another session"

echo "PART OK: $PASS tests"
