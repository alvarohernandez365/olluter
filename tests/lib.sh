# shellcheck shell=bash
# Shared by the test parts: a private tmux server, a fresh HOME and stand-ins
# for systemctl and crontab. Sourced, never run by itself.
set -u
unset TMUX TMUX_PANE   # before the cleanup trap: it must only ever reach our own server

ROOT=$(cd "$(dirname "$0")/.." && pwd)
OLLUTER="$ROOT/olluter"

PASS=0
fail() { echo "FAIL: $1"; exit 1; }
ok()   { PASS=$((PASS + 1)); echo "ok $PASS - $1"; }

# names and notes with accents need a UTF-8 locale, in the tests as in real use
case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in *[Uu][Tt][Ff]*) ;; *) export LC_ALL=C.UTF-8 ;; esac
need() {  # need <program> <what to install>: say clearly what is missing
  command -v "$1" >/dev/null 2>&1 || fail "these tests need $1 (install $2)"
}
[ "$(id -u)" != 0 ] || fail "run the tests as a normal user, not as root (root may do everything, so the permission tests would prove nothing)"
command -v python3 >/dev/null 2>&1 || fail "python3 is required for the menu tests"
command -v pgrep >/dev/null 2>&1 || pgrep() { return 1; }     # without it, nothing is waited for
command -v tmux >/dev/null 2>&1 || fail "tmux not found (looked for \$HOME/tmuxkit/tmux and PATH) — tests need real tmux, not a stub"
TMUX_BIN=$(command -v tmux)

SANDBOX=$(mktemp -d) || fail "mktemp failed"
REAL_HOME=$HOME
SB_TMUX=$SANDBOX/tmux
SB_HOME=$SANDBOX/home
SB_STATE=$SANDBOX/state
mkdir -p "$SB_TMUX" "$SB_HOME/bin" "$SB_STATE"

cleanup() {
  # stop only our own private server, then drop the sandbox
  TMUX_TMPDIR=$SB_TMUX HOME=$REAL_HOME "$TMUX_BIN" kill-server >/dev/null 2>&1
  chmod -R u+rwX "$SANDBOX" 2>/dev/null     # one test uses a read-only folder
  rm -rf "$SANDBOX"
}
trap cleanup EXIT

# Test-only tmux config, loaded with -f so the user's own ~/.tmux.conf is
# never read. set-environment runs at server start, so EVERY pane the
# server ever starts — including the very first one — gets the sandbox
# HOME and XDG_STATE_HOME; default-command gives plain panes a shell that
# cannot write history into any real home. (default-command must be set via
# `set -g` — a bare `default-command` line aborts config parsing silently.)
cat > "$SB_TMUX/tmux.conf" <<EOF
set-environment -g HOME "$SB_HOME"
set-environment -g XDG_STATE_HOME "$SB_STATE"
set-environment -g HISTFILE /dev/null
set -g default-command "env HOME=$SB_HOME HISTFILE=/dev/null /bin/sh"
EOF

# Small wrapper so tmux keeps working after we swap HOME: it restores the
# original HOME (tmuxkit's own wrapper resolves $HOME/tmuxkit) before exec,
# and starts every private server with the test config above.
cat > "$SB_HOME/bin/tmux" <<EOF
#!/bin/sh
HOME="$REAL_HOME" exec "$TMUX_BIN" -f "$SB_TMUX/tmux.conf" "\$@"
EOF
chmod +x "$SB_HOME/bin/tmux"

export TMUX_TMPDIR=$SB_TMUX
export HOME=$SB_HOME
export XDG_STATE_HOME=$SB_STATE
export XDG_CONFIG_HOME=$SB_HOME/.config
unset SSH_CONNECTION SSH_CLIENT CLAUDE_CONFIG_DIR OLLUTER_AUTOSAVE OLLUTER_ACTIVE_MINUTES OLLUTER_SAVE_EVERY OLLUTER_REFRESH OLLUTER_FIRST_SLOT OLLUTER_WATCH OLLUTER_FAKE_STATS NO_COLOR
export PATH="$SB_HOME/bin:$PATH"

RECDIR=$SB_STATE/olluter/records

# helpers ---------------------------------------------------------------
rec_for() {  # rec_for <session name> -> record path (first match)
  local f
  for f in "$RECDIR"/*.rec; do
    [ -f "$f" ] || continue
    if grep -Fxq "name=$1" "$f"; then echo "$f"; return 0; fi
  done
  return 1
}
wait_file() {  # wait_file <seconds> <file>: poll until the file is non-empty
  local n=$(( $1 * 10 )) f=$2 i=0
  while [ "$i" -lt "$n" ]; do
    [ -s "$f" ] && return 0
    i=$((i + 1)); sleep 0.1
  done
  return 1
}
pane_home() {  # pane_home <pane target> <tag>: that pane's shell must have the sandbox HOME and XDG_STATE_HOME
  local out=$SANDBOX/home-$2
  rm -f "$out"
  tmux send-keys -t "$1" 'printf %s "$HOME|$XDG_STATE_HOME" > '"'$out'" Enter 2>/dev/null \
    || fail "could not send keys to pane $1"
  wait_file 10 "$out" || fail "pane $1 never wrote its HOME"
  [ "$(cat "$out")" = "$SB_HOME|$SB_STATE" ] \
    || fail "pane $1 shell has HOME|XDG_STATE_HOME=$(cat "$out"), expected $SB_HOME|$SB_STATE"
}
count_recs_named() {  # count_recs_named <name>
  local n=0 f
  for f in "$RECDIR"/*.rec; do
    [ -f "$f" ] || continue
    grep -Fxq "name=$1" "$f" && n=$((n + 1))
  done
  echo "$n"
}


# No test may ever reach the real systemd or the real crontab: these stand-ins
# come first on PATH and only write inside the sandbox.
cat > "$SB_HOME/bin/systemctl" <<EOF
#!/bin/sh
[ -e "$SANDBOX/no-systemd" ] && exit 1
echo "\$*" >> "$SANDBOX/systemctl.log"
exit 0
EOF
cat > "$SB_HOME/bin/crontab" <<EOF
#!/bin/sh
if [ "\$1" = -l ]; then
  [ -e "$SANDBOX/cron-broken" ] && { echo "crontab: permission denied" >&2; exit 1; }
  [ -e "$SANDBOX/crontab" ] || { echo "no crontab for you" >&2; exit 1; }
  cat "$SANDBOX/crontab"
else cat > "$SANDBOX/crontab.new" && mv "$SANDBOX/crontab.new" "$SANDBOX/crontab"; fi
EOF
printf '#!/bin/sh\necho Linger=yes\n' > "$SB_HOME/bin/loginctl"
chmod +x "$SB_HOME/bin/systemctl" "$SB_HOME/bin/crontab" "$SB_HOME/bin/loginctl"

# more helpers ----------------------------------------------------------
no_olluter() {  # no olluter of this part is running (other parts run at the same time, with their own folders)
  local p
  for p in $(pgrep -u "$(id -u)" -f "$OLLUTER" 2>/dev/null); do
    [ -r "/proc/$p/environ" ] || continue          # where this can't be read, nothing is waited for
    tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -qxF "TMUX_TMPDIR=$SB_TMUX" && return 1
  done
  return 0
}
fresh_state() {  # fresh_state <name>: stop our server, use an empty state folder
  # A menu that just closed may still be saving in the background. Let it finish:
  # otherwise it looks at the next test's sessions with the last test's notes.
  wait_until 20 no_olluter || fail "an olluter from the test before is still running"
  tmux kill-server >/dev/null 2>&1
  wait_until 10 no_server || fail "the private server did not stop"
  export XDG_STATE_HOME=$SANDBOX/$1
  RECDIR=$XDG_STATE_HOME/olluter/records
}
no_server() { ! tmux list-sessions >/dev/null 2>&1; }
wait_until() {  # wait_until <seconds> <command...>: poll until it succeeds
  local end=$((SECONDS + $1)); shift
  while ! "$@"; do
    [ "$SECONDS" -lt "$end" ] || return 1
    sleep 0.1
  done
}
pane_shows() {  # pane_shows <target> <text>: anywhere in the pane's history
  tmux capture-pane -p -S - -t "$1" 2>/dev/null | grep -Fq -- "$2"
}
no_text_files() { [ -z "$(ls -A "$XDG_STATE_HOME/olluter/restore" 2>/dev/null)" ]; }

PYLIB=$SANDBOX/pylib
mkdir -p "$PYLIB"
cat > "$PYLIB/menu_helper.py" <<'PYEOF'
import glob, os, pty, select, subprocess, sys, time
script, recdir=sys.argv[1:]
LIMIT=30

def tmux(*args):
    return subprocess.run(['tmux']+list(args), stdout=subprocess.PIPE, stderr=subprocess.PIPE)

def records_of(name):
    found=[]
    for f in glob.glob(recdir+'/*.rec'):
        text=open(f, encoding='utf-8', errors='replace').read()
        if 'name=%s\n' % name in text: found.append(text)
    return found

def read_some(fd):
    r,_,_=select.select([fd],[],[],0.1)
    if not r: return b''
    try: return os.read(fd,65536)
    except OSError:              # the menu has closed its side
        time.sleep(0.05); return b''

def wait_for(fd, text):
    buf=b''; end=time.time()+LIMIT
    while time.time()<end:
        buf+=read_some(fd)
        if text.encode() in buf: return buf.decode('utf-8','replace')
    raise AssertionError('no %r within %ds; last output: %r' % (text, LIMIT, buf[-1500:]))

def menu(steps):   # steps: (key, text that must appear after pressing it)
    pid,fd=pty.fork()
    if pid==0:
        os.environ['TERM']='xterm-256color'; os.environ['NO_COLOR']='1'
        os.execv(script,[script])
    out=wait_for(fd,'Details')
    for key,text in steps:
        os.write(fd,key); out+=wait_for(fd,text)
    os.write(fd,b'q')
    end=time.time()+LIMIT
    while True:
        read_some(fd)
        done,status=os.waitpid(pid,os.WNOHANG)
        if done: break
        assert time.time()<end, 'menu did not quit after q'
    os.close(fd)
    assert os.WIFEXITED(status) and os.WEXITSTATUS(status)==0, 'menu did not exit cleanly: %r' % status
    return out
PYEOF

TESTS=$ROOT/tests
menu_test() {  # menu_test "description" ; Python on stdin
  { echo 'from term import *'; cat; } > "$SANDBOX/t.py"
  PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=$TESTS python3 "$SANDBOX/t.py" "$OLLUTER" "$RECDIR" || fail "$1"
  ok "$1"
}
