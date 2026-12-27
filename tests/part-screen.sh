#!/usr/bin/env bash
[ -x "$HOME/tmuxkit/tmux" ] && export PATH="$HOME/tmuxkit:$PATH"
# the layout: every window size, wide characters, and terminals without UTF-8
. "$(dirname "$0")/lib.sh"

fresh_state screen
menu_test "the screen is straight and complete in every window size" <<'PY'
session('日本 emoji ✅ name', 9, note='wide 日本 ' * 30)
session('x' * 150, 8, 'i=0; while [ $i -lt 90 ]; do echo "line $i 日本 ✅ $(printf %0300d 7)"; i=$((i+1)); done; exec sleep 700')
for i in range(12, 20): session('s%d' % i, i)
for cols, rows in ((44, 18), (60, 20), (80, 24), (100, 24), (130, 36), (220, 60)):
    m = Menu(cols, rows).see('[All 10]')
    for step in range(15):
        lines = m.screen().split('\n'); s = m.screen()
        assert m.scrolled == 0, '%dx%d scrolled:\n%s' % (cols, rows, s)
        assert sum('❯' in l for l in lines) == 1, '%dx%d: highlight missing or doubled:\n%s' % (cols, rows, s)
        body = [l for l in lines if l.startswith('  │')]
        assert body and len({len(l) for l in body}) == 1 and all(l.endswith('│') for l in body), '%dx%d is crooked:\n%s' % (cols, rows, s)
        before = s; m.key('DOWN').wait('a change', lambda s: s != before)
    for key, text in ((' ', 'What do you want'), ('b', 'More actions'), ('c', 'No, go back'), ('n', 'Cancelled'), ('?', 'all keys')):
        m.key(key).see(text); assert m.scrolled == 0, '%dx%d scrolled after %s' % (cols, rows, key)
    seen = ''                                     # the help can be read to its last line
    while 'more lines below' in m.screen():
        before = m.screen(); seen += before; m.key(' ').wait('a change', lambda s: s != before)
    assert 'Close this window' in m.screen() and 'On the list' in seen + m.screen()
    m.key('x').see('Details').quit()
PY

menu_test "plain characters without UTF-8, and quick keys are not lost" <<'PY'
m = Menu(env={'LC_ALL': 'C'}).see('+- olluter', '> ')
assert all(ord(c) < 128 for c in m.screen()), m.screen()
m.quit()
m = Menu(); m.key(*['DOWN'] * 7).chosen('s17'); m.quit()
PY

echo "PART OK: $PASS tests"
