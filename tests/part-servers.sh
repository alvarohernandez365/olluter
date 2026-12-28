#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# other servers in the same menu, with a stand-in for ssh: no network is used
. "$(dirname "$0")/lib.sh"
fresh_state servers
. "$(dirname "$0")/hosts.sh"

menu_test "servers are added, installed, listed, renamed and removed from the command line" <<'PY'
from hosts import *
rc, out = cli('--server', 'add', 'one', 'me@one'); assert rc == 1 and 'Nothing was changed' in out, out
assert not os.path.exists(hpath('one', 'home/.local/bin/olluter'))
for h in ('one', 'two'):
    rc, out = cli('--server', 'add', h, 'me@' + h, '-y')
    assert rc == 0 and 'Added ' + h in out and 'Automatic saving is on' in out, out
    assert open(hpath(h, 'home/.local/bin/olluter')).read() == open(script).read()
assert cli('--server', 'name', 'home')[0] == 0
rc, out = cli('--server', 'list'); assert 'home   (this computer)' in out and 'one   me@one   olluter 3.' in out and 'two   me@two' in out, out
for bad in (('ONE', 'me@two'), ('a b', 'me@two'), ('x', '-oProxyCommand=touch /tmp/no'), ('x', 'a;b'), ('x', 'me@nowhere'), ('x',), ('x', 'me@two', '--port', '1;2'), ('x', 'me@two', '--key', '/no/key')):
    rc, out = cli('--server', 'add', *bad, '-y'); assert rc != 0 and 'Added' not in out, (bad, out)
flag('two', 'denied'); rc, out = cli('--server', 'add', 'x', 'me@two', '-y'); assert rc == 1 and 'ssh-copy-id me@two' in out, out
assert 'sign-in refused' in cli('--server', 'list')[1]; flag('two', 'denied', False)
rc, out = cli('--server', 'remove', 'two'); out2 = cli('--server', 'list')[1]; assert rc == 0 and 'two' not in out2, (out, out2)
assert cli('--server', 'remove', 'two')[0] == 1
assert cli('--server', 'add', 'two', 'me@two')[0] == 0                # olluter is there already: no question
f = hpath('two', 'home/.local/bin/olluter'); os.chmod(f, 0o644)            # like a home folder that allows no programs
assert '2 sessions' not in cli('--server', 'list')[1] and 'two   me@two   olluter 3.' in cli('--server', 'list')[1]
subprocess.run(['bash', f, '--autosave', 'on'], env=dict(henv('two'), XDG_CONFIG_HOME=hpath('two', 'cfg')), stdout=subprocess.DEVNULL)
unit = open(hpath('two', 'cfg/systemd/user/olluter-save.service')).read(); assert re.search(r'ExecStart=/\S*bash "[^"]*/olluter" --save', unit), unit
rc, out = cli('--server', 'update'); assert rc == 0 and out.count('is on') == 2, out
PY

menu_test "every action works on a session of another server" <<'PY'
from hosts import *
session('local', 1); hsession('one', 'web', 1, note='the shop'); hsession('one', 'jobs', 2, 'echo hello from one; exec sleep 700')
m = Menu().see('3 servers', 'home', 'one', 'two', 'no sessions', '[All 3]')
assert ' 1  local' in m.row('local') and ' 2  web' in m.row('web') and ' 3  jobs' in m.row('jobs'), m.screen()
m.key('3').see('hello from one', 'Server   one')
m.key('2', 'e').see('Note for "web"', 'the shop')
odd = '''it's "$(touch /tmp/olluter-no)" `id` \\n %s; # ñ'''
m.key('CTRL-U', odd, 'ENTER').see('Note saved'); assert opt('one', 'web', '@olluter_note') == odd, opt('one', 'web', '@olluter_note')
assert not os.path.exists('/tmp/olluter-no')
m.key('r').see('Rename "web"').key('CTRL-U', "sh'op $x", 'ENTER').see('Renamed to'); assert "sh'op -x" in names('one')   # "$" becomes "-"
m.key('r').see('Rename').key('CTRL-U', 'jobs', 'ENTER').see('already exists')
m.key('r').see('Rename').key('CTRL-U', 'local', 'ENTER').see('Renamed to local')       # another server may use the same name
m.key('r').see('Rename').key('CTRL-U', 'web', 'ENTER').see('Renamed to web')
m.key('a').see('Archive "web" on one?').key('y').see('Archived web'); assert names('one') == ['jobs'] and running('local')
m.key('o').see('Restored web'); assert 'web' in names('one') and opt('one', 'web', '@olluter_note') == odd
m.key('c').see('Close "web" on one?').key('ENTER').see('Nothing was changed'); assert 'web' in names('one')
m.key('c').see('Close "web"').key('y').see('Closed web'); assert names('one') == ['jobs']
# open: attach for real, then detach from the other side
m.wait('jobs', lambda s: m.row('jobs')); m.key('/', 'jobs', 'ENTER').chosen('jobs').key('o')
until('attached', lambda: htmux('one', 'list-clients')); htmux('one', 'detach-client', '-s', '=jobs')
m.see('Back from jobs on one').key('/', 'ESC').see('[All 2]')
m.quit()
PY

menu_test "new sessions, one server at a time, order and numbers" <<'PY'
from hosts import *
m = Menu().see('[All 2]')
m.key('n').see('Where should the new session run?', '1 home', '2 one', '3 two').key('3').see('New session on two')
m.key('build', 'ENTER').see('Add a note').key('my note', 'ENTER').see('What do you want to do with build on two?')
assert names('two') == ['build'] and opt('two', 'build', '@olluter_note') == 'my note' and not running('build')
m.key('b').key('n').see('Where should').key('ESC').see('Cancelled')
m.key('v').see('home', '[All 1]').gone('jobs')
m.key('v').see('[All 1]', 'jobs', '(free)'); assert ' 2  jobs' in m.row('jobs'), m.screen()         # its own number
m.key('1', 'ENTER').see('New session on one in slot 1').key('first', 'ENTER').see('Add a note').key('ENTER').see('first on one?')
assert opt('one', 'first', '@olluter_slot') == '1'
m.key('b').chosen('first').key('p').see('Moving "first"').key('DOWN').wait('swap', lambda s: ' 2  first' in m.row('first') and ' 1  jobs' in m.row('jobs'))
m.key('ENTER').see('Moved first to slot 2'); assert opt('one', 'first', '@olluter_slot') == '2'
m.key('p').see('Moving').key('UP').wait('slot 1', lambda s: ' 1  first' in m.row('first')).key('ESC').see('Cancelled'); assert ' 2  first' in m.row('first')
htmux('one', 'set-option', '-t', '=first:', '@olluter_slot', '5'); m.wait('slot 5', lambda s: ' 5  first' in m.row('first'))
m.key('s').see('Renumbered'); assert opt('one', 'first', '@olluter_slot') == '2'
m.key('v').see('build').key('v').see('3 servers', '[All 4]')
m.key('/', 'first', 'ENTER').chosen('first').key('/', 'CTRL-U', 'ENTER').key('p').see('Moving "first"').key('DOWN', 'UP').wait('order', lambda s: opt('one', 'first', '@olluter_slot') == '1')
m.key('ENTER').see('Moved first'); assert opt('two', 'build', '@olluter_slot') == '1' and opt('one', 'jobs', '@olluter_slot') == '2'
m.key('s').see('just counted').quit()
PY

menu_test "copies: collected by --save, private, fresh, and tidied when a session is closed" <<'PY'
from hosts import *
save(); assert len(copies('one')) == 2 and len(copies('two')) == 1, copies('one')
assert sorted(open(f, 'rb').read() for f in copies('one')) == sorted(open(f, 'rb').read() for f in hrecords('one'))
assert all(os.stat(f).st_mode & 0o77 == 0 for f in copies('one') + copies('two'))
hsession('one', 'gone', 7); save(); assert len(copies('one')) == 3
m = Menu().see('gone'); m.key('/', 'gone', 'ENTER').chosen('gone').key('c').see('Close "gone"').key('y').see('Closed gone').quit()
save(); assert len(copies('one')) == 2
flag('one', 'down'); save(); assert len(copies('one')) == 2; flag('one', 'down', False)
left = [f for f in os.listdir(os.path.dirname(recdir)) if f.startswith('run.')]; assert not left, left
PY

menu_test "an offline server stays visible, is never changed, and its sessions can move" <<'PY'
from hosts import *
flag('one', 'down'); m = Menu().see('one', 'offline, last seen', '✕ Offline', 'build')
assert m.row('jobs') and 'Active' in m.row('build')
m.key('/', 'jobs', 'ENTER').chosen('jobs').see('hello from one')                      # from the copy
m.key('c').see("can't be reached").key('e').see("can't be reached")
m.key('o').see('Where should "jobs" be brought back?', '1 home', '2 two').key('1').see('Restored "jobs"')
until('jobs here', lambda: running('jobs')); assert 'Was running: ' in tmux('capture-pane', '-p', '-S', '-', '-t', '=jobs:')[1]
m.key('/', 'first', 'ENTER').key('/', 'CTRL-U', 'first', 'ENTER').chosen('first').key('o').see('brought back?').key('2').see('Restored "first"')
assert 'first' in names('two')
flag('one', 'down', False); m.key('ESC'); m.wait('one is back', lambda s: 'offline' not in s.lower()); assert sorted(names('one')) == ['first', 'jobs']
m.quit()
PY

menu_test "a server that does not answer never holds up the menu" <<'PY'
from hosts import *
flag('one', 'slow'); m = Menu().see('connecting'); m.key('1').chosen('local')
t = time.time()
for i in range(20): m.key('?').see('all keys').key('x').see('Details')
assert time.time() - t < 8, 'slow: %.1f s' % (time.time() - t)
m.quit(); flag('one', 'slow', False)
PY

menu_test "how busy every server is, the one with the most room, and a live view of a session there" <<'PY'
from hosts import *
for h in ('one', 'two'):
    for f in ('slow', 'down', 'denied'): flag(h, f, False)
    for n in names(h): htmux(h, 'kill-session', '-t', '=%s:' % n)
open(hpath('one', 'stats'), 'w').write('0.80|8|4000000|16000000|50|100|47')
open(hpath('two', 'stats'), 'w').write('7.20|8|15000000|16000000|95|100|88')
hsession('one', 'ticker', 1, 'echo first words; exec sh')
m = Menu(env={'OLLUTER_FAKE_STATS': '4.00|8|8000000|16000000|10|100|'}).see('ticker', 'i Servers', 'w Live view')
m.key('i').see('- servers', 'Sessions', 'Temp', 'most room')
rows = {l.split()[0]: l for l in m.screen().split('\n') if l.split() and l.split()[0] in ('home', 'one', 'two')}
assert re.search(r'home +\d+ +50% +50% +10% +- *$', rows['home']), rows
assert re.search(r'one +1 +10% +25% +50% +47°C +✓ most room', rows['one']), rows
assert re.search(r'two +0 +90% +93% +95% +88°C *$', rows['two']), rows
m.key('x').see('Details'); find = lambda name: m.key('/', 'CTRL-U', name, 'ENTER').chosen(name)
find('ticker'); m.see('Server   one', 'Load 10%  Memory 25%  Disk 50%  47°C', 'first words')
# a new session: every server says how busy it is, and the highlight starts on the one with the most room
m.key('ESC').see('Search cleared').key('n').see('Where should the new session run?', 'one has the most room.', 'home (50% busy)', 'one (25% busy)', 'two (93% busy)')
m.key('ENTER').see('New session on one').key('ESC').see('No session was created')
# the live view follows the screen there without a key being pressed
find('ticker'); m.key('w').see('Live view is on', 'Live view   (w turns it off)', 'first words')
assert 'Windows' not in m.screen().split('Live view   (w')[1]
htmux('one', 'send-keys', '-t', '=ticker:', 'echo second" "words', 'Enter'); m.see('second words')
m.key('w').see('Live view is off', 'Folder')
# what a server says about itself is never trusted: nonsense is simply not shown
open(hpath('two', 'stats'), 'w').write('$(touch /tmp/olluter-no2)|x|999999999999999999999|1|;|`id`|-5')
open(hpath('one', 'stats'), 'w').write('0.10|4|1|0|7|3|900')
m.key('i').wait('nonsense left out', lambda s: re.search(r'two +0 +not known', s) and re.search(r'one +1 +2% +- +- +- ', s))
assert not os.path.exists('/tmp/olluter-no2'); m.key('x').quit()
PY

echo "PART OK: $PASS tests"
