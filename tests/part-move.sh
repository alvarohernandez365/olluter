#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# moving a session to another server, with a stand-in for Claude Code
. "$(dirname "$0")/lib.sh"
fresh_state servers
. "$(dirname "$0")/hosts.sh"

# every pretend server has its own home folder, also inside its sessions
cat > "$SB_HOME/.bash_profile" <<EOF
case \$TMUX in "$HOSTS"/*) h=\${TMUX#"$HOSTS/"}; export HOME="$HOSTS/\${h%%/*}/home" ;; esac
export PATH="\$HOME/.local/bin:$PATH"
PS1='\$ '
EOF
cat > "$SANDBOX/claude" <<EOF
#!/bin/bash
case \$TMUX in "$HOSTS"/*) h=\${TMUX#"$HOSTS/"}; export HOME="$HOSTS/\${h%%/*}/home" ;; esac
id=11111111-2222-3333-4444-555555555555; [ "\$1" = --resume ] && id=\$2
[ -e "\$HOME/claude-broken" ] && { echo "Claude can't start"; exit 1; }
status=idle; [ -e "\$HOME/claude-busy" ] && status=busy
mkdir -p "\$HOME/.claude/sessions"
echo "{\"pid\":\$\$,\"sessionId\":\"\$id\",\"cwd\":\"\$PWD\",\"status\":\"\$status\"}" > "\$HOME/.claude/sessions/\$\$.json"
echo "Claude here, conversation \$id in \$PWD"
exec -a claude sleep 1000
EOF
chmod +x "$SANDBOX/claude"
for h in home one two; do mkdir -p "$HOSTS/$h/home/.local/bin"; done
for h in home one; do cp "$SANDBOX/claude" "$HOSTS/$h/home/.local/bin/claude"; done
touch "$HOSTS/two/noclaude"
export SHELL=/bin/bash

cat > "$PYLIB/moves.py" <<'PY'
from hosts import *
A = 'aaaaaaaa-1111-4222-8333-444444444444'
def slug(p): return re.sub('[^A-Za-z0-9]', '-', os.path.realpath(p))
def chat(h, folder, text, id=A):
    d = hpath(h, 'home/.claude/projects', slug(hpath(h, 'home', folder))); os.makedirs(d + '/' + id, exist_ok=True)
    open(d + '/%s.jsonl' % id, 'w').write(text); open(d + '/%s/tool.txt' % id, 'w').write('tool')
def chats(h, id=A): return glob.glob(hpath(h, 'home/.claude/projects/*/%s.jsonl' % id))
def write(h, path, text, age=0):
    p = hpath(h, 'home', path); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'w').write(text)
    t = time.time() - age; os.utime(p, (t, t))
def read(h, path): return open(hpath(h, 'home', path)).read()
def claude(h, name, folder='', id=A, note=None):
    htmux(h, 'new-session', '-d', '-s', name, '-c', hpath(h, 'home', folder), hpath(h, 'home/.local/bin/claude') + ' --resume ' + id)
    until('claude', lambda: 'Claude here' in screen(h, name))
    if note: htmux(h, 'set-option', '-t', '=%s:' % name, '@olluter_note', note)
def screen(h, name): return htmux(h, 'capture-pane', '-p', '-J', '-S', '-', '-t', '=%s:' % name)
def leftovers(): return [p for h in ('home', 'one', 'two') for p in glob.glob(hpath(h, 'home/**/.olluter-move.*'), recursive=True) + glob.glob(hpath(h, 'home/.olluter-move.*')) + glob.glob(hpath(h, 'home/.claude/.olluter-move.*'))]
def find(m, name): return m.key('/', 'CTRL-U', name, 'ENTER').chosen(name)
PY
export PYTHONPATH=$PYLIB

menu_test() {  # as in lib.sh, with moves.py
  { echo 'from term import *'; cat; } > "$SANDBOX/t.py"
  PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=$TESTS:$PYLIB python3 "$SANDBOX/t.py" "$OLLUTER" "$RECDIR" || fail "$1"
  ok "$1"
}

menu_test "a Claude session moves with its conversation, note and folder, and comes back" <<'PY'
from moves import *
for h in ('one', 'two'): assert cli('--server', 'add', h, 'me@' + h, '-y')[0] == 0
assert cli('--server', 'name', 'home')[0] == 0
write('home', "projects/ollu shop/it's #1.txt", 'v1', 100); write('home', 'projects/ollu shop/run.sh', 'go'); os.chmod(hpath('home', 'home/projects/ollu shop/run.sh'), 0o755)
write('home', 'projects/other/x', 'x')
chat('home', '', 'talk 1\n'); claude('home', 'OlluShop #1 Game', note="it's $(mine)")
session('keep', 5)
m = Menu().see('OlluShop #1 Game', 'keep'); find(m, 'OlluShop #1 Game').key('m').see('to which server?', '1 one', '2 two').key('1')
m.see('Should ~/projects/ollu shop go along', 'Yes, copy it').key('ENTER').see('Claude goes on there with the same conversation', 'the one on home is archived', 'No, go back')
m.key('ENTER').see('Nothing was moved'); assert names('one') == [] and running('OlluShop #1 Game')           # the safe answer is no
m.key('m').see('to which server?').key('1').see('go along').key('ENTER').see('No, go back').key('y').see('Moved OlluShop #1 Game to one')
assert names('one') == ['OlluShop #1 Game'] and not running('OlluShop #1 Game') and running('keep')
assert opt('one', 'OlluShop #1 Game', '@olluter_note') == "it's $(mine)"
assert read('one', "projects/ollu shop/it's #1.txt") == 'v1' and os.access(hpath('one', 'home/projects/ollu shop/run.sh'), os.X_OK) and not os.path.exists(hpath('one', 'home/projects/other'))
c, = chats('one'); assert open(c).read() == 'talk 1\n' and os.path.basename(os.path.dirname(c)) == slug(hpath('one', 'home')) and os.path.exists(c[:-6] + '/tool.txt'), c
assert 'conversation %s in %s' % (A, hpath('one', 'home')) in screen('one', 'OlluShop #1 Game'), screen('one', 'OlluShop #1 Game')
assert '\nstatus=archived\n' in records('OlluShop #1 Game')[0] and read('home', "projects/ollu shop/it's #1.txt") == 'v1'
m.wait('highlight on the new one', lambda s: re.search(r'❯ +\d+  OlluShop #1 Game .*Active', s))
# work goes on there; then back: newer files come along, a file that is newer here stays
open(c, 'a').write('talk 2\n'); write('one', "projects/ollu shop/it's #1.txt", 'v2', 10); write('one', 'projects/ollu shop/sub/new', 'n'); write('one', 'projects/ollu shop/clash', 'old', 500)
write('home', 'projects/ollu shop/clash', 'newer at home', 5)
m.key('m').see('to which server?', '1 home', '2 two').key('1').see('is on home already').key('2').see('are newer on home stay').key('y').see('Moved OlluShop #1 Game to home', '1 new, 1 updated, 1 newer there and kept')
assert read('home', "projects/ollu shop/it's #1.txt") == 'v2' and read('home', 'projects/ollu shop/sub/new') == 'n' and read('home', 'projects/ollu shop/clash') == 'newer at home'
old = [open(p).read() for p in [os.path.join(d, x) for d, _, fs in os.walk(hpath('home', 'state/olluter/replaced')) for x in fs]]; assert sorted(o for o in old if 'format=1' not in o) == ['talk 1\n', 'tool', 'v1'], old
assert [open(p).read() for p in chats('home')] == ['talk 1\ntalk 2\n'] and running('OlluShop #1 Game') and names('one') == [] and not leftovers()
assert len(records('OlluShop #1 Game')) <= 1 and m.screen().count('OlluShop #1 Game  ') == 3, m.screen()      # its old copy here is gone
m.quit()
PY

menu_test "between two other servers, a folder of one's own choice, and a server without Claude" <<'PY'
from moves import *
B = A.replace('a', 'b'); write('one', 'work/notes/a', '1'); write('one', 'work/notes/sub/b', '2')
os.makedirs(hpath('one', 'home/work/notes/.git')) ; chat('one', 'work/notes', 'hi\n', B); claude('one', 'plans', 'work/notes', B)
htmux('one', 'new-window', '-d', '-t', '=plans:', '-n', 'job', 'sleep 900')
m = Menu().see('plans'); find(m, 'plans').key('m').see('1 home', '2 two').key('2').see('Should ~/work/notes go along').key('3').see('Which folder should go along?')
m.key('CTRL-U', '../../etc', 'ENTER').see('Should a project folder go along?').key('2').see('Which folder').key('CTRL-U', '~/work/notes/sub', 'ENTER').see('Should ~/work/notes/sub go along').key('ENTER')
m.see('Claude is not installed on two', 'not started again: sleep 900').key('y').see('Moved plans to two')
assert names('two') == ['plans'] and names('one') == [] and read('two', 'work/notes/sub/b') == '2' and not os.path.exists(hpath('two', 'home/work/notes/a')) and chats('two', B) == []
assert htmux('two', 'list-windows', '-t', '=plans:', '-F', '#{window_name}').split('\n')[1] == 'job'
assert 'claude --resume ' + B in screen('two', 'plans') and '#{pane_current_path}' and htmux('two', 'display-message', '-p', '-t', '=plans:0', '#{pane_current_path}') == hpath('two', 'home/work/notes')
m.quit()
PY

menu_test "whatever goes wrong, the original keeps running" <<'PY'
from moves import *
C = A.replace('a', 'c'); chat('home', '', 'c\n', C); claude('home', 'solid', '', C); write('home', 'projects/solid/big', 'x' * 100)
pid = lambda: tmux('display-message', '-p', '-t', '=solid:', '#{pane_pid}')[1]
p = pid(); same = lambda: running('solid') and pid() == p and not leftovers()
m = Menu().see('solid'); find(m, 'solid')
hsession('one', 'solid', 1); m.wait('two of them', lambda s: s.count(' solid ') >= 2); m.chosen('solid').key('m').see('to which').key('1').see('already runs a session called "solid"')
htmux('one', 'kill-session', '-t', '=solid'); m.wait('one of them', lambda s: 'Archived' in s or s.count(' solid ') < 4)
# the same conversation is open there
claude('one', 'else', '', C); m.key('m').see('to which').key('1').see('already open in Claude on one'); htmux('one', 'kill-session', '-t', '=else')
# Claude does not start there
flag('one', 'home/claude-broken'); flag('home', 'home/claude-busy')
m.key('m').see('to which').key('1').see('go along').key('1').see('No project folder goes along').key('y').see('Claude did not start in it', 'original on home keeps running'); assert same()
flag('one', 'home/claude-broken', False); flag('home', 'home/claude-busy', False)
for n in names('one'): htmux('one', 'kill-session', '-t', '=' + n)
# the folder can't be read, or the disk there can't be written
os.chmod(hpath('home', 'home/projects/solid/big'), 0); m.key('m').see('to which').key('1').see('go along').key('2').see('No, go back').key('y').see('Permission denied', 'nothing was changed'); assert same() and not os.path.exists(hpath('one', 'home/projects/solid'))
os.chmod(hpath('home', 'home/projects/solid/big'), 0o600)
os.chmod(hpath('one', 'home/projects'), 0o500); m.key('m').see('to which').key('1').see('go along').key('2').see('No, go back').key('y').see('Nothing can be written there'); assert same()
os.chmod(hpath('one', 'home/projects'), 0o700)
# Esc in the middle of a copy
os.remove(hpath('home', 'home/projects/solid/big')); subprocess.run('head -c 1500000000 /dev/zero | tr "\\0" "a" > ' + hpath('home', 'home/projects/solid/big'), shell=True) if False else open(hpath('home', 'home/projects/solid/big'), 'wb').write(os.urandom(400_000_000))
m.key('m').see('to which').key('1').see('go along').key('2').see('No, go back').key('y').see('Copying ~/projects/solid').key('ESC').see('Stopped.', 'nothing was changed')
until('tidy', lambda: not leftovers()); assert same() and names('one') == [] and not os.path.exists(hpath('one', 'home/projects/solid'))
# and after all that it still moves
open(hpath('home', 'home/projects/solid/big'), 'w').write('small'); m.key('m').see('to which').key('1').see('go along').key('2').see('No, go back').key('y').see('Moved solid to one')
assert names('one') == ['solid'] and not running('solid') and read('one', 'projects/solid/big') == 'small'; m.quit()
PY

menu_test "what stays behind is marked as moved, and never starts a second time by accident" <<'PY'
from moves import *
for h in ('one', 'two'):
    for n in names(h): htmux(h, 'kill-session', '-t', '=%s:' % n)
session('twin', 8, note='only one of me')
m = Menu().see('twin'); find(m, 'twin').key('m').see('to which server?').key('2').see('Should a project folder go along?').key('1')
m.see('marked as moved').key('y').see('Moved twin to two')
assert names('two') == ['twin'] and not running('twin')
rec, = records('twin'); assert '\nstatus=archived\n' in rec and '\nmoved_to=two\n' in rec, rec
# a restart, or "bring everything back", leaves it alone
assert cli('--restore')[0] == 0 and not running('twin')
m.key('g'); assert not running('twin')
# in the list it says where it went, and Enter asks first; the safe answer is no
m.key('f', 'f', 'f').see('[Archived'); m.key('/', 'CTRL-U', 'twin', 'ENTER').chosen('twin').see('Moved to two')
assert re.search(r'twin .*Moved', m.row('twin')), m.row('twin')
m.key('ENTER').see('"twin" moved to two. Bring it back on home as well?', 'It would then run in two places', 'Yes, bring it back')
m.key('ENTER').see('Nothing was changed'); assert not running('twin')
# a clear yes does it, and then it is an ordinary session again
m.key('ENTER').see('Bring it back on home as well?').key('y').see('Restored twin'); assert running('twin')
save(); assert all('moved_to=' not in r for r in records('twin')), records('twin')
m.quit()
# a record that only claims to have moved, while it still runs, is an ordinary running session
tmux('kill-session', '-t', '=twin:')
PY
echo "PART OK: $PASS tests"
