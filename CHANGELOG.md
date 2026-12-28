# What changed in each version

The newest version is at the top. To install one particular version, see
"Update or uninstall" in the [README](README.md).

## 3.1.0 (December 28, 2026)

- **New: how busy every server is.** Press **i** for load, memory, disk and
  temperature of every server, and which one has the most room. The same
  numbers show in the details, and wherever you choose a server (a new
  session, a move) each choice says how busy it is and the highlight starts
  on the one with the most room.
- **New: live view.** Press **w** and the right side follows the screen of
  the highlighted session every second, without opening it, also on another
  server. **w** turns it off again. `OLLUTER_WATCH=1` starts with it on.
- **Changed: a move leaves no second session behind.** What stays on the old
  server is marked "Moved" and says where it went. A restart, **g** and
  `olluter --restore` never start it, and opening it asks first, because it
  would then run in two places.
- The checks wait for a menu that just closed to finish saving before they
  go on. With tmux 3.2 (Ubuntu 22.04) the next check could lose its sessions.
- Servers need olluter 3.1 too for their numbers and the "Moved" mark:
  `olluter --server update`. Older ones keep working as before.

## 3.0.1 (December 28, 2026)

A tidy-up release. Nothing looks different in the menu.

- **Fixed:** on tmux 3.4 (the one in Ubuntu 24.04), a note with a word like
  `$HOME` in it came back as `\$HOME`, and gained another `\` every time the
  session was saved and brought back. Notes now read back the way you typed them.
- **Changed:** `$` and `\` in a session name you type become `-`, like `.` and
  `:` already did. tmux 3.4 stores such names in another form, which made those
  sessions impossible to open.
- **New:** `OLLUTER_TAG=v3.0.1` installs one fixed version instead of the newest.
- **New:** olluter now has a license (MIT): anyone may use, copy and change it.
- **New:** GitHub runs all the checks on every change, on Ubuntu 22.04 and 24.04.
- The checks run two groups at a time instead of all nine at once, and try a
  failed group once more by itself. On a busy computer about one run in three
  failed for no real reason.
- The checks say clearly what is missing (for example `ssh-keygen`) instead of
  failing in a confusing way, and no longer depend on the language settings of
  the computer they run on.

## 3.0.0 (December 26, 2026)

- The same servers in the same order on every server, wherever you start
  olluter (`olluter --server share`).
- Move a session to another server (**m**), with its project folder. A Claude
  Code session goes on there with the same conversation.
- A tidier screen.

## 2.1.0 (December 22, 2026)

- Other servers in the same dashboard, over SSH with your own keys
  (`olluter --server add NAME USER@ADDRESS`). Every action works on them.
- Sessions of a server that is offline stay visible, and can be brought back
  on another server.
- olluter can install itself on a server, for your account only.

## 2.0.0 (December 22, 2026)

- Session states: Active, Quiet, Archived and Not running, with a filter and
  a search.
- Records on disk: `--save`, `--restore` and `--autosave on/off`. After a
  restart, **g** brings your sessions back.
- Archive a session and bring it back later.
- The details show the end of the session's screen.
- A test suite: `make check`.

## 1.4.0 (December 18, 2026)

- Change the order of sessions. Every key description starts with a capital.

## 1.3.0 (December 14, 2026)

- Notes on sessions, shown on the right. Rename a session.
- Side-by-side dashboard, a grouped "Keys" box and a help screen (**?**).

## 1.2.0 (December 14, 2026)

- Closing a session works with Enter. Fixed slot numbers: a closed session
  leaves its slot free, and **s** renumbers.

## 1.1.0 (December 13, 2026)

- The first version: a numbered list of tmux sessions with Open and Close,
  and an installer that also installs tmux.
