# olluter

**olluter** is a simple menu for your terminal sessions.

Type `olluter` and you get a numbered list of every session running on the computer.
Pick one with the arrow keys (or type its number), then choose **Open** or **Close**. That's it.

Behind the scenes it uses a tool called *tmux*, but you don't need to know anything about tmux to use olluter.

![Choosing what to do with a session](screenshots/2-open-or-close.png)

| The session list | Closing asks first | Inside a session |
|---|---|---|
| ![list](screenshots/1-session-list.png) | ![confirm](screenshots/3-close-confirm.png) | ![inside](screenshots/4-inside-session.png) |

---

## Contents

1. [What is a "session"?](#1-what-is-a-session)
2. [What you need](#2-what-you-need)
3. [Install](#3-install)
4. [Use it, step by step](#4-use-it-step-by-step)
5. [All the keys](#5-all-the-keys)
6. [Update or uninstall](#6-update-or-uninstall)
7. [Troubleshooting](#7-troubleshooting)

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

You should see `olluter 1.2.0`.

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

You'll see the list of live sessions inside a box, with the first one highlighted. If there are none, you'll see *"No sessions are running yet."*

### Make your first session

1. Press **n**.
2. Type a name, like `backup`, and press **Enter**. (Or just press Enter and olluter picks a name.)
3. The **Open / Close / Back** buttons appear with **Open** highlighted. Press **Enter** to open it.

You're now inside the session. It looks like a normal terminal with a green bar at the bottom. Run whatever you like there.

### Go back to the list (the session keeps running)

Press **Ctrl-b**, let go, then press **d**.

> "Ctrl-b" means: hold the **Ctrl** key, tap **b**, and let go of both. *Then* tap **d** on its own.

You're back on the olluter list, and it says *"Back from backup. It's still running."*

### Open a session again

1. Move the highlight to it with the **↑ ↓ arrow keys** (or type its **number**, like `2`), and press **Enter**.
2. **Open** is already highlighted, so press **Enter** again. (Or press **o**.)

### Close a session for good

1. Highlight it (arrows or number) and press **Enter**.
2. Press **→** to highlight **Close** and press **Enter**. (Or just press **c**.)
3. olluter asks *"Close ...? Everything running inside it will stop."* with **Yes, close it** highlighted. Press **Enter** (or **y**) to close it. To cancel, press **Esc** or **n**.
4. You'll see *"✓ Closed ... Its slot stays free."*

### Session numbers stay put

Every session keeps its number (its *slot*) for as long as it runs. If you close session **1**, slot 1 is shown as **(free)** and session **2** is still number **2**.

- A new session (**n**) takes the **first free slot**, so it would go into slot 1.
- Want a new session in a specific free slot? Type that number and press **Enter**.
- Want the numbers neat again? Press **s** (*renumber*). Everyone moves up to fill the gaps (1, 2, 3...), in the same order.
- Prefer counting from 0? Start olluter with `OLLUTER_FIRST_SLOT=0 olluter`. (To make it permanent, add `export OLLUTER_FIRST_SLOT=0` to your `~/.bashrc`.)

The numbers are saved inside tmux itself, so they stay the same if you quit and reopen olluter, and everyone on the same account sees the same numbers.

### Leave olluter

Press **Ctrl-x** on the list (or **q**). Your sessions keep running. Type `olluter` any time to come back to them, even after logging out and back in.

---

## 5. All the keys

**On the list**

| Press | What happens |
|---|---|
| **↑ ↓** (or a **number**) | move the highlight |
| **Enter** | select the highlighted session (on a free slot: start a new session there) |
| **n** | start a new session (it takes the first free slot) |
| **s** | renumber: close the gaps left by closed sessions |
| **r** | refresh the list (it also refreshes by itself every few seconds) |
| **Ctrl-x** or **q** | leave olluter |

**After choosing a session**

| Press | What happens |
|---|---|
| **← →** then **Enter** | pick Open, Close or Back |
| **o** | **Open**: go into the session |
| **c** | **Close**: end the session (asks you to confirm with **Enter** or **y** first) |
| **b** or **Esc** | **Back** to the list |

**Inside a session**

| Press | What happens |
|---|---|
| **Ctrl-b**, then **d** | go back to the olluter list; the session keeps running |
| type `exit` and press Enter | ends the session completely and takes you back to the list |

---

## 6. Update or uninstall

**Update:** run the install command from step 3 again. It replaces the old version.

**Uninstall:**

```bash
sudo rm /usr/local/bin/olluter      # if you installed normally
rm ~/.local/bin/olluter             # if you installed with --user
```

Uninstalling olluter doesn't touch your sessions or tmux. (If you used `--user`, you can also delete the line marked `# added by olluter installer` from `~/.bashrc`, `~/.zshrc` and `~/.profile`.)

---

## 7. Troubleshooting

**"You are already inside a tmux session"**
You started olluter from inside a session. Press **Ctrl-b** then **d** to step out, then type `olluter` again.

**"olluter needs tmux"**
Run `olluter --install-tmux`, or install tmux by hand using the table in [What you need](#2-what-you-need).

**I closed a session but it's still in the list**
Look at the message under the list. If olluter couldn't close it, it says so and shows tmux's own reason. A session can also come back if another program restarts it automatically (some servers do this for important services).

**Weird symbols instead of lines and arrows**
Your terminal isn't set to UTF-8. olluter normally notices this and switches to plain `+ - |` characters. If it doesn't, run `export LANG=C.UTF-8` before `olluter`.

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

olluter is a single bash script. It runs `tmux list-sessions`, `tmux attach-session`, `tmux new-session` and `tmux kill-session` for you. Set `OLLUTER_REFRESH=10` to refresh the list every 10 seconds instead of 3, and `NO_COLOR=1` to turn off colors.
