#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# servers that restart, lose their disk or cannot be trusted, and every window size
. "$(dirname "$0")/lib.sh"
fresh_state servers
. "$(dirname "$0")/hosts.sh"

menu_test "two servers with a few sessions" <<'PY'
from hosts import *
for h in ('one', 'two'): assert cli('--server', 'add', h, 'me@' + h, '-y')[0] == 0
assert cli('--server', 'name', 'home')[0] == 0
session('local', 1); hsession('one', 'first', 1); hsession('one', 'jobs', 2)
hsession('two', 'build', 1, note='my note'); hsession('two', 'first', 2)
PY

menu_test "a restart of one server, and a server that lost its disk" <<'PY'
from hosts import *
save(); htmux('two', 'kill-server')
m = Menu().see('Not running since restart: 2'); m.key('g').see('Restored 2 sessions'); assert sorted(names('two')) == ['build', 'first']
m.quit(); save(); htmux('two', 'kill-server'); shutil.rmtree(hpath('two', 'state')); os.mkdir(hpath('two', 'state'))
save(); assert len(copies('two')) == 2                                        # not tidied away
m = Menu().see('▪ Saved copy'); m.key('/', 'build', 'ENTER').chosen('build').see('my note')
m.key('o').see('brought back?').key('3').see('Restored "build"'); until('build', lambda: names('two') == ['build'])
m.key('/', 'CTRL-U', 'first', 'ENTER'); m.see('▪ Saved copy').chosen('first'); m.key('DOWN').see('Saved copy  ·  last active'); m.key('c').see('Remove the record').key('y').see('Removed the saved copy')
m.quit()
PY

menu_test "a hostile server can only show text" <<'PY'
from hosts import *
bin = hpath('evil', 'home/.local/bin'); os.makedirs(bin)
with open(bin + '/olluter', 'w') as f: f.write(r'''#!/bin/bash
read -r l
printf 'olluter-agent 1 2.1.0 a[$(touch %s/pwned)] ../../x\n' "$HOSTS"
row() { local IFS=$'\037'; printf 'R %%s\n' "$*"; }
row 1 active 'a[$(touch '"$HOSTS"'/pwned)]' 1 'x[0]' 1 'b[$(touch '"$HOSTS"'/pwned)]' id1 $'esc\e]0;title\a\e[2Jname' $'n\e[31m'
row 1 active 1 1 1 0 99999999999999999999 ../../../etc/x traversal n
row 1 $'bad\e' 1 1 1 0 08 'x;touch pwned' semi n
row 1 active 1 1 1 0 08 good good n
echo 'C 1 1 ../../../../evil'; echo 'C 5 5 .hidden'
echo "D T|$(printf '\e[2Jboo')"; echo END
'''.replace('%%', '%').replace('%s/pwned)] ../', '%s/pwned)] ../'))
os.chmod(bin + '/olluter', 0o755)
rc, out = cli('--server', 'add', 'evil', 'me@evil', '-y'); assert rc == 0, out
save()
m = Menu().see('good', 'evil'); assert not m.row('traversal') and not m.row('semi') and 'esc' in m.screen(), m.screen()
m.key('/', 'good', 'ENTER').chosen('good').see('boo'); assert m.scrolled == 0
m.quit(); assert not os.path.exists(HOSTS + '/pwned') and not copies('evil')
assert cli('--server', 'remove', 'evil')[0] == 0
PY

menu_test "the grouped screen is straight in every window size" <<'PY'
from hosts import *
for i in range(3, 12): hsession('two', 't%d' % i, i)
def shot(size):
    m = Menu(*size).see('servers', 't3' if size[1] > 24 else 'local'); m.wait('answers', lambda s: 'connecting' not in s)
    for step in range(14):
        s = m.screen(); body = [l for l in s.split('\n') if l.startswith('  │')]
        assert m.scrolled == 0 and sum('❯' in l for l in body) == 1 and len({len(l) for l in body}) == 1, s
        m.key('DOWN').wait('a change', lambda n: n != s)
    m.quit()
for size in ((44, 18), (80, 24), (130, 36)): shot(size)
PY

echo "PART OK: $PASS tests"
