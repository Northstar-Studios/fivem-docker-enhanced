#!/bin/sh
# FiveM Enhanced (Cfx Server) launcher: installs, updates and starts txAdmin.
set -eu

DATA_DIR="${DATA_DIR:-/data}"
SERVER_DIR="$DATA_DIR/server"      # server binaries (replaced on update)
TX_DIR="$DATA_DIR/txData"          # txAdmin + your server data (never touched by updates)
SRC_FILE="$SERVER_DIR/.source_url"
AUTO_UPDATE="${AUTO_UPDATE:-true}"
TXADMIN_PORT="${TXADMIN_PORT:-40120}"

log() { echo "[fivem] $*"; }
die() { echo "[fivem] ERROR: $*" >&2; exit 1; }

detect_url() {
  curl -fsSL --max-time 20 "$DOCS_URL" 2>/dev/null \
    | grep -oE 'https://[A-Za-z0-9.-]+/prod/[A-Za-z0-9-]+/cfx-server_linux_x64\.tar\.xz' \
    | head -n1 || true
}

install_server() {
  url="$1"
  tmp="$(mktemp -d "$DATA_DIR/.dl.XXXXXX")"
  log "Downloading $url"
  if ! curl -fL --retry 3 --retry-delay 2 -o "$tmp/server.tar.xz" "$url"; then
    rm -rf "$tmp"; log "Download failed"; return 1
  fi
  if ! tar -tJf "$tmp/server.tar.xz" >/dev/null 2>&1; then
    rm -rf "$tmp"; log "Downloaded file is not a valid tar.xz"; return 1
  fi
  mkdir "$tmp/server"
  tar -xJf "$tmp/server.tar.xz" -C "$tmp/server"
  if [ ! -f "$tmp/server/run.sh" ]; then
    log "run.sh not found in archive, contents:"; ls -la "$tmp/server" || true
    rm -rf "$tmp"; return 1
  fi
  rm -rf "$SERVER_DIR.old"
  [ -d "$SERVER_DIR" ] && mv "$SERVER_DIR" "$SERVER_DIR.old"
  mv "$tmp/server" "$SERVER_DIR"
  echo "$url" > "$SRC_FILE"
  rm -rf "$SERVER_DIR.old" "$tmp"
  log "Installed server files"
}

mkdir -p "$DATA_DIR" "$TX_DIR"

# ---- decide which build we want ----
WANT="${CFX_SERVER_URL:-}"
if [ -z "$WANT" ] && [ "$AUTO_UPDATE" = "true" ]; then
  WANT="$(detect_url)"
  [ -n "$WANT" ] && log "Latest build found: $WANT" || log "Could not auto-detect latest build"
fi
INSTALLED="$(cat "$SRC_FILE" 2>/dev/null || true)"

if [ ! -f "$SERVER_DIR/run.sh" ]; then
  if [ -z "$WANT" ]; then
    WANT="$FALLBACK_URL"
    log "Nothing installed and no URL detected, using fallback build"
  fi
  install_server "$WANT" || die "First install failed. Set CFX_SERVER_URL to a cfx-server_linux_x64.tar.xz link from https://docs.fivem.net/docs/server-download/ (FiveM for GTAV Enhanced > Linux)"
elif [ -n "$WANT" ] && [ "$WANT" != "$INSTALLED" ]; then
  log "Updating server build"
  install_server "$WANT" || log "Update failed, keeping the installed build"
else
  log "Server files up to date"
fi

# ---- permissions + launch ----
# txAdmin v8+ is configured through TXHOST_* env vars (the old +set convars are rejected)
export TXHOST_DATA_PATH="$TX_DIR"
export TXHOST_TXA_PORT="$TXADMIN_PORT"
chmod +x "$SERVER_DIR/run.sh" 2>/dev/null || true

if [ "$(id -u)" = "0" ]; then
  for d in "$DATA_DIR" "$TX_DIR" "$SERVER_DIR"; do
    [ "$(stat -c %u "$d")" = "1001" ] || chown -R 1001:1001 "$d"
  done
  [ "$(stat -c %u "$SERVER_DIR/run.sh")" = "1001" ] || chown -R 1001:1001 "$SERVER_DIR"
  RUNNER="su-exec 1001:1001"
else
  RUNNER=""
fi


# ---- sanity check: can run.sh actually start? ----
SHEBANG="$(head -n1 "$SERVER_DIR/run.sh" 2>/dev/null || true)"
case "$SHEBANG" in
  '#!'*)
    INTERP="$(echo "${SHEBANG#??}" | awk '{print $1}')"
    [ "$(basename "$INTERP")" = "env" ] && INTERP="$(echo "${SHEBANG#??}" | awk '{print $2}')"
    if ! command -v "$INTERP" >/dev/null 2>&1 && [ ! -x "$INTERP" ]; then
      log "run.sh needs '$INTERP' which is missing in this image. Files:"
      ls -la "$SERVER_DIR" | head -30
      die "Missing interpreter '$INTERP' (shebang: $SHEBANG)"
    fi
    ;;
  *) log "run.sh has no shebang line (first line: $SHEBANG)";;
esac

cd "$SERVER_DIR"
log "Starting FiveM Enhanced + txAdmin (check logs for the PIN on first run)"
# shellcheck disable=SC2086
exec $RUNNER ./run.sh "$@"
