#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# --autosave on, off and status, against stand-ins for systemctl and crontab
. "$(dirname "$0")/lib.sh"

UNITS=$XDG_CONFIG_HOME/systemd/user
"$OLLUTER" --help | grep -q -- '--autosave on' || fail "--help does not mention --autosave"
"$OLLUTER" --autosave maybe >/dev/null 2>&1 && fail "--autosave maybe was accepted"
[ "$("$OLLUTER" --autosave off)" = "Automatic saving was not on." ] || fail "off without on said something else"
"$OLLUTER" --autosave | grep -q 'is off' || fail "status should be off"
[ -e "$UNITS" ] || [ -e "$SANDBOX/crontab" ] && fail "status or off created something"
ok "off and status change nothing when automatic saving is not on"

out=$("$OLLUTER" --autosave on) || fail "--autosave on failed: $out"
grep -Fxq "ExecStart=\"$OLLUTER\" --save" "$UNITS/olluter-save.service" || fail "wrong ExecStart: $(cat "$UNITS/olluter-save.service")"
grep -Fxq "Environment=\"TMUX_TMPDIR=$SB_TMUX\"" "$UNITS/olluter-save.service" || fail "TMUX_TMPDIR is missing from the unit"
grep -Fxq "Environment=\"XDG_STATE_HOME=$SB_STATE\"" "$UNITS/olluter-save.service" || fail "XDG_STATE_HOME is missing from the unit"
grep -Fxq 'OnUnitActiveSec=5min' "$UNITS/olluter-save.timer" || fail "the timer is not every 5 minutes"
grep -Fq 'enable --now olluter-save.timer' "$SANDBOX/systemctl.log" || fail "the timer was not enabled"
grep -q sudo "$UNITS"/* && fail "a unit uses sudo"
[ -e "$SANDBOX/crontab" ] && fail "cron was changed as well"
"$OLLUTER" --autosave status | grep -q 'systemd' || fail "status should say systemd"
if REAL=$(PATH=/usr/bin:/bin type -P systemd-analyze); then
  out=$("$REAL" verify --user "$UNITS/olluter-save.service" "$UNITS/olluter-save.timer" 2>&1 | grep -F olluter-save)
  [ -z "$out" ] || fail "systemd does not like the units: $out"
fi
ok "on writes a user timer that saves every 5 minutes"

"$OLLUTER" --autosave off | grep -q 'is off' || fail "off did not confirm"
ls "$UNITS"/olluter-save.* >/dev/null 2>&1 && fail "off left unit files behind"
grep -Fq 'disable --now olluter-save.timer' "$SANDBOX/systemctl.log" || fail "the timer was not stopped"
ok "off removes the timer"

# cron: other lines stay exactly as they are, and on twice gives one line
touch "$SANDBOX/no-systemd"
printf '# mine\n0 3 * * * backup --at 10\\%% "x"\n' > "$SANDBOX/crontab"; cp "$SANDBOX/crontab" "$SANDBOX/mine"
"$OLLUTER" --autosave on | grep -q crontab || fail "without systemd, cron should be used"
"$OLLUTER" --autosave on >/dev/null || fail "on twice failed"
[ "$(grep -c 'olluter autosave' "$SANDBOX/crontab")" = 1 ] || fail "on twice did not leave one line"
[ "$(head -n 2 "$SANDBOX/crontab")" = "$(cat "$SANDBOX/mine")" ] || fail "other cron lines changed"
"$OLLUTER" --autosave status | grep -q cron || fail "status should say cron"

# the cron line really works, in cron's bare surroundings, and keeps accents
tmux new-session -d -s 'niño ünï' || fail "could not create the accent session"
LINE=$(grep 'olluter autosave' "$SANDBOX/crontab" | sed 's/^\(\*\/5\|[^ ]*\) \* \* \* \* //')
env -i HOME="$SB_HOME" SHELL=/bin/sh PATH=/usr/bin:/bin /bin/sh -c "$LINE" || fail "the cron line failed: $LINE"
grep -Fxq 'name=niño ünï' "$RECDIR"/*.rec || fail "accents were lost in a scheduled save: $(grep -h '^name=' "$RECDIR"/*.rec)"
ok "cron works too, keeps other lines, and a scheduled save keeps accents"

"$OLLUTER" --autosave off >/dev/null || fail "off (cron) failed"
cmp -s "$SANDBOX/crontab" "$SANDBOX/mine" || fail "the crontab is not as it was: $(cat "$SANDBOX/crontab")"
touch "$SANDBOX/cron-broken"
"$OLLUTER" --autosave on >/dev/null 2>&1 && fail "on succeeded with an unreadable crontab"
cmp -s "$SANDBOX/crontab" "$SANDBOX/mine" || fail "an unreadable crontab was overwritten"
ok "off puts the crontab back, and an unreadable crontab is never overwritten"

echo "PART OK: $PASS tests"
