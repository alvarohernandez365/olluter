#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# saving, restoring, damaged records, and the first menu tests
. "$(dirname "$0")/lib.sh"

# 1. --help lists --save and --restore ------------------------------------
"$OLLUTER" --help | grep -q -- '--save' || fail "--help does not mention --save"
"$OLLUTER" --help | grep -q -- '--restore' || fail "--help does not mention --restore"
ok "--help mentions --save and --restore"

# 2. --save with no server: quiet, exit 0, must not start tmux -----------
out=$("$OLLUTER" --save 2>"$SANDBOX/err"); rc=$?
[ $rc -eq 0 ] || fail "--save with no server exited $rc"
[ -z "$out" ] || fail "--save with no server printed: $out"
tmux list-sessions >/dev/null 2>&1 && fail "--save started a tmux server"
grep -q . "$SANDBOX/err" && fail "--save with no server wrote to stderr: $(cat "$SANDBOX/err")"
ok "--save with no server is quiet, exits 0, does not start tmux"

# 3. save a running session, with nasty names -----------------------------
NASTY='sp ace "q" $dollar ünï'
# Some tmux versions (3.4, the one in Ubuntu 24.04) store "$" in a name in
# another form. There the awkward name goes without it.
tmux new-session -d -s 'pr$obe' 2>/dev/null
tmux has-session -t '=pr$obe' 2>/dev/null || NASTY='sp ace "q" %percent ünï'
tmux kill-server 2>/dev/null
tmux new-session -d -s "$NASTY" -c /tmp || fail "could not create private session"
# the test config (-f, see above) pins HOME for every pane from the first on
tmux new-session -d -s plain || fail "could not create second session"
pane_home "$NASTY:0.0" first
ok "the first pane of the first server runs in the sandbox HOME"
tmux set-option -t "$NASTY" @olluter_note 'a note with \backslash and tab	here'
tmux set-option -t "$NASTY" @olluter_slot 3
tmux new-window -t "$NASTY" -n 'w two' -c /usr
tmux send-keys -t "$NASTY:0.0" 'echo MARKER_SAVE_1'
sleep 0.5
"$OLLUTER" --save || fail "--save with a running server exited non-zero"

REC=$(rec_for "$NASTY") || fail "no record saved for the nasty-named session"
[ "$(count_recs_named "$NASTY")" = 1 ] || fail "duplicate records for one session"
grep -Fxq 'slot=3' "$REC" || fail "slot not saved"
grep -q '^note=a note with' "$REC" || fail "note not saved"
grep -Fq 'tab\there' "$REC" || fail "tab in note not escaped"
grep -Fq 'with \\backslash' "$REC" || fail "backslash in note not escaped"
grep -q '^status=running' "$REC" || fail "status should be running"
grep -Eq '^server_pid=[0-9]+$' "$REC" || fail "server pid not saved"
grep -Eq '^server_start=[0-9]+$' "$REC" || fail "server start not saved"
grep -Fq 'win=1\tw two' "$REC" || fail "second window not saved"
grep -Fq 'pane=1\t0\t1\t/usr\t' "$REC" || fail "pane folder/command not saved"
grep -q 'MARKER_SAVE_1' "$REC" || fail "screen text not saved"
grep -Fxq 'name=plain' "$(rec_for plain)" || fail "second session not saved"
[ "$(stat -c %a "$SB_STATE/olluter")" = 700 ] || fail "state dir mode not 700"
[ "$(stat -c %a "$REC")" = 600 ] || fail "record mode not 600"
ok "save captures name, note, slot, status, server id, windows, panes, screen"

# 4. re-save updates last_active, never duplicates ------------------------
LA1=$(sed -n 's/^last_active=//p' "$REC")
sleep 1.1
"$OLLUTER" --save
LA2=$(sed -n 's/^last_active=//p' "$REC")
[ "$LA2" -ge "$LA1" ] || fail "last_active went backwards"
[ "$(count_recs_named "$NASTY")" = 1 ] || fail "re-save duplicated the record"
ok "re-save updates last_active without duplicating"

# 5. session ends while the server stays up -> archived -------------------
tmux kill-session -t "=$NASTY"
sleep 0.3
"$OLLUTER" --save
grep -q '^status=archived' "$REC" || fail "ended session was not marked archived"
grep -q 'MARKER_SAVE_1' "$REC" || fail "archived record lost its screen text"
grep -q '^status=running' "$(rec_for plain)" || fail "live session was wrongly archived"
ok "a session that ended on a live server becomes archived, text kept"

# 6. simulated restart: kill the private server, --save stays quiet -------
cp "$REC" "$SANDBOX/before.rec"
tmux kill-server
sleep 0.3
out=$("$OLLUTER" --save 2>&1); rc=$?
[ $rc -eq 0 ] || fail "--save after a restart exited $rc"
[ -z "$out" ] || fail "--save after a restart printed: $out"
diff -q "$SANDBOX/before.rec" "$REC" >/dev/null || fail "record changed after the server was gone"
ok "--save after a restart is quiet and preserves existing records"

# 7. damaged record never breaks the save ---------------------------------
printf 'garbage\nthis is not a record\n' > "$RECDIR/bad0.rec"
tmux new-session -d -s after-damage
pane_home 'after-damage:0.0' second
ok "a pane on a server started after kill-server runs in the sandbox HOME"
sleep 0.2
err=$("$OLLUTER" --save 2>&1 >/dev/null); rc=$?
[ $rc -eq 0 ] || fail "--save with a damaged record exited $rc"
echo "$err" | grep -qi 'damaged' || fail "damaged record not reported on stderr"
grep -q '^status=running' "$(rec_for after-damage)" || fail "damaged record lost the good save"
ok "a damaged record is skipped with a warning; other records keep working"

# 8. the menu still works (pseudo-terminal): opens, moves, quits ----------
tmux new-session -d -s 'menu a' || fail "could not create 'menu a'"
tmux new-session -d -s 'menu b' || fail "could not create 'menu b'"
sleep 0.3
if command -v python3 >/dev/null 2>&1; then
  python3 - "$OLLUTER" <<'PYEOF' || fail "menu pty test failed"
import os, pty, re, select, sys, time

def drain(fd, secs):
    buf = []
    end = time.time() + secs
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.2)
        if r:
            try:
                d = os.read(fd, 65536)
            except OSError:
                break
            if not d:
                break
            buf.append(d)
    return b''.join(buf).decode('utf-8', 'replace')

pid, fd = pty.fork()
if pid == 0:
    os.environ['TERM'] = 'xterm-256color'
    os.execv(sys.argv[1], [sys.argv[1]])

first = drain(fd, 1.5)
assert 'after-damage' in first, 'session name missing from menu'
assert 'menu a' in first and 'menu b' in first, 'menu sessions missing'
ptr = '❯' if '❯' in first else '>'   # pointer glyph (UTF-8 or plain)
def ptrline(t):
    m = re.search(re.escape(ptr) + r'(.*)', t)
    return m.group(1) if m else ''
assert 'after-damage' in ptrline(first), 'pointer not on the first row'
os.write(fd, b'j')
moved = drain(fd, 0.8)
new = ptrline(moved)
assert new and 'after-damage' not in new, 'selection did not move down'
assert 'menu a' in new or 'menu b' in new, 'pointer moved to an unexpected row: %r' % new
os.write(fd, b'q')
drain(fd, 3)
_, status = os.waitpid(pid, 0)
assert os.waitstatus_to_exitcode(status) == 0, 'menu did not exit cleanly'
PYEOF
  ok "menu opens in a pseudo-terminal, moves the selection, quits cleanly"
else
  fail "python3 is required for the menu pty test"
fi

# 9. --restore while the server is alive: running ones are never touched --
# plain's record is from the server killed in test 6, so it is "lost" and
# must come back; after-damage is running and must be skipped; the nasty
# record was archived on purpose and must stay archived; bad0 is damaged.
out=$("$OLLUTER" --restore 2>"$SANDBOX/err9"); rc=$?
[ $rc -eq 0 ] || fail "--restore with a live server exited $rc: $out"
echo "$out" | grep -qF 'Restored "plain"' || fail "--restore did not restore the lost 'plain' record: $out"
echo "$out" | grep -qF 'Skipped "after-damage"' || fail "--restore did not skip the running session: $out"
echo "$out" | grep -qF 'archived, not lost' || fail "--restore touched an archived record: $out"
tmux has-session -t '=plain' 2>/dev/null || fail "plain was not actually recreated"
tmux has-session -t "=$NASTY" 2>/dev/null && fail "--restore brought back an archived session"
ok "--restore rebuilds lost records, skips running and archived ones"

# 10. full restore after a simulated restart -------------------------------
GONE=$SANDBOX/gone
mkdir -p "$GONE"
tmux new-session -d -s 'res torer' -n w1 -c /tmp || fail "could not create restore session"
tmux send-keys -t 'res torer:0.0' 'sleep 300' Enter
tmux split-window -t 'res torer:0' -c /tmp
tmux send-keys -t 'res torer:0.1' 'echo MARKER_RESTORE' Enter
tmux new-window -t 'res torer' -n 'w2' -c /usr
tmux new-window -t 'res torer' -n 'gone' -c "$GONE"
tmux set-option -t 'res torer' @olluter_note 'bring me back'
tmux set-option -t 'res torer' @olluter_slot 5
sleep 0.6
"$OLLUTER" --save || fail "--save before the restore test failed"
tmux kill-server
sleep 0.3
rm -rf "$GONE"
out=$("$OLLUTER" --restore 2>"$SANDBOX/err10"); rc=$?
[ $rc -eq 0 ] || fail "--restore after restart exited $rc: $out"
echo "$out" | grep -qF 'Restored "res torer"' || fail "res torer not restored: $out"
echo "$out" | grep -qF 'Restored "after-damage"' || fail "after-damage not restored: $out"
echo "$out" | grep -qF 'no longer exists' || fail "missing folder fallback not reported: $out"
tmux has-session -t '=res torer' 2>/dev/null || fail "res torer missing after restore"
[ "$(tmux list-windows -t '=res torer' | wc -l)" = 3 ] || fail "window count wrong after restore"
tmux list-windows -t '=res torer' -F '#W' | grep -qx 'w2' || fail "window name not restored"
[ "$(tmux list-panes -t '=res torer:0' | wc -l)" = 2 ] || fail "pane count wrong after restore"
tmux list-sessions -F '#{session_name}|#{@olluter_note}|#{@olluter_slot}' | grep -qxF 'res torer|bring me back|5' || fail "note/slot not restored"
RID=$(sed -n 's/^id=//p' "$(rec_for 'res torer')")
tmux list-sessions -F '#{session_name}|#{@olluter_id}' | grep -qxF "res torer|$RID" || fail "record id not re-attached to the session"
[ "$(tmux list-panes -t 'res torer:2.0' -F '#{pane_current_path}')" = "$SB_HOME" ] || fail "missing folder did not fall back to HOME"
sleep 1.2
tmux capture-pane -p -S -50 -t 'res torer:0.1' | grep -q MARKER_RESTORE || fail "saved screen text not shown in the pane"
tmux capture-pane -p -S -50 -t 'res torer:0.0' | grep -qF 'Was running: sleep 300 (not started again)' || fail "was-running line missing"
[ "$(tmux list-panes -t 'res torer:0.0' -F '#{pane_current_command}')" != sleep ] || fail "restore started the saved command!"
ok "restore rebuilds windows, panes, folders, note, slot, id; shows text; starts nothing"

# 10b. the restored pane's shell lives in the sandbox HOME too ---------------
pane_home 'res torer:0.0' restored
ok "a restored pane runs in the sandbox HOME"

# 11. a second --restore changes nothing ------------------------------------
BEFORE=$(tmux list-sessions | sort)
out=$("$OLLUTER" --restore 2>/dev/null); rc=$?
[ $rc -eq 0 ] || fail "second --restore exited $rc"
echo "$out" | grep -q '^Restored' && fail "second --restore restored something again: $out"
AFTER=$(tmux list-sessions | sort)
[ "$BEFORE" = "$AFTER" ] || fail "second --restore changed the session list"
ok "a second --restore is a no-op (no duplicates, running sessions untouched)"

# 12. taken slot moves to the next free one ---------------------------------
tmux kill-server; sleep 0.3
tmux new-session -d -s slot-a || fail "slot-a create failed"
tmux new-session -d -s slot-b || fail "slot-b create failed"
tmux set-option -t slot-a @olluter_slot 9
tmux set-option -t slot-b @olluter_slot 9
"$OLLUTER" --save
tmux kill-server; sleep 0.3
"$OLLUTER" --restore >/dev/null 2>&1
SA=$(tmux list-sessions -F '#{session_name}|#{@olluter_slot}' | sed -n 's/^slot-a|//p')
SB=$(tmux list-sessions -F '#{session_name}|#{@olluter_slot}' | sed -n 's/^slot-b|//p')
case "$SA $SB" in
  "9 10"|"10 9") : ;;
  *) fail "clashing slots did not become 9 and 10 (got '$SA' and '$SB')" ;;
esac
ok "a taken slot moves to the next free one"

# 13. names and notes with nasty characters survive save + restore --------
# (names and folders that look like tmux formats, or end in ";", have their
# own tests further down)
WEIRD='q'\''uote `tick ;semi # é'
NOTE='note $x `bt` ;semi # '"'"'sq'"'"' ü'
tmux new-session -d -s "$WEIRD" -c /tmp || fail "could not create the weird-named session"
tmux set-option -t "$WEIRD" @olluter_note "$NOTE"
sleep 0.3
"$OLLUTER" --save || fail "--save with a weird name exited non-zero"
WREC=$(rec_for "$WEIRD") || fail "no record saved for the weird-named session"
[ "$(count_recs_named "$WEIRD")" = 1 ] || fail "duplicate records for the weird name"
grep -Fxq "name=$WEIRD" "$WREC" || fail "weird name not saved verbatim"
tmux kill-server; sleep 0.3
out=$("$OLLUTER" --restore 2>&1); rc=$?
[ $rc -eq 0 ] || fail "--restore with a weird name exited $rc: $out"
tmux has-session -t "=$WEIRD" 2>/dev/null || fail "weird-named session not restored"
NOTE_BACK=$(tmux list-sessions -F '#{session_name}|#{@olluter_note}' \
  | awk -F'|' -v n="$WEIRD" '$1 == n { print substr($0, length(n) + 2); exit }')
# tmux 3.4 itself shows "$x" in a value as "\$x"; olluter reads it back plain
[ "$(tmux set-option -sq @probe '$x' \; show-options -sqv @probe)" = '$x' ] || NOTE_BACK=$(printf '%s' "$NOTE_BACK" | sed 's/\\\$x/$x/')
[ "$NOTE_BACK" = "$NOTE" ] || fail "note did not survive the round-trip (got: $NOTE_BACK)"
"$OLLUTER" --save
grep -Fxq "note=$(printf '%s' "$NOTE" | sed 's/\\/\\\\/g')" "$(rec_for "$WEIRD")" || fail "the saved note changed after a restore: $(grep '^note=' "$(rec_for "$WEIRD")")"
ok "names/notes with quotes, backticks, \$, ;, # and non-ASCII survive save/restore"

# 14. --restore with no records at all --------------------------------------
out=$(XDG_STATE_HOME=$SANDBOX/empty "$OLLUTER" --restore 2>&1); rc=$?
[ $rc -eq 0 ] || fail "--restore with no records exited $rc"
echo "$out" | grep -qF 'Nothing to restore' || fail "--restore with no records said: $out"
ok "--restore with no records says there is nothing to restore"

# 15. no-server menu: saved states, damaged records, filters and search ------
tmux kill-server >/dev/null 2>&1 || true
export XDG_STATE_HOME=$SANDBOX/menu-state
RECDIR=$XDG_STATE_HOME/olluter/records
mkdir -p "$RECDIR"
cp "$SB_STATE/olluter/records/"*.rec "$RECDIR"/ 2>/dev/null || true
printf 'not a record\n' > "$RECDIR/bad-menu.rec"
if command -v python3 >/dev/null 2>&1; then
  python3 - "$OLLUTER" <<'PYEOF' || fail "no-server state menu test failed"
import os, pty, select, sys, time

def drain(fd, secs):
    buf=[]; end=time.time()+secs
    while time.time()<end:
        r,_,_=select.select([fd],[],[],0.2)
        if r:
            try: d=os.read(fd,65536)
            except OSError: break
            if not d: break
            buf.append(d)
    return b''.join(buf).decode('utf-8','replace')

def expect(fd, text, secs=10):
    # Wait (with a time limit) until the menu shows `text` instead of
    # trusting a fixed sleep: redraws lag behind keys on a loaded machine,
    # and a key written while the menu is still busy can be swallowed by
    # read_key's escape-sequence lookahead.
    got=''
    end=time.time()+secs
    while time.time()<end:
        r,_,_=select.select([fd],[],[],0.2)
        if r:
            try: d=os.read(fd,65536)
            except OSError: break
            if not d: break
            got+=d.decode('utf-8','replace')
            if text in got: return got
    raise AssertionError('menu did not show %r (got %r) status=%r'
                         % (text, got[-300:], os.waitpid(pid, os.WNOHANG)))

pid,fd=pty.fork()
if pid==0:
    os.environ['TERM']='xterm-256color'; os.environ['NO_COLOR']='1'
    os.execv(sys.argv[1],[sys.argv[1]])
first=expect(fd,'Not running since restart',15)
assert 'Archived' in first, 'archived-state label missing'
assert 'All ' in first and 'Active ' in first and 'Quiet ' in first, 'state counts missing'
assert '[All ' in first, 'active filter is not visibly highlighted without color'
os.write(fd,b'f'); expect(fd,'No sessions match this view')
os.write(fd,b'f'); drain(fd,.3)
os.write(fd,b'f'); expect(fd,'Not running since restart')
os.write(fd,b'/'); expect(fd,'Search by name or note:')
os.write(fd,b'p'); expect(fd,'Search by name or note: p')
os.write(fd,b'LAIN'); expect(fd,'Search by name or note: pLAIN')
# Enter keeps the search and returns to the list (the flash confirms it).
os.write(fd,b'\r'); expect(fd,'Search: pLAIN')
# Esc clears the query; wait for the flash before the next key.
os.write(fd,b'\x1b'); expect(fd,'Search cleared')
# A literal .* must not become a match-everything regex.
os.write(fd,b'/'); expect(fd,'Search by name or note:')
os.write(fd,b'.*\r'); expect(fd,'No sessions match this search')
os.write(fd,b'\x1b'); expect(fd,'Search cleared')
os.write(fd,b'/'); expect(fd,'Search by name or note:')
os.write(fd,b'BACKSLASH\r'); expect(fd,'sp ace')
os.write(fd,b'q'); drain(fd,.4)
PYEOF
fi
tmux list-sessions >/dev/null 2>&1 && fail "opening the no-server menu started tmux"
ok "no-server menu shows states, counts, filters and search without starting tmux"

if command -v python3 >/dev/null 2>&1; then
  export XDG_STATE_HOME=$SANDBOX/action-state
  RECDIR=$XDG_STATE_HOME/olluter/records
  mkdir -p "$RECDIR"
  PYTHONPATH=$PYLIB python3 - "$OLLUTER" "$RECDIR" <<'PYEOF' || fail "menu archive/restore/remove test failed"
from menu_helper import *

assert tmux('new-session','-d','-s','action-me','-c','/tmp').returncode==0
assert tmux('set-option','-t','action-me','@olluter_slot','1').returncode==0
assert subprocess.run([script,'--save']).returncode==0
out=menu([(b'a','Yes, archive it'),(b'y','Archived action-me')])
assert 'Archive' in out and 'Yes, archive it' in out, 'archive confirmation missing'
assert tmux('has-session','-t','=action-me').returncode!=0, 'archive did not close session'
records=[f for f in glob.glob(recdir+'/*.rec') if 'name=action-me\n' in open(f).read()]
assert len(records)==1 and 'status=archived\n' in open(records[0]).read(), 'archive record missing'
out=menu([(b'o','Restored action-me')])
assert tmux('has-session','-t','=action-me').returncode==0, 'saved record was not restored'
assert tmux('kill-session','-t','=action-me').returncode==0
assert subprocess.run([script,'--save']).returncode==0
out=menu([(b'c','Yes, remove it'),(b'y','Removed the record of action-me')])
assert 'Remove the record of' in out and 'Yes, remove it' in out, 'remove confirmation missing'
assert not [f for f in glob.glob(recdir+'/*.rec') if 'name=action-me\n' in open(f).read()], 'record was not removed'
PYEOF
else
  fail "python3 is required for the menu action tests"
fi
ok "menu archives, restores, and removes saved records with confirmation"

echo "PART OK: $PASS tests"
