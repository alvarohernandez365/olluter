# olluter

**olluter** is a simple menu for your terminal sessions.

Type `olluter` and you get a dashboard of every session running on the computer. Pick one with the arrow keys (or type its number) and its **details and your own note appear on the right**. Then press **Enter** to **Open**, **Rename**, **Edit note** or **Close** it.

Behind the scenes it uses a tool called *tmux*, but you don't need to know anything about tmux to use olluter.

![The olluter dashboard: sessions on the left, details and note on the right, all keys at the bottom](screenshots/1-dashboard.png)

| Pick what to do | Write a note | Every key, any time (`?`) |
|---|---|---|
| ![actions](screenshots/2-actions-menu.png) | ![note](screenshots/3-edit-note.png) | ![help](screenshots/4-help.png) |

---

## Contents

1. [What is a "session"?](#1-what-is-a-session)
2. [What you need](#2-what-you-need)
3. [Install](#3-install)
4. [Use it, step by step](#4-use-it-step-by-step)
5. [Windows: more than one screen inside a session](#5-windows-more-than-one-screen-inside-a-session)
6. [All the keys](#6-all-the-keys)
7. [Update or uninstall](#7-update-or-uninstall)
8. [Troubleshooting](#8-troubleshooting)

---

## 1. What is a "session"?

A session is a terminal window that keeps running even when you're not looking at it, and even if you close your laptop or lose your connection to the server.

You can start a long job in a session (a download, a backup, a web server), leave, and come back later. The job keeps going the whole time.

olluter lets you see all your sessions, jump into one, jump back out, and close the ones you don't need anymore.

---

## 2. What you need

- A **Linux** or **Mac** computer or server. On Windows, use it inside **WSL** (Windows Subsystem for Linux) or on a Linux server you connect to.
- **tmux**. You don't need to install it yourself: the olluter installer notices it's missing and installs it for you (it asks first). It knows Ubuntu/Debian, Fedora/Red Hat/Rocky, Arch, openSUSE, Alpine and Mac (with Homebrew). If you'd rather do it by hand:

  | System | Command |
  |---|---|
  | Ubuntu / Debian / Raspberry Pi OS | `sudo apt install tmux` |
  | Fedora / Red Hat / Rocky / Alma | `sudo dnf install tmux` |
  | Arch | `sudo pacman -S tmux` |
  | Mac (with Homebrew) | `brew install tmux` |

- **curl** or **git** to download olluter. Most systems already have these.

---

## 3. Install

Open a terminal on the computer or server where you want olluter (if it's a server, connect to it first, for example with `ssh you@your-server`). Then pick **one** of these options.

### Option A: one command (easiest)

Copy this line, paste it into the terminal, and press Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/alvarohernandez365/olluter/main/install.sh | bash
```

The installer:

1. downloads olluter and installs it,
2. checks for tmux and, if it's missing, asks *"olluter needs tmux. Install it now?"*. Press **Enter** for yes,
3. prints **All set!** when it's done.

You may be asked for your password. That's normal: olluter and tmux are being installed for every user on the computer.

**Don't want any questions?** Add `--yes`:

```bash
curl -fsSL https://raw.githubusercontent.com/alvarohernandez365/olluter/main/install.sh | bash -s -- --yes
```

**No admin password?** Use this instead. It installs olluter only for you (tmux still needs an admin to install, so if it's missing, ask your administrator to run `sudo apt install tmux` or similar):

```bash
curl -fsSL https://raw.githubusercontent.com/alvarohernandez365/olluter/main/install.sh | bash -s -- --user
```

### Option B: download with git

From GitHub:

```bash
git clone https://github.com/alvarohernandez365/olluter.git
cd olluter
bash install.sh            # or: bash install.sh --user
```

### Option C: download by hand

1. On the [GitHub page](https://github.com/alvarohernandez365/olluter), click the green **Code** button, then **Download ZIP**.
2. Unzip it, open a terminal in the unzipped folder, and run `bash install.sh`.

### Check that it worked

```bash
olluter --version
```

You should see `olluter 1.4.0`.

If you see **"command not found"**, close the terminal, open a new one, and try again. (When you install with `--user`, the installer adds olluter to your settings, and a new terminal picks that up.)

If tmux didn't get installed (for example, no internet at that moment), you can try again any time with:

```bash
olluter --install-tmux
```

---

## 4. Use it, step by step

### Start olluter

```bash
olluter
```

You'll see the dashboard. On the **left** is the list of live sessions, with the first one highlighted. On the **right** are that session's details and its note. At the **bottom** is a box with every key, grouped by what it does. If there are no sessions yet, you'll see a short welcome instead.

On a narrow screen the note panel moves **below** the list, and on a very small one the key box shrinks to a single line. Press **?** for the full list of keys at any time.

### Make your first session

1. Press **n**.
2. Type a name, like `backup`, and press **Enter**. (Or just press Enter and olluter picks a name.)
3. olluter asks *"Add a note? (optional)"*. Type a reminder of what the session is for and press **Enter**, or press **Enter** to skip.
4. The **Open / Rename / Edit note / Close / Back** buttons appear with **Open** highlighted. Press **Enter** to open it.

You're now inside the session. It looks like a normal terminal with a green bar at the bottom. Run whatever you like there.

### Go back to the list (the session keeps running)

Press **Ctrl-b**, let go, then press **d**.

> "Ctrl-b" means: hold the **Ctrl** key, tap **b**, and let go of both. *Then* tap **d** on its own.

You're back on the olluter list, and it says *"Back from backup. It's still running."*

### Open a session again

1. Move the highlight to it with the **↑ ↓ arrow keys** (or type its **number**, like `2`).
2. Press **o** to go straight in. (Or press **Enter** for the buttons, then **Enter** again on **Open**.)

### Add or change a note

A note is a short reminder that stays with the session, for example *"Customer demo, restart with ./run.sh"*.

1. Highlight the session. **Its note shows on the right straight away**, with no need to open anything.
2. Press **e** (*edit note*). The current note is shown, ready to change.
3. Type, then press **Enter** to save. Press **Esc** to cancel. Erase everything and press **Enter** to remove the note.

Notes can be added at any time, even long after the session started. A **✎** next to a session in the list means it has a note. A note is one paragraph (up to about 400 characters); long notes wrap in the panel.

The note is saved inside tmux with the session, so it's still there after you quit olluter and open it again, and it disappears when the session is closed.

### Rename a session

Highlight it and press **r** (*rename*). The current name is shown; change it and press **Enter** (**Esc** cancels). The session keeps its slot number and its note, and everything running inside it keeps running. Names can't contain `.` or `:` (olluter swaps them for `-`).

### Close a session for good

1. Highlight it (arrows or number) and press **c**. (Or press **Enter**, move to **Close** with the arrow keys, and press **Enter**.)
2. olluter asks you to confirm.
3. *"Close ...? Everything running inside it will stop."* has **Yes, close it** highlighted. Press **Enter** (or **y**) to close it. To cancel, press **Esc** or **n**.
4. You'll see *"✓ Closed ... Its slot stays free."*

### Session numbers stay put

Every session keeps its number (its *slot*) for as long as it runs. If you close session **1**, slot 1 is shown as **(free)** and session **2** is still number **2**.

- A new session (**n**) takes the **first free slot**, so it would go into slot 1.
- Want a new session in a specific free slot? Type that number and press **Enter**.
- Want the numbers neat again? Press **s** (*renumber*). Everyone moves up to fill the gaps (1, 2, 3...), in the same order.
- Prefer counting from 0? Start olluter with `OLLUTER_FIRST_SLOT=0 olluter`. (To make it permanent, add `export OLLUTER_FIRST_SLOT=0` to your `~/.bashrc`.)

The numbers are saved inside tmux itself, so they stay the same if you quit and reopen olluter, and everyone on the same account sees the same numbers.

### Change the order of your sessions

Want a different order, say your most important session at the top?

1. Highlight the session and press **m** (*move*). Its row turns **orange**.
2. Press **↑** or **↓**. The session moves one place each time, and the numbers update straight away, so the list always shows the real order.
3. Press **Enter** to drop it there. Press **Esc** instead to cancel, and everything goes back to how it was.

When the session you move meets another one, the two simply swap numbers. If it meets a free slot, it moves into it. The new order is saved and stays after you quit olluter.

![Reordering: the moving session is orange](screenshots/6-reorder.png)

### Leave olluter

Press **Ctrl-x** on the list (or **q**). Your sessions keep running. Type `olluter` any time to come back to them, even after logging out and back in.

---

## 5. Windows: more than one screen inside a session

A **session** is like a browser window, and **windows** are like its tabs. Each window is its own full-screen terminal, so one session can hold several things that belong together. For example, a *web-store* session could have a window running the server, one with a text editor, and one showing the logs.

![Inside a session with three windows: the green bar at the bottom lists them](screenshots/5-inside-windows.png)

**Where you see them**
- In olluter, the details panel lists the session's windows (the **◂** marks the one you land in when you open it), and the list shows the count (*3 win*).
- Inside a session, the green bar at the bottom lists them, like `0:server  1:editor*  2:logs`. The one with the `*` is the one you're looking at.

**How they're created and managed.** olluter never creates windows itself. You do it from inside a session, with tmux's own keys. Every one starts with **Ctrl-b** (hold Ctrl, tap b, let go), then one more key:

| Press Ctrl-b, then | What happens |
|---|---|
| **c** | **c**reate a new window |
| **n** / **p** | go to the **n**ext / **p**revious window |
| **0** to **9** | jump straight to that window number |
| **w** | show a list of windows to pick from |
| **,** | rename the current window |
| **&** | close the current window (asks first) |
| **d** | **d**etach: go back to olluter (every window keeps running) |

Typing `exit` in a window closes that window, and closing the last window ends the session.

**Getting back to a window later.** When you detach and later open the session again, you land in the window you were last looking at. Open it, then use **Ctrl-b n**, **Ctrl-b p**, or **Ctrl-b w** to move around.

---

## 6. All the keys

Press **?** in olluter to see this list on screen.

**On the dashboard**

| Press | What happens |
|---|---|
| **↑ ↓** or a **number** | move the highlight. The details and note on the right follow it. |
| **Enter** | actions menu: **Open**, **Rename**, **Edit note**, **Close**, **Back** (on a free slot: start a new session there) |
| **o** | **open** the highlighted session |
| **r** | **rename** it |
| **e** | **edit** its note |
| **c** | **close** it (asks first) |
| **n** | start a **new** session (name, then optional note) in the first free slot |
| **m** | **move**: change the order of sessions (the row turns orange; see below) |
| **s** | re**s**lot: renumber to close the gaps left by closed sessions |
| **?** | show all keys and tips |
| **Ctrl-x** or **q** | leave olluter (your sessions keep running) |

The list refreshes by itself every few seconds.

**While reordering (orange row)**

| Press | What happens |
|---|---|
| **↑ ↓** | move the session up or down one place; the numbers update |
| **Enter** (or **m**) | drop it here |
| **Esc** | cancel and restore the old order |

**In the actions menu**

| Press | What happens |
|---|---|
| **← →** then **Enter** | pick a button |
| **o r e c** | open, rename, edit note, close, straight away |
| **b** or **Esc** | back to the list |

**While typing a name or note**

| Press | What happens |
|---|---|
| **Enter** | save |
| **Esc** or **Ctrl-c** | cancel |
| **Backspace** / **Ctrl-u** | delete a character / clear the whole line |

**Inside a session**

| Press | What happens |
|---|---|
| **Ctrl-b**, then **d** | go back to the olluter dashboard; the session keeps running |
| **Ctrl-b**, then **c**, **n**, **p**, **w** | new window, next, previous, window list (see section 5) |
| type `exit` and press Enter | ends that window (the last one ends the session) |

---

## 7. Update or uninstall

**Update:** run the install command from step 3 again. It replaces the old version.

**Uninstall:**

```bash
sudo rm /usr/local/bin/olluter      # if you installed normally
rm ~/.local/bin/olluter             # if you installed with --user
```

Uninstalling olluter doesn't touch your sessions or tmux. (If you used `--user`, you can also delete the line marked `# added by olluter installer` from `~/.bashrc`, `~/.zshrc` and `~/.profile`.)

---

## 8. Troubleshooting

**"You are already inside a tmux session"**
You started olluter from inside a session. Press **Ctrl-b** then **d** to step out, then type `olluter` again.

**"olluter needs tmux"**
Run `olluter --install-tmux`, or install tmux by hand using the table in [What you need](#2-what-you-need).

**I closed a session but it's still in the list**
Look at the message under the list. If olluter couldn't close it, it says so and shows tmux's own reason. A session can also come back if another program restarts it automatically (some servers do this for important services).

**Weird symbols instead of lines and arrows**
Your terminal isn't set to UTF-8. olluter normally notices this and switches to plain `+ - |` characters. If it doesn't, run `export LANG=C.UTF-8` before `olluter`.

**The `r` key doesn't refresh any more**
`r` now means **rename**. The list refreshes by itself every few seconds.

**"● in use" next to a session**
Another person, or another terminal window of yours, is looking at that session right now. You can still open it; you'll both see and type on the same screen.

**I don't see a session I know is running**
Each user on a computer has their own sessions. olluter shows the sessions of the user you're logged in as. If the session was started by another user (or with `sudo`), log in as that user to see it.

**Ctrl-b d doesn't bring me back**
Make sure you let go of Ctrl and b *before* pressing d. If you're connected through another tool that also uses Ctrl-b, press Ctrl-b twice, then d.

**The list changes by itself**
olluter refreshes every few seconds while you're not pressing keys, so new sessions appear on their own. The highlight stays on the session you had chosen.

---

## For the curious

olluter is a single bash script. It runs `tmux list-sessions`, `tmux attach-session`, `tmux new-session` and `tmux kill-session` for you. Slot numbers and notes are stored as tmux user options (`@olluter_slot` and `@olluter_note`) on each session, so there is no separate file or database to look after. Set `OLLUTER_REFRESH=10` to refresh the list every 10 seconds instead of 3, `OLLUTER_FIRST_SLOT=0` to count from 0, and `NO_COLOR=1` to turn off colors.
