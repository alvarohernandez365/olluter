# olluter

**olluter** is a simple menu for your terminal sessions.

Type `olluter` and you get a dashboard of every session on the computer. Pick one with the arrow keys (or type its number) and its **details, your own note and a glimpse of its screen appear on the right**. Then press **Enter** to open it, or **Space** to see everything you can do with it.

If the computer restarts, your sessions are not lost: olluter keeps a record of each one and can **bring them back**, with their windows, folders, names, notes and old screen text.

Have more than one server? olluter shows **all of them in one dashboard, whichever one you sign in to**. You can **move a session to another server**, and a Claude Code session goes on there with the same conversation.

Behind the scenes it uses a tool called *tmux*, but you don't need to know anything about tmux to use olluter.

![The olluter dashboard: sessions on the left, details and a glimpse of the screen on the right, keys at the bottom](screenshots/1-dashboard.png)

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
6. [Several servers in one dashboard](#6-several-servers-in-one-dashboard)
7. [All the keys](#7-all-the-keys)
8. [Update or uninstall](#8-update-or-uninstall)
9. [Troubleshooting](#9-troubleshooting)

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

You should see `olluter 3.1.0`.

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

You'll see the dashboard. On the **left** is the list of sessions, with one highlighted. On the **right** are its details, its note and the end of its screen. At the **bottom** are the keys you need most. If there are no sessions yet, you'll see a short welcome instead.

Each session shows its state:

| State | What it means |
|---|---|
| **● Active** | it is open somewhere, or printed something in the last 10 minutes |
| **○ Quiet** | it is still running, but quiet |
| **▪ Archived** | it is not running; its record is kept, so you can bring it back |
| **✕ Not running** | it stopped because the computer (or tmux) restarted; you can bring it back |

Press **f** to show only the active, quiet or archived ones, and **f** again until you're back at all of them. Press **/** to search names and notes.

On a narrow screen the details move **below** the list. Press **?** for the full list of keys at any time (arrows and space scroll it).

### Make your first session

1. Press **n**.
2. Type a name, like `backup`, and press **Enter**. (Or just press Enter and olluter picks a name.)
3. olluter asks *"Add a note? (optional)"*. Type a reminder of what the session is for and press **Enter**, or press **Enter** to skip.
4. The **Open / Rename / Edit note / Archive / Close / Back** buttons appear with **Open** highlighted. Press **Enter** to open it.

You're now inside the session. It looks like a normal terminal with a green bar at the bottom. Run whatever you like there.

### Go back to the list (the session keeps running)

Press **Ctrl-b**, let go, then press **d**.

> "Ctrl-b" means: hold the **Ctrl** key, tap **b**, and let go of both. *Then* tap **d** on its own.

You're back on the olluter list, and it says *"Back from backup. It's still running."*

### Open a session again

1. Move the highlight to it with the **↑ ↓ arrow keys** (or type its **number**, like `2`).
2. Press **Enter** (or **o**) to go in.

### Add or change a note

A note is a short reminder that stays with the session, for example *"Customer demo, restart with ./run.sh"*.

1. Highlight the session. **Its note shows on the right straight away**, with no need to open anything.
2. Press **e** (*edit note*). The current note is shown, ready to change.
3. Type, then press **Enter** to save. Press **Esc** to cancel. Erase everything and press **Enter** to remove the note.

Notes can be added at any time, even long after the session started. A **✎** next to a session in the list means it has a note. A note is one paragraph (up to about 400 characters); long notes wrap in the panel.

The note is saved inside tmux with the session, so it's still there after you quit olluter and open it again. olluter also keeps a copy in its saved records, so the note survives even a restart (see [saving and restoring](#if-the-computer-restarts-saving-and-restoring)).

### Watch a session without opening it

The details on the right always show the last lines of the highlighted session's screen. For more, press **w** (*watch*): the whole right side becomes a **live view** of that session and follows it every second, while you stay in the list. Move the highlight and it follows another session. Press **w** again to turn it off.

It works for sessions on other servers too. There it asks that server once a second, so on a slow connection you may prefer to leave it off. To start olluter with the live view on, set `OLLUTER_WATCH=1`.

### Rename a session

Highlight it and press **r** (*rename*). The current name is shown; change it and press **Enter** (**Esc** cancels). The session keeps its slot number and its note, and everything running inside it keeps running. Names can't contain `.`, `:`, `$` or `\` (olluter swaps them for `-`).

### Archive a session (put it away, keep it)

Done for now, but you may want it again? Highlight it and press **a** (*archive*). olluter asks first, saves its record, and then closes it. If the record can't be saved, the session is not closed.

It stays in the list as **Archived**. Highlight it and press **o** to bring it back. You can also rename it (**r**), change its note (**e**) or remove its record (**c**).

A session that ends by itself, for example because you typed `exit`, is archived too.

### Close a session for good

1. Highlight it and press **c**.
2. olluter asks: *"Close ...? Everything in it stops, and its record is removed."* Press **y** to close it. Anything else, also **Enter**, keeps it.
3. You'll see *"✓ Closed ... Its slot stays free."*

A closed session can't be brought back. If you're not sure, archive it instead.

### Session numbers stay put

Every session keeps its number (its *slot*), also while it is archived. If you close session **1**, slot 1 is shown as **(free)** and session **2** is still number **2**.

- A new session (**n**) takes the **first free slot**, so it would go into slot 1.
- Want a new session in a specific free slot? Type that number and press **Enter**.
- Want the numbers neat again? Press **s** (*renumber*). Everyone moves up to fill the gaps (1, 2, 3...), in the same order.
- Prefer counting from 0? Start olluter with `OLLUTER_FIRST_SLOT=0 olluter`. (To make it permanent, add `export OLLUTER_FIRST_SLOT=0` to your `~/.bashrc`.)

The numbers are saved inside tmux itself, so they stay the same if you quit and reopen olluter, and everyone on the same account sees the same numbers.

### Change the order of your sessions

Want a different order, say your most important session at the top?

Highlight the session and hold **Shift** while you press **↑** or **↓**. It moves one place each time, and the numbers update straight away.

Some terminals keep those keys to themselves. Then press **p** (*position*): the row turns **orange**. Move it with **↑** and **↓**, press **Enter** to drop it, or **Esc** to put everything back as it was.

When the session you move meets another one, the two simply swap numbers. If it meets a free slot, it moves into it. The new order is saved and stays after you quit olluter.

![Reordering: the moving session is orange](screenshots/6-reorder.png)

### If the computer restarts: saving and restoring

A restart ends every session. olluter keeps a small record of each one in `~/.local/state/olluter`, so you can bring them back.

**After a restart**, start olluter. The sessions that stopped are marked **✕ Not running**.

![After a restart: the sessions that stopped, and what was in them](screenshots/7-after-restart.png)

- Press **g** to bring them **all** back.
- Or highlight one and press **o** to bring back just that one.
- Without the menu: `olluter --restore` brings them all back.

You get the windows, panes, folders, names, note and number, and the old screen text so you can see where you were. Each window also tells you what was running, for example `Was running: npm start (not started again)`. **olluter never starts your programs again by itself.** You do that when you're ready.

**When it saves.** While the menu is open: after every change you make, and every 30 seconds. To save every 5 minutes with the menu closed too, run this once:

```bash
olluter --autosave on
```

It sets up a small timer for your own user account (systemd, or cron on a Mac and other systems without it). It needs no admin password. `olluter --autosave off` removes it, and `olluter --autosave` tells you whether it's on. On some servers these timers pause while you're logged out; olluter tells you if that's the case, and how to change it.

You can also save at any moment with `olluter --save`. It says nothing when all is well.

**What cannot be saved: the running programs themselves.** A half-finished download or build doesn't continue. The record shows you what was running and what was on the screen, and you start it again.

**Good to know**

- The last 2000 lines of every screen and the full command that was running are in the record. If you type passwords on the command line, they can end up there. Only you can read these files.
- If a folder no longer exists, that window starts in your home folder, and `olluter --restore` tells you which one.
- olluter never touches a session that is running, and never makes a second copy of one.
- A damaged record is skipped. The others still work.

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

## 6. Several servers in one dashboard

olluter can show the sessions of your other computers next to the ones on this one. Every key works on them too: open, rename, note, archive, close, bring back. **Ctrl-b** then **d** always brings you back to the dashboard.

![Three servers in one dashboard; one of them is offline and shown from its saved copy](screenshots/8-servers.png)

### Add a server

You need to be able to sign in to it with an **SSH key**, without typing a password (`ssh-copy-id you@your-server` sets that up). Then, once:

```bash
olluter --server add cube you@192.168.1.20
```

`cube` is the name you'll see in the menu. If olluter isn't on that server yet, it offers to put it there, for your account only and without an admin password, and to save its sessions every 5 minutes. tmux has to be installed there already. Two options: `--key FILE` for a key that isn't your usual one, and `--port N`.

| Command | What it does |
|---|---|
| `olluter --server list` | show the servers, and whether they answer |
| `olluter --server update` | put this version of olluter on all of them (or on one: add its name) |
| `olluter --server name desk` | what to call *this* computer in the menu |
| `olluter --server remove cube` | take a server out of the menu; nothing on it changes |

### Use it

- **m** moves a session to another server (see below).
- With all servers on screen, the rows are simply counted from top to bottom, so those numbers can shift. Press **v** to see one server at a time, with its own fixed numbers and free slots, and **v** again until you're back at all of them.
- **n** asks on which server the new session should run. Each server shows how busy it is, and the highlight starts on the one with the most room.
- **i** shows how busy every server is (see below).
- **g** brings back the stopped sessions of every server on screen.
- **Shift** with **↑ ↓** changes the order within one server.

### See how busy each server is

Press **i** (*info*) for a table of every server:

```
    Server            Sessions  Load     Memory   Disk     Temp
    home              2         50%      50%      10%      -
    one               1         10%      25%      50%      47°C    ✓ most room
    two               0         90%      93%      95%      88°C
```

- **Load** is how much of its processors is in use. Over 100% means work is waiting.
- **Memory** and **Disk** are how full they are (the disk is the one with your home folder).
- **Temp** is the warmest part that reports a temperature. Many virtual servers report none, and then it shows `-`.
- **Most room** goes to the server whose load and memory are lowest: a good place for the next session.

Numbers turn yellow from 70% and red from 90%. The same numbers show in the details of every session, and wherever olluter asks you to choose a server (**n** for a new session, **m** to move one) each choice says how busy it is, as in `one (25% busy)`.

A server shows "not known" until its olluter is 3.1 or newer: run `olluter --server update`. On a Mac the numbers are a best effort and no temperature is shown.

### See the same servers everywhere

Set the servers up on one computer. Then run this there, once:

```bash
olluter --server share
```

From then on it doesn't matter where you sign in: `olluter` shows the same servers in the same order on every one of them, with **you are here** next to the one you are on. It works directly between the servers, so it doesn't depend on any one of them being on.

What it does, after asking:

- It puts this version of olluter on servers that have an older one.
- Each server makes a key of its own (`~/.ssh/olluter_ed25519`). The private half never leaves that server.
- Each server accepts the keys of the others, for a terminal and commands only, and learns who the others are. Lines you already have stay as they are.
- Then it checks every connection, in every direction, and tells you what works.

**Know what this means:** whoever gets into your account on one of these servers can then reach your account on the others.

Run it again after you add a server, or when one was off. If it can't tell how the others reach this computer, add that: `olluter --server share you@this-address`. To take a server out again on all of them, and stop accepting its key: `olluter --server remove NAME --everywhere`.

### Move a session to another server

![Moving a session: what goes along is on the right, and the safe answer is No](screenshots/9-move.png)

1. Highlight it and press **m**.
2. Choose the server.
3. olluter asks whether the **project folder** should go along, and suggests the one that fits. You can choose another one, or none.
4. Read what will happen on the right, and press **y**.

The name, the note, the windows and the old screen text always go along. The session on the old server is archived, but only once the new one runs. If anything goes wrong before that, or you press **Esc**, the original simply keeps running.

**One session, one place.** What stays on the old server is marked **Moved**, and its details say where it went. That keeps it from running twice by accident:

- A restart, **g** and `olluter --restore` never start it again.
- If you press **Enter** on it, olluter first asks: *"shop" moved to two. Bring it back here as well? It would then run in two places.* The safe answer is No.
- When you move the session back, the leftover is tidied away by itself. If you don't need it anymore, **c** removes it.

- **Claude Code** goes on with the same conversation, by itself. If it is working at that moment, olluter warns you: the move cuts that short. Claude has to be installed on the other server, and you have to be signed in to it there. Claude may first ask whether you trust the folder (in a home folder it always does); open the session to answer. It starts as plain `claude --resume`, without other options you may have used.
- **Other programs** can't move while they run. Each window tells you what was running, and you start it again.
- **A folder that is there already** is only added to when you say so. Files that are newer there stay. Files that are replaced are kept in `~/.local/state/olluter/replaced`.
- The folder also stays on the old server, so afterwards you have two. Work on the one where the session is.

### When a server is offline

Its sessions stay in the list as **Offline**, with their notes, folders and the last screen text that was saved. Nothing can be changed until it answers again, with one exception: press **o** to bring a session back **on another server**, from its copy. The original record stays as it was, so if both come back you have two.

If a server loses its disk, its old records are not thrown away here. They show up as **Saved copy**, and **o** brings them back on any server.

A session can't move while it runs: you get its windows, folders, note and old screen text, and start the programs again yourself. Folders that don't exist on the other server become your home folder.

The copies are refreshed while the menu is open, and every 5 minutes if you turned on `olluter --autosave on` on the dashboard computer.

**Good to know**

- olluter uses your own `ssh` and its settings, opens no ports and stores no passwords. Nothing keeps running on the servers in between, apart from the small save timer.
- The copies hold the same things as the records, screen text included. They are in `~/.local/state/olluter/servers` and only you can read them.
- A slow or offline server never holds up the menu.
- If you update olluter here, run `olluter --server update` (or `share`) as well.

---

## 7. All the keys

Press **?** in olluter to see this list on screen.

**On the dashboard**

| Press | What happens |
|---|---|
| **↑ ↓** or a **number** | move the highlight. The details on the right follow it. |
| **Enter** or **o** | **open** it. If it's not running: bring it back. (On a free slot: start a new session there) |
| **Space** | everything you can do with it |
| **m** | **move** it to another server |
| **r** | **rename** it |
| **e** | **edit** its note |
| **a** | **archive** it: save it, then close it (asks first) |
| **c** | **close** it for good, together with its record. If it's not running: remove its record (asks first) |
| **g** | bring back **all** sessions that stopped with a restart |
| **n** | start a **new** session (name, then optional note) in the first free slot |
| **w** | **watch**: turn the live view of the highlighted session on or off |
| **i** | **info**: how busy every server is, and which one has the most room |
| **f** | **filter**: all, active, quiet, archived |
| **v** | with other servers added: show all of them, or one at a time |
| **/** | search names, notes and server names (**Esc** clears the search) |
| **Shift** + **↑ ↓** | change the order of sessions |
| **p** | the same for terminals without those keys (the row turns orange; see below) |
| **s** | renumber, to close the gaps left by closed sessions |
| **?** | show all keys and tips |
| **Ctrl-x** or **q** | leave olluter (your sessions keep running) |

The list refreshes by itself every few seconds.

**While reordering (orange row)**

| Press | What happens |
|---|---|
| **↑ ↓** | move the session up or down one place; the numbers update |
| **Enter** (or **p**) | drop it here |
| **Esc** | cancel and restore the old order |

**In the actions menu**

| Press | What happens |
|---|---|
| **← →** then **Enter** | pick a button |
| **o m r e a c** | open, move, rename, edit note, archive, close, straight away |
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

## 8. Update or uninstall

**Update:** run the install command from step 3 again. It replaces the old version. What changed in each version is in [CHANGELOG.md](CHANGELOG.md).

**One fixed version:** the install command always gets the newest olluter. To get a particular version instead, for example to have the same one on every server, name it:

```bash
curl -fsSL https://raw.githubusercontent.com/alvarohernandez365/olluter/main/install.sh | OLLUTER_TAG=v3.1.0 bash
```

**Uninstall:**

```bash
olluter --autosave off              # if you turned automatic saving on
sudo rm /usr/local/bin/olluter      # if you installed normally
rm ~/.local/bin/olluter             # if you installed with --user, or on a server added with --server
```

Uninstalling olluter doesn't touch your sessions or tmux, and your saved records stay in `~/.local/state/olluter` — delete that folder to remove them too. (If you used `--user`, you can also delete the line marked `# added by olluter installer` from `~/.bashrc`, `~/.zshrc` and `~/.profile`.)

---

## 9. Troubleshooting

**"You are already inside a tmux session"**
You started olluter from inside a session. Press **Ctrl-b** then **d** to step out, then type `olluter` again.

**"olluter needs tmux"**
Run `olluter --install-tmux`, or install tmux by hand using the table in [What you need](#2-what-you-need).

**I closed a session but it's still in the list**
Look at the message under the list. If olluter couldn't close it, it says so and shows tmux's own reason. A session can also come back if another program restarts it automatically (some servers do this for important services).

**A session name with `$` or `\` in it looks different**
olluter turns `.`, `:`, `$` and `\` in a name you type into `-`, because tmux changes or refuses them. A session made *outside* olluter with `$` or `\` in its name is a different story on some tmux versions (3.4, the one in Ubuntu 24.04): tmux stores the name in another form, it shows up with extra `\`, and olluter can't open or change it. Give it a plain name once, from a terminal: `tmux ls -F '#{session_id} #{session_name}'` shows its id (like `$3`), and `tmux rename-session -t '$3' newname` renames it. After that it behaves like any other.

**Weird symbols instead of lines and arrows**
Your terminal isn't set to UTF-8. olluter normally notices this and switches to plain `+ - |` characters. If it doesn't, run `export LANG=C.UTF-8` before `olluter`.

**A session says "open right now" (◆ in the list)**
Another person, or another terminal window of yours, is looking at that session right now. You can still open it; you'll both see and type on the same screen.

**I don't see a session I know is running**
Each user on a computer has their own sessions. olluter shows the sessions of the user you're logged in as. If the session was started by another user (or with `sudo`), log in as that user to see it.

**A server says "sign-in refused"**
Try `ssh you@your-server` by hand. If it asks for a password, run `ssh-copy-id you@your-server` once. A key with a passphrase works while your SSH agent has it.

**A server says "olluter there is too old"**
Run `olluter --server update`.

**TrueNAS**
Its home folders don't allow programs, so typing `olluter` there does nothing. In the dashboard it works like any other server. On the TrueNAS box itself, `olluter --server share` sets up a shortcut so that typing `olluter` works too; without it, use `bash ~/.local/bin/olluter`. After a system update, `olluter --server update` puts it back if it's gone.

**Ctrl-b d doesn't bring me back**
Make sure you let go of Ctrl and b *before* pressing d. If you're connected through another tool that also uses Ctrl-b, press Ctrl-b twice, then d.

**The list changes by itself**
olluter refreshes every few seconds while you're not pressing keys, so new sessions appear on their own. The highlight stays on the session you had chosen.

---

## For the curious

olluter is a single bash script. It runs `tmux list-sessions`, `tmux attach-session`, `tmux new-session` and `tmux kill-session` for you. Slot numbers and notes are stored as tmux user options (`@olluter_slot` and `@olluter_note`) on each session. Saved records are plain text files in `~/.local/state/olluter/records` (or under `$XDG_STATE_HOME`), one per session. Each has a checksum, so a damaged one is noticed, and is written to a temporary file first, so it is never half-written.

For other servers it runs `ssh`, and starts `olluter --agent` there, which answers one question and ends. Names and notes travel as plain data, never as part of a command, and everything a server sends back is treated as text only.

Settings, for example `OLLUTER_REFRESH=10 olluter`:

| Setting | What it does |
|---|---|
| `OLLUTER_ACTIVE_MINUTES=10` | how long a session may be quiet before it's "Quiet" (0: only sessions open somewhere are active) |
| `OLLUTER_SAVE_EVERY=30` | seconds between saves while the menu is open |
| `OLLUTER_REFRESH=3` | seconds between refreshes of the list |
| `OLLUTER_WATCH=1` | start with the live view on (key **w**) |
| `OLLUTER_FIRST_SLOT=1` | set to 0 to count from 0 |
| `OLLUTER_AUTOSAVE=cron` | make `--autosave on` use cron instead of systemd |
| `OLLUTER_CLAUDE=claude` | how Claude Code is called on this computer |
| `NO_COLOR=1` | no colors |

To check a change, run `make check` as a normal user (it needs tmux, python3 and ssh-keygen, and never touches your own sessions). GitHub runs the same checks on every change, on Ubuntu 22.04 and 24.04. olluter is free to use and change under the [MIT license](LICENSE).
