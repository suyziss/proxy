#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

APP_NAME="Suyziss Proxy"
CONFIG_FILE="$HOME/.config/suyziss-proxy/config.toml"
STATE_DIR="$HOME/.local/state/suyziss-proxy"
LOG_FILE="$STATE_DIR/proxy.log"
PID_FILE="$STATE_DIR/proxy.pid"
MTG="$HOME/go/bin/mtg"

mkdir -p "$STATE_DIR"
if command -v mtg >/dev/null 2>&1; then MTG="$(command -v mtg)"; fi

log() { printf '[%s] %s\n' "$APP_NAME" "$*"; }
die() { log "ERROR: $*"; exit 1; }

is_running() {
  [[ -f "$PID_FILE" ]] || return 1
  local pid
  pid="$(cat "$PID_FILE" 2>/dev/null || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  kill -0 "$pid" 2>/dev/null
}

require_config() {
  [[ -f "$CONFIG_FILE" ]] || die "Config not found. Run ./setup.sh first."
  [[ -x "$MTG" ]] || die "mtg not found. Run ./install.sh first."
}

start_proxy() {
  require_config
  if is_running; then
    log "Already running (PID $(cat "$PID_FILE"))."
    return 0
  fi
  rm -f "$PID_FILE"
  log "Starting listener from private config..."
  nohup "$MTG" run "$CONFIG_FILE" >> "$LOG_FILE" 2>&1 </dev/null &
  local pid=$!
  printf '%s\n' "$pid" > "$PID_FILE"
  sleep 2
  if kill -0 "$pid" 2>/dev/null; then
    log "Started (PID $pid)."
  else
    rm -f "$PID_FILE"
    log "Startup failed. Recent log output:"
    tail -n 40 "$LOG_FILE" 2>/dev/null || true
    return 1
  fi
}

stop_proxy() {
  if ! is_running; then
    rm -f "$PID_FILE"
    log "Not running."
    return 0
  fi
  local pid
  pid="$(cat "$PID_FILE")"
  kill "$pid" 2>/dev/null || true
  for _ in {1..10}; do
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
  done
  if kill -0 "$pid" 2>/dev/null; then
    log "Process did not stop in time; sending SIGKILL."
    kill -9 "$pid" 2>/dev/null || true
  fi
  rm -f "$PID_FILE"
  log "Stopped."
}

status_proxy() {
  if is_running; then
    log "RUNNING (PID $(cat "$PID_FILE"))."
    return 0
  fi
  rm -f "$PID_FILE"
  log "STOPPED."
  return 1
}

show_access() {
  require_config
  "$MTG" access "$CONFIG_FILE"
}

show_doctor() {
  require_config
  "$MTG" doctor "$CONFIG_FILE"
}

show_logs() {
  touch "$LOG_FILE"
  tail -n 60 -f "$LOG_FILE"
}

usage() {
  cat <<'EOF'
Suyziss Proxy manager

Usage: ./proxy.sh <command>

Commands:
  start    Start MTG in background
  stop     Stop MTG
  restart  Restart MTG
  status   Show process status
  logs     Follow recent logs
  doctor   Run MTG diagnostics
  access   Print Telegram proxy connection information
EOF
}

case "${1:-}" in
  start) start_proxy ;;
  stop) stop_proxy ;;
  restart) stop_proxy; start_proxy ;;
  status) status_proxy ;;
  logs) show_logs ;;
  doctor) show_doctor ;;
  access) show_access ;;
  *) usage; exit 2 ;;
esac
