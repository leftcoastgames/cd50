#!/usr/bin/env bash
# CD50 — the itch.io deploy ritual (the standards pattern).
#
#   gate → export (Godot web build) → gitleaks precheck → butler push → verify
#
# Config resolution (first hit wins — see deploy.local.example.json):
#   1. ./deploy.local.json                (git-ignored)
#   2. ~/projects/shared/deploy.local.json  (["cd50"] section)
#
# Schema: itchUser, itchGame, itchChannel, godotBin (optional override),
#         butlerApiKey — SHARED CONFIG ONLY, never in this repo.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR/godot"
BUILD_DIR="$SCRIPT_DIR/build/web"

GODOT_VERSION="4.5.1.stable"
GODOT_DEFAULT="$HOME/.var/app/io.github.MakovWait.Godots/data/godot/app_userdata/Godots/versions/Godot_v4_5_1-stable_linux_x86_64/Godot_v4.5.1-stable_linux.x86_64"
GODOTS_TEMPLATES="$HOME/.var/app/io.github.MakovWait.Godots/data/godot/export_templates"
HOST_TEMPLATES="$HOME/.local/share/godot/export_templates"

config_get() {
	local key="$1" val=""
	for cfg in "$SCRIPT_DIR/deploy.local.json" "${PROJECTS_SHARED:-$HOME/projects/shared}/deploy.local.json"; do
		[ -f "$cfg" ] || continue
		val="$(jq -r --arg r "cd50" --arg k "$key" '.[$r][$k] // empty' "$cfg" 2>/dev/null || true)"
		[ -n "$val" ] && { printf '%s' "$val"; return 0; }
	done
	echo "ERROR: no config for cd50.$key — fill deploy.local.json (see deploy.local.example.json)" >&2
	exit 1
}

ITCH_USER="$(config_get itchUser)"
ITCH_GAME="$(config_get itchGame)"
ITCH_CHANNEL="$(config_get itchChannel)"
GODOT_BIN="$(jq -r --arg r cd50 '.[$r].godotBin // empty' "${PROJECTS_SHARED:-$HOME/projects/shared}/deploy.local.json" 2>/dev/null || true)"
GODOT_BIN="${GODOT_BIN:-$GODOT_DEFAULT}"
BUTLER_API_KEY="$(config_get butlerApiKey)"
export BUTLER_API_KEY

step() { printf '\033[0;32m▶\033[0m %s\n' "$*"; }
fail() { printf '\033[0;31m✗\033[0m %s\n' "$*" >&2; exit 1; }
ok()   { printf '\033[0;32m✓\033[0m %s\n' "$*"; }

# ── the gate ──
step "the gate: export templates present"
[ -d "$HOST_TEMPLATES/$GODOT_VERSION" ] || {
	mkdir -p "$HOST_TEMPLATES"
	[ -d "$GODOTS_TEMPLATES/$GODOT_VERSION" ] || fail "export templates not found — open Godots and download the Web template for $GODOT_VERSION"
	ln -s "$GODOTS_TEMPLATES/$GODOT_VERSION" "$HOST_TEMPLATES/$GODOT_VERSION"
	ok "templates linked ($GODOT_VERSION)"
}

# ── leak precheck (the standards' secret law) ──
if command -v gitleaks >/dev/null 2>&1; then
	step "gitleaks: scanning for leaks before shipping"
	gitleaks detect --no-banner --redact -q || fail "gitleaks found leaks — fix, rotate, scrub before deploying"
	ok "no leaks"
fi

# ── announce ──
head="$(git -C "$SCRIPT_DIR" rev-parse --short HEAD 2>/dev/null || echo unknown)"
dirty="$(git -C "$SCRIPT_DIR" status --porcelain 2>/dev/null || true)"
step "deploying ${head}${dirty:+ (dirty tree — deploying anyway; the log deserves the truth)}"

# ── export ──
step "exporting the web build (Godot $GODOT_VERSION)..."
[ -f "$GODOT_BIN" ] || fail "Godot binary not found: $GODOT_BIN"
mkdir -p "$BUILD_DIR"
(cd "$PROJECT_DIR" && "$GODOT_BIN" --headless --export-release "Web" 2>&1 | tail -5)
[ -f "$BUILD_DIR/index.html" ] || fail "export failed — index.html missing in $BUILD_DIR"
ok "export complete ($(du -sh "$BUILD_DIR" | cut -f1))"

# ── butler ──
if ! command -v butler >/dev/null 2>&1; then
	step "installing butler to ~/.local/bin/"
	mkdir -p ~/.local/bin
	url="$(curl -sL https://api.github.com/repos/itchio/butler/releases/latest | jq -r '.assets[] | select(.name | test("linux-amd64")) | .browser_download_url' | head -1)"
	curl -sL -o /tmp/butler.zip "$url" && unzip -qjo /tmp/butler.zip -d ~/.local/bin/ && chmod +x ~/.local/bin/butler && rm -f /tmp/butler.zip
	ok "butler installed"
fi

step "pushing to itch.io ($ITCH_USER/$ITCH_GAME:$ITCH_CHANNEL)..."
butler push "$BUILD_DIR" "$ITCH_USER/$ITCH_GAME:$ITCH_CHANNEL"
ok "pushed"

# ── verify ──
url="https://$ITCH_USER.itch.io/$ITCH_GAME"
code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 "$url" || true)"
ok "live at $url (verify: HTTP ${code:-?} — check the page on the device you test with)"
