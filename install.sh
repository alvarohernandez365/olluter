#!/usr/bin/env bash
# Installs olluter (and tmux, if it's missing) so you can type "olluter" anywhere.
#
# Usage:
#   From a downloaded copy:   bash install.sh
#   Straight from the web:    curl -fsSL <raw-url>/install.sh | bash
#
# Options (add after "bash install.sh", or after "bash -s --" when piping from curl):
#   --user   install only for you, in ~/.local/bin (no admin password needed for olluter)
#   --yes    don't ask before installing tmux
#
# If the 'olluter' file isn't next to this script, it is downloaded from
# OLLUTER_URL (default: the newest version in the GitHub repository).
# To get one fixed version instead, set OLLUTER_TAG, for example:
#   curl -fsSL <raw-url>/install.sh | OLLUTER_TAG=v3.0.1 bash
set -e

OLLUTER_TAG="${OLLUTER_TAG:-main}"
case "$OLLUTER_TAG" in *[!A-Za-z0-9._-]*|"") echo "OLLUTER_TAG looks wrong: $OLLUTER_TAG"; exit 2 ;; esac
OLLUTER_URL="${OLLUTER_URL:-https://raw.githubusercontent.com/alvarohernandez365/olluter/$OLLUTER_TAG/olluter}"

USER_ONLY=0; YES=0
for arg in "$@"; do
  case "$arg" in
    --user) USER_ONLY=1 ;;
    -y|--yes) YES=1 ;;
    *) echo "Unknown option: $arg (use --user and/or --yes)"; exit 2 ;;
  esac
done

say()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m ok\033[0m %s\n' "$*"; }

# ---------- 1. get the olluter file ----------
HERE="$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" 2>/dev/null && pwd || pwd)"
SRC="$HERE/olluter"
if [[ ! -f "$SRC" ]] || ! head -1 "$SRC" | grep -q bash; then
  say "Downloading olluter..."
  TMP="$(mktemp)"
  trap 'rm -f "$TMP"' EXIT
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$OLLUTER_URL" -o "$TMP"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO "$TMP" "$OLLUTER_URL"
  else
    echo "Please install curl or wget first, or download the olluter files by hand."
    exit 1
  fi
  if ! head -1 "$TMP" | grep -q bash; then
    echo "The download didn't look like olluter. Check your internet connection and try again."
    exit 1
  fi
  SRC="$TMP"
fi

# ---------- 2. install it ----------
#   --user                  -> ~/.local/bin
#   /usr/local/bin writable -> /usr/local/bin
#   otherwise               -> /usr/local/bin with sudo, or ~/.local/bin if there's no sudo
if (( USER_ONLY )); then
  DEST="$HOME/.local/bin"; mkdir -p "$DEST"; install -m 755 "$SRC" "$DEST/olluter"
elif [[ -w /usr/local/bin ]]; then
  DEST=/usr/local/bin; install -m 755 "$SRC" "$DEST/olluter"
elif command -v sudo >/dev/null 2>&1; then
  say "Installing olluter for everyone on this computer (you may be asked for your password)."
  echo "    (No admin password? Stop with Ctrl-c and add --user to install just for you.)"
  DEST=/usr/local/bin; sudo install -m 755 "$SRC" "$DEST/olluter"
else
  DEST="$HOME/.local/bin"; mkdir -p "$DEST"; install -m 755 "$SRC" "$DEST/olluter"
fi
ok "olluter $("$DEST/olluter" --version | awk '{print $2}') installed in $DEST"

# make sure the folder is on the PATH (for ~/.local/bin installs)
case ":$PATH:" in
  *":$DEST:"*) PATH_OK=1 ;;
  *)
    PATH_OK=0
    line="export PATH=\"$DEST:\$PATH\"  # added by olluter installer"
    for rc in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.profile"; do
      [[ -f "$rc" || "$rc" == "$HOME/.profile" ]] || continue
      grep -qs "added by olluter installer" "$rc" || echo "$line" >> "$rc"
    done
    ok "Added $DEST to your PATH (in your shell settings)"
    ;;
esac

# ---------- 3. tmux ----------
if command -v tmux >/dev/null 2>&1; then
  ok "tmux is already installed ($(tmux -V))"
else
  say "olluter needs tmux, which isn't installed yet."
  if (( YES )); then
    "$DEST/olluter" --install-tmux --yes || true
  else
    "$DEST/olluter" --install-tmux || true
  fi
fi

echo
if ! command -v tmux >/dev/null 2>&1; then
  printf '\033[1;33molluter is installed, but tmux is not yet.\033[0m\n'
  echo "Fix the problem above (often: no internet, or no admin rights), then run:  olluter --install-tmux"
elif (( PATH_OK )); then
  printf '\033[1;32mAll set!\033[0m Type:  \033[1molluter\033[0m\n'
else
  printf '\033[1;32mAll set!\033[0m Close this terminal and open a new one, then type:  \033[1molluter\033[0m\n'
fi
