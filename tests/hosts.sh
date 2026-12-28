# shellcheck shell=bash
# Pretend servers for part-servers.sh and part-lost.sh. Sourced after lib.sh.
export HOSTS=$SANDBOX/hosts
need ssh-keygen openssh-client
stop_hosts() {
  local h
  for h in one two evil; do TMUX_TMPDIR=$HOSTS/$h/tmux tmux kill-server >/dev/null 2>&1; done
  cleanup
}
trap stop_hosts EXIT
for h in one two evil; do mkdir -p "$HOSTS/$h/tmux" "$HOSTS/$h/home" "$HOSTS/$h/state"; done

# ssh me@one COMMAND runs COMMAND here, as if on server "one"
cat > "$SB_HOME/bin/ssh" <<'EOS'
#!/bin/bash
printf '%s\n' "$*" >> "$HOSTS/ssh.log"
while [ $# -gt 0 ]; do
  case $1 in -o|-p|-i) shift 2 ;; --) shift; break ;; -*) shift ;; *) break ;; esac
done
h=$HOSTS/${1#*@}; shift
[ -d "$h" ] || { echo "ssh: Could not resolve hostname" >&2; exit 255; }
[ -e "$h/slow" ] && exec sleep 15
[ -e "$h/down" ] && { echo "ssh: connect to host: No route to host" >&2; exit 255; }
[ -e "$h/denied" ] && { echo "me@one: Permission denied (publickey)." >&2; exit 255; }
export HOME=$h/home XDG_STATE_HOME=$h/state XDG_CONFIG_HOME=$h/home/.config TMUX_TMPDIR=$h/tmux
[ -e "$h/noclaude" ] && export OLLUTER_CLAUDE=no-claude-here
unset OLLUTER_FAKE_STATS; [ -e "$h/stats" ] && export OLLUTER_FAKE_STATS="$(cat "$h/stats")"   # how busy it says it is
echo "Welcome to this server. END"
exec sh -c "$*"
EOS
chmod +x "$SB_HOME/bin/ssh"


# "me@home" is the computer the tests run on, so that the others can reach it
mkdir -p "$HOSTS/home"
ln -s "$SB_HOME" "$HOSTS/home/home"; ln -s "$SB_TMUX" "$HOSTS/home/tmux"; ln -s "$XDG_STATE_HOME" "$HOSTS/home/state"
