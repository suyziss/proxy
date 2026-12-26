#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

log() { printf '\n[Suyziss Proxy] %s\n' "$*"; }
die() { log "ERROR: $*"; exit 1; }

if [[ -z "${PREFIX:-}" || ! -d "$PREFIX" ]]; then
  die "This installer is intended for Termux."
fi

command -v pkg >/dev/null 2>&1 || die "Termux pkg command not found."
command -v go >/dev/null 2>&1 || {
  log "Installing Go and Git..."
  pkg update
  pkg install -y golang git
}

log "Installing/updating MTG v2..."
mkdir -p "$HOME/go/bin"
export PATH="$PATH:$HOME/go/bin"
go install github.com/9seconds/mtg/v2@latest

[[ -x "$HOME/go/bin/mtg" ]] || die "MTG binary was not created at $HOME/go/bin/mtg."
log "Installation complete."
"$HOME/go/bin/mtg" --version
log "Next: run ./setup.sh"
