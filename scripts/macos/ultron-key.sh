#!/usr/bin/env bash
# Open Ultron, already listening, from a key on a Mac (such as the F5 microphone key).
#
#   ultron-key.sh             start Ultron if needed, show its window and listen
#   ultron-key.sh install     make ~/Applications/Ultron.app and the Karabiner rule
#   ultron-key.sh uninstall   remove both
#
# macOS doesn't let an app replace Siri itself. Karabiner-Elements can give the key to
# Ultron instead; without it, open Ultron.app any other way (Dock, Shortcuts, "Hey Siri,
# open Ultron"). Works with the bash 3.2 that macOS ships.
set -euo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
ROOT="$(cd "$(dirname "$SELF")/../.." && pwd)"
APP="$HOME/Applications/Ultron.app"
RULE="$HOME/.config/karabiner/assets/complex_modifications/ultron.json"
LOG="$HOME/Library/Logs/Ultron-key.log"
BASE="http://127.0.0.1:5173"
URL="$BASE/ultron#listen"
START_TIMEOUT_S="${ULTRON_START_TIMEOUT_S:-300}" # the first start installs packages

fail() {
  echo "Ultron: $1" >&2
  osascript -e 'on run argv' \
    -e 'display dialog (item 1 of argv) with title "Ultron" buttons {"OK"} default button 1' \
    -e 'end run' -- "$1" >/dev/null 2>&1 || true
  exit 1
}

# An app opened from Finder gets a bare PATH, without Homebrew, uv or nvm.
find_tools() {
  export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
  if ! command -v uv >/dev/null || ! command -v npm >/dev/null; then
    local found
    found="$("${SHELL:-/bin/zsh}" -lic 'printf "\n@PATH@%s\n" "$PATH"' </dev/null 2>/dev/null |
      sed -n 's/^@PATH@//p' | tail -n 1)" || true
    [ -z "$found" ] || export PATH="$PATH:$found"
  fi
  command -v uv >/dev/null || fail "uv isn't installed. Get it from docs.astral.sh/uv, then try again."
  command -v npm >/dev/null || fail "Node.js isn't installed. Get version 22 or newer from nodejs.org, then try again."
}

is_up() {
  curl -fsS --max-time 3 "$BASE/" 2>/dev/null | grep -q '<title>Ultron</title>' &&
    curl -fsS --max-time 3 "$BASE/health" >/dev/null 2>&1
}

start_failed() {
  if tail -n 5 "$HOME/.openjarvis/server.log" 2>/dev/null | grep -q "No inference engine"; then
    fail "Ultron has no AI to answer with yet. Open the Ollama app, or add an AI key, then try again."
  fi
  fail "Ultron couldn't start: $(tail -n 5 "$LOG")"
}

start_ultron() {
  find_tools
  osascript -e 'display notification "Starting. The first time can take a few minutes." with title "Ultron"' \
    >/dev/null 2>&1 || true
  mkdir -p "$(dirname "$LOG")"
  cd "$ROOT"
  nohup uv run ultron gui --no-browser >"$LOG" 2>&1 </dev/null &
  local pid=$! waited=0
  until is_up; do
    kill -0 "$pid" 2>/dev/null || start_failed
    [ "$waited" -lt "$START_TIMEOUT_S" ] || fail "Ultron is taking too long to start. Details: $LOG"
    sleep 1
    waited=$((waited + 1))
  done
}

# Chrome keeps the microphone permission and can reuse the open window. Prints "yes" if
# one was found; changing only the hash doesn't reload it, so the conversation stays.
reuse_chrome_window() {
  pgrep -xq "Google Chrome" || return 1
  [ "$(osascript - "$BASE/ultron" "$URL" <<'OSA' 2>/dev/null
on run argv
  tell application "Google Chrome"
    repeat with w in windows
      set i to 0
      repeat with t in tabs of w
        set i to i + 1
        if URL of t starts with (item 1 of argv) then
          set URL of t to (item 2 of argv)
          set active tab index of w to i
          set index of w to 1
          activate
          return "yes"
        end if
      end repeat
    end repeat
  end tell
  return "no"
end run
OSA
  )" = "yes" ]
}

show_ultron() {
  reuse_chrome_window && return
  open -na "Google Chrome" --args "--app=$URL" 2>/dev/null || open "$URL"
}

install_key() {
  [ "$(uname -s)" = "Darwin" ] || fail "This is only for a Mac."
  mkdir -p "$(dirname "$APP")" "$(dirname "$RULE")"
  local quoted=${SELF//\\/\\\\}
  quoted=${quoted//\"/\\\"}
  osacompile -o "$APP" -e "do shell script \"/bin/bash \" & quoted form of \"$quoted\""
  # The microphone key reaches Karabiner as a plain F5. With fn held it stays F5.
  cat >"$RULE" <<'JSON'
{
  "title": "Ultron",
  "rules": [
    {
      "description": "Microphone key (F5) opens Ultron instead of Siri / Dictation",
      "manipulators": [
        {
          "type": "basic",
          "from": { "key_code": "f5" },
          "to": [{ "shell_command": "open \"$HOME/Applications/Ultron.app\"" }]
        }
      ]
    }
  ]
}
JSON
  cat <<EOF
Made $APP
and a Karabiner-Elements rule for the microphone key (F5).

To give Ultron the key:
  1. Install Karabiner-Elements from https://karabiner-elements.pqrs.org and allow what it asks for.
  2. In it: Complex Modifications > Add predefined rule > Ultron > Enable.
  3. Press the key. Allow the microphone, and allow Ultron to control Chrome.
EOF
}

case "${1:-open}" in
  open)
    is_up || start_ultron
    show_ultron
    ;;
  install) install_key ;;
  uninstall)
    rm -rf "$APP"
    rm -f "$RULE"
    echo "Removed. If the rule is still listed in Karabiner-Elements, remove it there too."
    ;;
  *)
    sed -n '2,6p' "$SELF"
    exit 2
    ;;
esac
