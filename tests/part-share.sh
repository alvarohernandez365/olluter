#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# the same list on every server (olluter --server share)
. "$(dirname "$0")/lib.sh"
fresh_state servers
. "$(dirname "$0")/hosts.sh"

menu_test "share: one list, one order, keys and identities on every server" <<'PY'
from hosts import *
H = ('home', 'one', 'two')
os.makedirs(hpath('home', 'home/.local/bin')); shutil.copy(script, hpath('home', 'home/.local/bin/olluter'))
for h in H[1:]: assert cli('--server', 'add', h, 'me@' + h, '-y')[0] == 0
assert cli('--server', 'name', 'home')[0] == 0
def ssh(h, f): return hpath(h, 'home/.ssh', f)
def lst(h): return [l.split('\t') for l in open(hpath(h, 'home/.config/olluter/servers')).read().splitlines()]
os.makedirs(hpath('one', 'home/.ssh'), 0o700); open(ssh('one', 'authorized_keys'), 'w').write('ssh-ed25519 AAAAmine me@laptop')   # no newline at the end
os.chmod(ssh('one', 'authorized_keys'), 0o600)
os.makedirs(hpath('two', 'home/.config/olluter')); open(hpath('two', 'home/.config/olluter/servers'), 'w').write('Old\tme@one\t\t/no/key\nextra\tme@extra\t\t\n')
rc, out = cli('--server', 'share'); assert rc == 1 and 'Nothing was changed' in out and not os.path.exists(ssh('two', 'authorized_keys')), out
rc, out = cli('--server', 'share', '-y'); assert rc == 1 and 'share you@this-address' in out, out
rc, out = cli('--server', 'share', 'me@home', '-y')
assert rc == 1 and "two can't reach extra" in out and 'home reaches one two' in out and 'one reaches home two' in out and 'two reaches home one' in out, out
assert [l[0] for l in lst('home')] == [l[0] for l in lst('one')] == ['home', 'one', 'two'] and [l[0] for l in lst('two')] == ['home', 'one', 'two', 'extra'], [lst(h) for h in H]
assert lst('one')[1][1:3] == ['this', 'me@one'] and lst('one')[0][1] == 'me@home' and lst('two')[1][3] == ssh('two', 'olluter_ed25519')
assert lst('home')[1][3] == ''                                                    # it could sign in already
for h in H:
    auth = open(ssh(h, 'authorized_keys')).read()
    assert auth.count('olluter:') == 2 and 'olluter:%s\n' % h not in auth and auth.count('restrict,pty ssh-ed25519 ') == 2, auth
    assert os.stat(ssh(h, 'authorized_keys')).st_mode & 0o77 == 0 and os.stat(ssh(h, 'olluter_ed25519')).st_mode & 0o77 == 0
    mine = open(ssh(h, 'olluter_ed25519')).read().split('\n')[2]
    assert not any(mine in open(ssh(o, f)).read() for o in H if o != h for f in os.listdir(hpath(o, 'home/.ssh')))   # private keys stay home
assert open(ssh('one', 'authorized_keys')).read().startswith('ssh-ed25519 AAAAmine me@laptop\n')
def everything(): return {(h, f): open(ssh(h, f)).read() for h in H for f in os.listdir(hpath(h, 'home/.ssh'))}, [lst(h) for h in H]
before = everything(); cli('--server', 'share', '-y'); assert everything() == before                    # again: nothing new
PY

menu_test "every server shows the same screen; a server can be taken out everywhere" <<'PY'
from hosts import *
session('here', 1); hsession('one', 'web', 1); hsession('two', 'job', 1)
import term
def order(s): return [w for l in s.split('\n') for w in ('home', 'one', 'two') if re.match(r'  [│|]  ' + w + r'   ', l)]
m = Menu().see('here', 'web', 'job'); assert order(m.screen()) == ['home', 'one', 'two'], m.screen(); m.chosen('here').quit()
term.script = hpath('one', 'home/.local/bin/olluter')
m = Menu(env={k: v for k, v in henv('one').items()} | {'XDG_CONFIG_HOME': hpath('one', 'home/.config')}).see('here', 'web', 'job')
assert order(m.screen()) == ['home', 'one', 'two'], m.screen()
m.chosen('web').quit(); term.script = script
rc, out = cli('--server', 'remove', 'two', '--everywhere'); assert rc == 0 and 'out of the menu of one too' in out, out
for h in ('home', 'one'):
    assert 'two' not in open(hpath(h, 'home/.config/olluter/servers')).read() and 'olluter:two' not in open(hpath(h, 'home/.ssh/authorized_keys')).read()
assert 'AAAAmine' in open(hpath('one', 'home/.ssh/authorized_keys')).read()
PY

menu_test "a server that is off is left out, and joins when share runs again" <<'PY'
from hosts import *
assert cli('--server', 'add', 'evil', 'me@evil', '-y')[0] == 0; flag('evil', 'down')
rc, out = cli('--server', 'share', '-y'); assert rc == 1 and 'evil: offline. It is left out for now' in out, out
flag('evil', 'down', False); rc, out = cli('--server', 'share', '-y'); assert rc == 0 and 'All set' in out and 'evil reaches home one' in out, out
PY
echo "PART OK: $PASS tests"
