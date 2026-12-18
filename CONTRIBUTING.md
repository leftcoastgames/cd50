# Contributing to cd50

The fleet contributor guide lives in the standards repo and applies here
unchanged:
[standards/templates/CONTRIBUTING.md](https://github.com/leftcoastgames/standards/blob/main/templates/CONTRIBUTING.md).

Short version: cd50 sits in **archive mode** — read-only plus
housekeeping; content and code changes need the human's explicit go.
Read `docs/instructions.md` first (the local editing rules and the
grandfathered `##` comment law), keep the gate green
(`godot --headless --import --path godot`), use conventional commits,
no secrets.

Repo specifics:

- **Stack**: Godot 4.8 (upgraded from the archived 4.5.1 pin, 2026-12-18), GDScript;
  the CD entity-component architecture is documented in
  `docs/usage.md`, the catalogue in `docs/project-status.md`.
- **Deploy**: the itch page is dead; the release workflow ships as a
  commented-out stub (`.github/workflows/release-itch.yml`) awaiting a
  revival. `deploy.sh` remains for local exports.