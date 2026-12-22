"""Pretend servers for part-servers.sh: each has its own HOME, records and tmux."""
import os, shutil
from term import *
HOSTS = os.environ['HOSTS']
def hpath(h, *p): return os.path.join(HOSTS, h, *p)
def henv(h):
    e = dict(os.environ); e.update(TMUX_TMPDIR=hpath(h, 'tmux'), HOME=hpath(h, 'home'), XDG_STATE_HOME=hpath(h, 'state')); return e
def htmux(h, *args):
    p = subprocess.run(['tmux', '-u'] + list(args), stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=henv(h))
    return p.stdout.decode('utf-8', 'replace').rstrip('\n')
def names(h): return [n for n in htmux(h, 'list-sessions', '-F', '#{session_name}').split('\n') if n]
def hsession(h, name, slot, *cmd, note=None):
    htmux(h, 'new-session', '-d', '-s', name, '-c', '/tmp', *cmd)
    htmux(h, 'set-option', '-t', '=%s:' % name, '@olluter_slot', str(slot))
    if note: htmux(h, 'set-option', '-t', '=%s:' % name, '@olluter_note', note)
def opt(h, name, o): return htmux(h, 'show-options', '-qv', '-t', '=%s:' % name, o)
def flag(h, name, on=True):
    if on: open(hpath(h, name), 'w').close()
    elif os.path.exists(hpath(h, name)): os.remove(hpath(h, name))
def hrecords(h): return glob.glob(hpath(h, 'state/olluter/records/*.rec'))
def copies(name): return glob.glob(os.path.join(os.path.dirname(recdir), 'servers', name, 'copies/*/*.rec'))
def cli(*args, inp=None):
    p = subprocess.run([script] + list(args), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    return p.returncode, p.stdout.decode()
