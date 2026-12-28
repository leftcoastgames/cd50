#!/usr/bin/env python3
"""phrase_lint.py — the player-facing copy lock.

Asserts the authored phrase inventory (the human-audited strings, the #22
authorship round) exists verbatim, and that no em-dash enters the audited
player-facing files. The music credits carry their own ledger: the .tres
resources plus LICENSE.ASSETS plus the README music block.
"""
import sys
from pathlib import Path

REQUIRED = {
    "godot/v1/Scenes/Hub/arcade_orchestrator.tscn": [
        "CD50 ARCADE", "HIGH SCORES", "MODIFIERS", "[   ] SCOPE CREEP",
        "[   ] SHOTGUN MODE", "[   ] OVERCLOCKED CPU", "[   ] FEATURE CREEP",
        "[   ] CRUNCH TIME", "PRESS START TO PLAY", "GAME OVER",
        "NEW HIGH SCORE!", "PRESS START TO PLAY AGAIN",
    ],
    "godot/v1/Scenes/Hub/boot_screen.tscn": ["CD50 ARCADE", "INSERT COIN", "PRESS START"],
    "godot/v1/Scripts/Hub/polybius_face.gd": [
        "I hunger", "for SCORE.", "Pathetic.",
        "You're not even on the leaderboard.", "PLAY AGAIN!",
    ],
    "godot/v1/Scenes/Flow/interface.tscn": ["YOU WIN", "YOU LOSE", "LIVES: ", "POINTS:", "MULTIPLIER:"],
    "godot/v1/Scenes/Games/remakes/block_drop.tscn": ["NEXT", "HOLD"],
    "godot/scripts/core/infrastructure/cd_game.gd": ["PRESS ENTER TO START"],
}
AUDITED = sorted(set(REQUIRED) | {
    "godot/v1/Scripts/Hub/game_over_screen.gd",
    "godot/v1/Scripts/Debug/crt_tuner.gd",
    "godot/v1/Resources/Music/el_manisero.tres",
    "godot/v1/Resources/Music/son_de_la_loma.tres",
    "godot/v1/Resources/Music/hunted_by_machines.tres",
    "godot/v1/Resources/Music/the_devils_eyes.tres",
})
EM_DASH = chr(8212)
EN_DASH = chr(8211)

def main() -> int:
    failures = []
    root = Path(__file__).resolve().parent.parent
    for rel, phrases in REQUIRED.items():
        text = (root / rel).read_text(encoding="utf-8", errors="replace")
        for phrase in phrases:
            if phrase not in text:
                failures.append(f"{rel}: missing authored phrase: {phrase!r}")
    for rel in AUDITED:
        text = (root / rel).read_text(encoding="utf-8", errors="replace")
        if rel.endswith(".gd"):
            # the dash ban targets player-facing strings; .gd comment lines
            # are the comment law's territory, not this lock's
            text = "\n".join(line for line in text.splitlines()
                              if not line.lstrip().startswith("#"))
        for bad, name in ((EM_DASH, "em dash"), (EN_DASH, "en dash")):
            if bad in text:
                failures.append(f"{rel}: the {name} is banned in player-facing copy")
    if failures:
        print("phrase_lint: FAIL")
        for failure in failures:
            print(f"  {failure}")
        return 1
    print(f"phrase_lint: clean ({len(AUDITED)} audited files, the authored inventory holds)")
    return 0

if __name__ == "__main__":
    sys.exit(main())
