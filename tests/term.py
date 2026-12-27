"""A menu in a pseudo-terminal, plus a tiny terminal that knows only what olluter prints.
Waits always look for a result on the screen, with a time limit; never a fixed pause."""
import fcntl, glob, os, pty, re, select, struct, subprocess, sys, termios, time
script, recdir = sys.argv[1:3]
LIMIT = int(os.environ.get('OLLUTER_TEST_LIMIT', 30))
KEYS = {'SHIFT_UP': b'\x1b[1;2A', 'SHIFT_DOWN': b'\x1b[1;2B', 'UP': b'\x1b[A', 'DOWN': b'\x1b[B', 'LEFT': b'\x1b[D', 'RIGHT': b'\x1b[C', 'ENTER': b'\r', 'ESC': b'\x1b', 'CTRL-U': b'\x15', 'CTRL-X': b'\x18'}

def tmux(*args):
    p = subprocess.run(['tmux', '-u'] + list(args), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return p.returncode, p.stdout.decode('utf-8', 'replace').rstrip('\n')
def running(name): return name in tmux('list-sessions', '-F', '#{session_name}')[1].split('\n')
def session(name, slot, *cmd, note=None):
    assert tmux('new-session', '-d', '-s', name, '-c', '/tmp', *cmd)[0] == 0, name
    tmux('set-option', '-t', '=%s:' % name, '@olluter_slot', str(slot))
    if note: tmux('set-option', '-t', '=%s:' % name, '@olluter_note', note)
def save(): assert subprocess.run([script, '--save']).returncode == 0
def records(name):
    out = []
    for f in glob.glob(recdir + '/*.rec'):
        text = open(f, encoding='utf-8', errors='replace').read()
        if '\nname=%s\n' % name in text: out.append(text)
    return out
def until(what, check, limit=LIMIT):
    end = time.time() + limit
    while not check():
        assert time.time() < end, 'waited in vain: ' + what
        time.sleep(.05)

class Menu:
    def __init__(self, cols=130, rows=36, env=None):
        self.cols, self.rows = cols, rows
        self.grid = [[' '] * cols for _ in range(rows)]; self.r = self.c = 0
        self.raw = b''; self.scrolled = 0
        r, w = os.pipe()
        self.pid, self.fd = pty.fork()
        if self.pid == 0:
            os.close(w); os.read(r, 1)         # start only after the window has its size
            os.environ.update({'TERM': 'xterm-256color', 'NO_COLOR': '1', 'LC_ALL': 'C.UTF-8'}); os.environ.update(env or {})
            os.execv(script, [script])
        fcntl.ioctl(self.fd, termios.TIOCSWINSZ, struct.pack('HHHH', rows, cols, 0, 0))
        os.close(r); os.write(w, b'x'); os.close(w)
        self.see('Details')
    def feed(self, data):
        self.raw += data
        text = self.raw.decode('utf-8', 'ignore')
        cut = re.search(r'\x1b(\[[?0-9;]*)?$', text)          # an escape sequence cut in half
        if cut: text = text[:cut.start()]
        done = len(text.encode()); self.raw = self.raw[done:]
        for m in re.finditer(r'\x1b\[([?0-9;]*)([A-Za-z])|([\s\S])', text):
            arg, cmd, ch = m.groups()
            if cmd == 'H': self.r = self.c = 0
            elif cmd == 'G': self.c = int(arg) - 1
            elif cmd in 'KJ' if cmd else False:
                self.grid[self.r][self.c:] = [' '] * (self.cols - self.c)
                if cmd == 'J':
                    for i in range(self.r + 1, self.rows): self.grid[i] = [' '] * self.cols
            elif ch == '\r': self.c = 0
            elif ch == '\n':
                if self.r == self.rows - 1: self.scrolled += 1; self.grid = self.grid[1:] + [[' '] * self.cols]
                else: self.r += 1
            elif ch and ch >= ' ':
                self.grid[self.r][min(self.c, self.cols - 1)] = ch; self.c += 1
    def screen(self): return '\n'.join(''.join(l).rstrip() for l in self.grid)
    def pump(self, wait=.1):
        if select.select([self.fd], [], [], wait)[0]:
            try: self.feed(os.read(self.fd, 65536)); return True
            except OSError: time.sleep(.05)
        return False
    def wait(self, what, check):
        end = time.time() + LIMIT
        while True:
            while self.pump(.03): pass
            if check(self.screen()): return self
            assert time.time() < end, 'no %s on the screen:\n%s' % (what, self.screen())
    def see(self, *texts): return self.wait(repr(texts), lambda s: all(t in s for t in texts))
    def gone(self, text): return self.wait('screen without %r' % text, lambda s: text not in s)
    def key(self, *keys):
        for k in keys: os.write(self.fd, KEYS.get(k, k.encode()))
        return self
    def row(self, name):
        for l in self.screen().split('\n'):
            m = re.match(r'  [│|] ([❯>]| ) *(\d+)  (.*)', l)
            if m and m.group(3).startswith(name + ' '): return l
        return ''
    def chosen(self, name): return self.wait('highlight on ' + name, lambda s: re.search(r'[❯>]', self.row(name)[:6]))
    def quit(self, key='q'):
        self.key(key); end = time.time() + LIMIT
        while True:
            self.pump(.05)
            done, status = os.waitpid(self.pid, os.WNOHANG)
            if done: break
            assert time.time() < end, 'the menu did not quit'
        os.close(self.fd); assert status == 0, 'the menu ended with status %r' % status
