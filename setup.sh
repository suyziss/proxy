#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

APP_NAME="Suyziss Proxy"
CONFIG_DIR="$HOME/.config/suyziss-proxy"
CONFIG_FILE="$CONFIG_DIR/config.toml"
DEFAULT_BIND="0.0.0.0:8443"

log() { printf '\n[%s] %s\n' "$APP_NAME" "$*"; }
die() { log "ERROR: $*"; exit 1; }

MTG="$HOME/go/bin/mtg"
if ! command -v mtg >/dev/null 2>&1 && [[ ! -x "$MTG" ]]; then
  die "mtg not found. Run ./install.sh first."
fi
command -v mtg >/dev/null 2>&1 && MTG="$(command -v mtg)"

if [[ -f "$CONFIG_FILE" ]]; then
  log "A configuration already exists: $CONFIG_FILE"
  read -r -p "Replace it and rotate the secret? [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]] || { log "Keeping existing configuration."; exit 0; }
fi

printf 'Hostname from a domain you control (DNS must point to this proxy public IP): '
IFS= read -r hostname
hostname="${hostname,,}"
[[ "$hostname" =~ ^[a-z0-9.-]+$ ]] || die "Invalid hostname."
[[ "$hostname" == *.* ]] || die "Enter a fully qualified domain name."

log "Generating MTG v2 FakeTLS secret..."
secret="$("$MTG" generate-secret --hex "$hostname")"
secret="$(printf '%s' "$secret" | tr -d '\r\n[:space:]')"
[[ "$secret" == ee* ]] || die "MTG returned an unexpected secret format."

mkdir -p "$CONFIG_DIR"
umask 077
cat > "$CONFIG_FILE" <<EOF
secret = "$secret"
bind-to = "$DEFAULT_BIND"
EOF
chmod 600 "$CONFIG_FILE"

log "Configuration created: $CONFIG_FILE"
log "Listener: $DEFAULT_BIND"
log "Keep the secret private. Next run: ./proxy.sh doctor"
