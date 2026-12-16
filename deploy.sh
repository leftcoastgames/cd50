#!/usr/bin/env bash
# cd50 — the itch.io deploy ritual as a thin wrapper over the shared library.
#   gate (export templates) → announce + leak precheck → export (Godot web)
#   → butler push (itch_push) → verify
# Run from the repo root. Config keys: itchUser, itchGame, itchChannel,
# godotBin (optional override), butlerApiKey — SHARED CONFIG ONLY, never
# in this repo (see deploy.local.example.json).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR/godot"
BUILD_DIR="$SCRIPT_DIR/build/web"

LIB="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null)/../../standards/deploy/deploy-lib.sh"
if [ ! -f "$LIB" ]; then
	echo "ERROR: the standards tree is not beside this repo." >&2
	echo "       clone the projects tree, or vendor deploy-lib.sh here." >&2
	exit 1
fi
# shellcheck source=../../standards/deploy/deploy-lib.sh
. "$LIB"

GODOT_VERSION="4.5.1.stable"
GODOT_DEFAULT="$HOME/.var/app/io.github.MakovWait.Godots/data/godot/app_userdata/Godots/versions/Godot_v4_5_1-stable_linux_x86_64/Godot_v4.5.1-stable_linux.x86_64"
GODOTS_TEMPLATES="$HOME/.var/app/io.github.MakovWait.Godots/data/godot/export_templates"
HOST_TEMPLATES="$HOME/.local/share/godot/export_templates"
GODOT_BIN="$(config_get_opt cd50 godotBin)"
GODOT_BIN="${GODOT_BIN:-$GODOT_DEFAULT}"

step() { printf '\033[0;32m▶\033[0m %s\n' "$*"; }
fail() { printf '\033[0;31m✗\033[0m %s\n' "$*" >&2; exit 1; }
ok()   { printf '\033[0;32m✓\033[0m %s\n' "$*"; }

# ── export templates present ──
step "the gate: export templates present"
[ -d "$HOST_TEMPLATES/$GODOT_VERSION" ] || {
	mkdir -p "$HOST_TEMPLATES"
	[ -d "$GODOTS_TEMPLATES/$GODOT_VERSION" ] || fail "export templates not found — open Godots and download the Web template for $GODOT_VERSION"
	ln -s "$GODOTS_TEMPLATES/$GODOT_VERSION" "$HOST_TEMPLATES/$GODOT_VERSION"
	ok "templates linked ($GODOT_VERSION)"
}

# ── the ritual: announce + leak precheck (the library owns these) ──
announce
gitleaks_precheck

# ── export ──
step "exporting the web build (Godot $GODOT_VERSION)..."
[ -f "$GODOT_BIN" ] || fail "Godot binary not found: $GODOT_BIN"
mkdir -p "$BUILD_DIR"
(cd "$PROJECT_DIR" && "$GODOT_BIN" --headless --export-release "Web" 2>&1 | tail -5)
[ -f "$BUILD_DIR/index.html" ] || fail "export failed — index.html missing in $BUILD_DIR"
ok "export complete ($(du -sh "$BUILD_DIR" | cut -f1))"

# ── butler present ──
if ! command -v butler >/dev/null 2>&1; then
	step "installing butler to ~/.local/bin/"
	mkdir -p ~/.local/bin
	url="$(curl -sL https://api.github.com/repos/itchio/butler/releases/latest | jq -r '.assets[] | select(.name | test("linux-amd64")) | .browser_download_url' | head -1)"
	curl -sL -o /tmp/butler.zip "$url" && unzip -qjo /tmp/butler.zip -d ~/.local/bin/ && chmod +x ~/.local/bin/butler && rm -f /tmp/butler.zip
	ok "butler installed"
fi

# ── ship (the library resolves user/game/key and pushes) ──
itch_push cd50 "$BUILD_DIR" "$(config_get cd50 itchChannel)"

# ── verify ──
ITCH_USER="$(config_get cd50 itchUser)"
ITCH_GAME="$(config_get cd50 itchGame)"
url="https://$ITCH_USER.itch.io/$ITCH_GAME"
code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$url" || true)"
ok "live at $url (verify: HTTP ${code:-?} — check the page on the device you test with)"
