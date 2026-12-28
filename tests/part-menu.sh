#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# the menu itself, seen through a pseudo-terminal
. "$(dirname "$0")/lib.sh"
fresh_state states
menu_test "states, counts, filters and empty views" <<'PY'
session('alpha', 1, note='the web shop'); session('beta', 2); session('gamma', 3)
save(); tmux('kill-session', '-t', '=gamma:'); save()
m = Menu().see('[All 3]', 'Active 2', 'Quiet 0', 'Archived 1')
assert '● Active' in m.row('alpha') and '▪ Archived' in m.row('gamma'), m.screen()
m.key('f').see('[Active 2]'); assert m.row('beta') and not m.row('gamma')
m.key('f').see('[Quiet 0]', 'No sessions match this view')
m.key('f').see('[Archived 1]'); assert m.row('gamma') and not m.row('alpha')
m.key('f').see('[All 3]').quit()
m = Menu(env={'OLLUTER_ACTIVE_MINUTES': '0'}).see('Active 0', 'Quiet 2'); assert '○ Quiet' in m.row('alpha'); m.quit()
PY

menu_test "search finds names and notes literally, and actions hit the row that is shown" <<'PY'
session('odd.*[x]? "q" \'s\'', 4)
odd = tmux('list-sessions', '-F', '#{session_name}')[1].split('\n'); odd = [n for n in odd if n.startswith('odd')][0]
m = Menu().see('[All 4]')
m.key('/', 'BETA').see('Search: BETA'); m.wait('only beta', lambda s: m.row('beta') and not m.row('alpha'))
m.key('CTRL-U', 'web SHOP'); m.wait('alpha by its note', lambda s: m.row('alpha') and not m.row('beta'))
m.key('CTRL-U', '*[x]? "q" \'s'); m.wait('the odd name', lambda s: m.row(odd) and not m.row('alpha'))
m.key('CTRL-U', '.*a').see('No sessions match this search')
m.key('ESC').see('Search cleared', 'alpha')
m.key('/', 'beta', 'ENTER').chosen('beta')
m.key('2', ' ').see('What do you want to do with beta?').key('b')
m.key('1').gone('What do you').key('ENTER').see('not in this view')
m.key('c').see('Close "beta"?').key('y').see('Closed beta')
assert running('alpha') and running(odd) and not running('beta')
m.quit()
PY

fresh_state archive
menu_test "archive asks first, No keeps it, Yes saves it and shows everything saved" <<'PY'
session('work', 2, 'printf "MARK\\033[31mRED\\n"; exec sleep 700', note='my note'); session('other', 5)
tmux('new-window', '-d', '-t', '=work:', '-n', 'second')
m = Menu().see('work').chosen('work').see('MARK')
for no in ('n', 'ENTER', 'ESC', 'x'):
    m.key('a').see('Archive "work"?', 'No, go back').key(no).see('Cancelled'); assert running('work'), no
m.key('a').see('Archive "work"?').key('RIGHT', 'ENTER').see('Archived work')
assert not running('work') and running('other') and 'status=archived' in records('work')[0]
m.wait('archived row', lambda s: '▪ Archived' in m.row('work')).chosen('work')
m.see('Windows (2)', 'second', 'Folder   /tmp', 'running: sleep 700', 'my note', 'last active', 'Last screen', 'MARK')
m.key('a').see('already archived'); m.quit()
PY

menu_test "bring back an archived session; a taken name is explained, not doubled" <<'PY'
m = Menu().see('work').chosen('work').key('o').see('Restored work')
assert running('work'); m.wait('running row', lambda s: '● Active' in m.row('work'))
m.key('a').see('Archive "work"?').key('y').see('Archived work')
session('work', 7)                                  # a new session with the archived one's name
m.wait('both rows', lambda s: s.count('  work ') >= 2 and '[All 3]' in s)
m.chosen('work').key('o').see('a running session already uses that name')
m.key('r').see('Rename "work"').key('CTRL-U', 'work old', 'ENTER').see('Renamed to work old').chosen('work old')
m.key('o').see('Restored work old'); assert running('work') and running('work old')
save(); assert len(records('work')) == 1 and len(records('work old')) == 1
m.quit()
PY

menu_test "remove names the session, defaults to No, and is final after Yes" <<'PY'
m = Menu().see('work old').chosen('work old').key('a').see('Archive "work old"?').key('y').see('Archived work old')
for no in ('ENTER', 'n'):
    m.key('c').see('Remove the record of "work old"?').key(no).see('Cancelled'); assert records('work old')
m.key('c').see('Remove the record').key('y').see('Removed the record of work old').gone('Archived 1')
assert not records('work old'); m.quit()
PY

menu_test "a session that cannot be saved is never closed" <<'PY'
save(); m = Menu().see('work').key('7').chosen('work')
quiet = lambda: until('no save running', lambda: not os.path.exists(recdir + '/../lock'))
quiet(); os.rename(recdir, recdir + '.away'); open(recdir, 'w').close()        # the folder cannot be used
m.key('a').see('Archive "work"?').key('y').see("can't write in", 'Nothing was archived'); assert running('work')
os.remove(recdir); os.rename(recdir + '.away', recdir)
rec = [f for f in glob.glob(recdir + '/*.rec') if '\nname=work\n' in open(f).read()][0]
quiet(); os.remove(rec); os.mkdir(rec)                                         # this one record cannot be written
m.key('a').see('Archive "work"?').key('y').see('so it was not closed'); assert running('work')
subprocess.run(['rm', '-r', rec], check=True); m.quit()
PY

fresh_state restart
menu_test "after a restart: opens without starting tmux, brings back one, then all" <<'PY'
for i, n in enumerate(('one', 'two', 'three', 'kept'), 1): session(n, i)
tmux('split-window', '-d', '-t', '=two:', '-c', '/usr')
save()
m = Menu().see('kept').key('DOWN', 'DOWN', 'DOWN').chosen('kept').key('a').see('Archive').key('y').see('Archived kept'); m.quit()
until('no save running', lambda: not os.path.exists(recdir + '/../lock'))
tmux('kill-server'); until('server gone', lambda: tmux('list-sessions')[0] != 0)
open(recdir + '/broken.rec', 'w').write('format=1\nname=broken\nEND 12\n')
open(recdir + '/empty.rec', 'w').close()
m = Menu().see('Not running since restart: 3', '2 damaged records skipped', 'Archived 4')
assert '✕ Not running' in m.row('one'), m.screen()
m.chosen('one').key('DOWN').chosen('two').see('Not running since restart  ')
assert tmux('list-sessions')[0] != 0, 'looking at the menu started tmux'
m.key('o').see('Restored two', 'since restart: 2').chosen('two')
assert running('two') and not running('one')
assert tmux('list-panes', '-t', '=two:', '-F', '#{pane_current_path}')[1].split('\n') == ['/tmp', '/usr']
m.key('g').see('Restored 2 sessions').gone('since restart')
assert running('one') and running('three') and not running('kept')
m.key('g').see('Nothing to bring back')
save(); assert all(len(records(n)) == 1 for n in ('one', 'two', 'three', 'kept')); m.quit()
PY

fresh_state keys
menu_test "notes, renaming, new sessions, reordering, renumbering, help and leaving" <<'PY'
session('first', 1); session('second', 2); session('third', 6)
save(); tmux('kill-session', '-t', '=third:'); save()
slots = lambda: dict(l.split('|') for l in tmux('list-sessions', '-F', '#{session_name}|#{@olluter_slot}')[1].split('\n'))
m = Menu().see('third').chosen('first')
m.key('e').see('Note for "first"').key('café ünï', 'ENTER').see('Note saved', 'café ünï')
m.key('r').see('Rename "first"').key('CTRL-U', 'a.b#h', 'ENTER').see('Renamed to a-b#h').chosen('a-b#h'); assert running('a-b#h')
m.key('6').chosen('third').key('e').see('Note for "third"').key('saved note', 'ENTER').see('Note saved', 'saved note')
assert 'note=saved note\n' in records('third')[0]
m.key('s').see('Renumbered: 1 to 3'); assert 'slot=3\n' in records('third')[0]
m.key('p').see('Moving "third"').key('UP').see('now in slot 2'); assert slots()['second'] == '3'
m.key('ESC').see('back as it was'); assert slots()['second'] == '2' and 'slot=3\n' in records('third')[0]
m.key('1').chosen('a-b#h').key('p').see('Moving').key('DOWN').see('now in slot 2').key('ENTER').see('to slot 2')
assert slots() == {'a-b#h': '2', 'second': '1'}
m.key('n').see('New session').key('third', 'ENTER').see('is a saved session').chosen('third'); assert not running('third')
m.key('n').see('New session').key('fourth', 'ENTER').see('Add a note').key('hello', 'ENTER').see('What do you want to do with fourth?', 'hello')
m.key('ESC').chosen('fourth'); assert slots()['fourth'] == '4'
m.key('?').see('On the list', 'ctrl-x or q').key('DOWN').key('x').see('Details')
m.key('n').see('New session').key('ESC').see('Cancelled'); m.quit('CTRL-X')
PY

menu_test "opening a session and coming back" <<'PY'
m = Menu().see('fourth').chosen('second')
m.key('o'); until('attached', lambda: '1' in tmux('display-message', '-p', '-t', '=second:', '#{session_attached}')[1])
tmux('detach-client', '-s', '=second'); m.see('Back from second').chosen('second'); m.quit()
PY

fresh_state keys
menu_test "Enter opens, Shift and an arrow change the order, rows say what is running" <<'PY'
session('aa', 1, 'sleep 700'); session('bb', 2); tmux('new-window', '-d', '-t', '=bb:')
m = Menu().see('aa', 'bb'); m.wait('program', lambda s: 'sleep' in m.row('aa') and 'x2' in m.row('bb'))
assert 'Move to server' not in m.screen()                       # there is only one computer
m.chosen('aa').key('SHIFT_DOWN').wait('swapped', lambda s: ' 2  aa' in m.row('aa') and ' 1  bb' in m.row('bb')).see('Moved aa to slot 2')
m.key('SHIFT_UP').wait('back', lambda s: ' 1  aa' in m.row('aa')).key('m').see('no other server yet')
m.key('ENTER'); until('attached', lambda: tmux('list-clients')[1]); tmux('detach-client', '-s', '=aa'); m.see('Back from aa').quit()
PY
fresh_state tall
menu_test "the details are complete for a session in a tall terminal" <<'PY'
tmux('new-session', '-d', '-x', '100', '-y', '70', '-s', 'tall', '-c', '/tmp', 'seq 1 65; echo the end; exec sleep 700')
Menu().see('Windows', 'Folder   /tmp', 'Running  sleep', 'the end').quit()
PY

menu_test "the live view follows a session without opening it, and w turns it off again" <<'PY'
for n in tmux('list-sessions', '-F', '#{session_name}')[1].split('\n'):
    if n: tmux('kill-session', '-t', '=%s:' % n)
session('show', 1, 'echo line one; exec sh', note='a note that the live view leaves out')
m = Menu(env={'OLLUTER_FAKE_STATS': '1.00|4|2000000|8000000|30|100|51'}).see('show', 'line one', 'Windows', 'Computer Load 25%  Memory 25%  Disk 30%  51°C')
m.key('w').see('Live view is on', 'Live view   (w turns it off)', 'w Live view off')
tmux('send-keys', '-t', '=show:', 'for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30; do echo row-$i-; done', 'Enter')
m.see('row-30-', 'row-12-'); assert 'a note that' not in m.screen().split('Details')[1] and 'Windows' not in m.screen(), m.screen()
m.key('w').see('Live view is off', 'Windows', 'a note that the live view leaves out')
m.key('i').see('- servers', 'Temp'); assert re.search(r'\S+ +1 +25% +25% +30% +51°C', m.screen()), m.screen()
m.key('x').see('Details').quit()
Menu(env={'OLLUTER_WATCH': '1'}).see('Live view   (w turns it off)').quit()
PY
echo "PART OK: $PASS tests"
