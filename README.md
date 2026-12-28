# CD50

**A Godot 4.5 engine for building arcade games from generic, reusable components, zero game-specific scripts.**

![The CD50 Arcade title screen](docs/assets/hero.png)

[![Documentation Status](https://readthedocs.org/projects/cd50/badge/?version=latest)](https://cd50.readthedocs.io/en/latest/)

Status: in-development · the archived V1 tree and the V2 composable architecture

CD50's core is its **V2 Composable Architecture**: every game is a `.tscn` assembly of small, single-purpose components, wired together with signals and data resources rather than code. There are **191 reusable components** and no game-specific scripts anywhere in the project. The interesting part isn't the games; it's the runtime that makes composition, signal buses, and a deterministic priority cascade replace traditional per-game logic.

The architecture is proven out by **Bug Blaster 2** (a Galaga-style game with capture/rescue and five looping levels), implemented entirely as scene composition.

> **New to the project?** Read **[docs/usage.md](docs/usage.md)**: the deep-dive guide to how every component category works together, with a full end-to-end walkthrough of Bug Blaster 2.

## CI/CD

<!-- Put the exact commands to CI/CD the repo here. -->

    godot --headless --import --path godot   # the headless import (CI runs it on 4.8)
    python3 tools/godot_a11y_audit.py --project-dir godot   # the a11y law, over every interactive node
    python3 tools/phrase_lint.py   # the player-facing copy lock (the authored inventory)

The map, comments, and credits gates are stubs (#6, #8, #9): announced, not yet enforced. markdown_lint skips `godot/` (the naming law cannot bind the generated corpus) and `docs/planning/` (the historical phase names).

## Usage

Quick start:

1. Open the `godot/` folder in **Godot 4.5**.
2. Run **`godot/games/bug_blaster_2.tscn`**: that's the whole game; it boots into attract mode, press start to play.
3. Open **`godot/entities/player/bug_blaster_2_player.tscn`** to see how a player is composed: a `PlayerMoveBrain` (intent), a `DirectMovementLeg` (movement), a `GunArm` (fire), and **three `CDBody` behavior sets** (`ActiveBody` / `CapturedBody` / `RescuedBody`) that sleep and wake on signals to produce the capture-to-rescue-to-wingman loop, with no code.
4. Back in the game scene, expand **`Stages/`** to see five `Level#Stage` (`CDStage`) nodes holding all the per-level content. They sleep and wake on signals driven by `StageManager` rules and `SignalManager` sequences: only one level runs at a time even though all five are present.

The big idea:

- **Composition over inheritance**: `CDEntity` is a blank physics shell; behavior comes entirely from attached components.
- **Signals, not calls**: components never call methods on each other. They emit on an entity bus or a game bus; data flows through blackboards.
- **A deterministic priority cascade**: every frame runs `REGISTRY → INPUT → BRAINS → LEGS → ENTITY → COLLISION → ARMS → GUTS → FACES → VOICES → STAGE → MANAGER → UPDATE`, so intent is generated before it's consumed and collisions resolve before reactions fire.

The payoff: most "design changes" are inspector edits to data resources (triggers, selectors, curves, formations, scoring rules), not code.

Where everything lives:

    godot/scripts/   core, the 191 components (brains, legs, arms, guts, faces,
                     voices, cards, directors, managers, goals, marks,
                     projectors, speakers, trapdoors), effects
    godot/scenes/    scene assemblies
    godot/entities/  entity prefabs
    godot/games/     game scene roots
    godot/shaders/   CRT + persistence shaders

| Document | What it's for |
|:---|:---|
| **[docs/usage.md](docs/usage.md)** | *Why & how*: the deep architecture guide (buses, priority cascade, component collaboration, worked example) |
| **[docs/instructions.md](docs/instructions.md)** | *Rules*: AI editing guardrails, the write-before-emit contract, code-comment convention |
| **[docs/project-status.md](docs/project-status.md)** | *Catalogue*: what exists right now (every component, grouped) |
| **[docs/planning/](docs/planning/)** | *History*: the V2 phase plans, how the architecture was built |
| **[docs/current_plan.md](docs/current_plan.md)** | *Now*: active work + roadmap |

## Credits

- **Engine**: [Godot Engine](https://godotengine.org) (GDScript)
- **Audio**: 90% procedural synthesis at runtime, with .ogg files for background music; sound effects are generated in real time via `AudioStreamGenerator`.
- **Visuals**: the custom CRT shader suite (barrel warp, chromatic aberration, bloom, vignette, hum bar) plus vector monitor mode with phosphor persistence.
- **Fonts**: [Kenney](https://kenney.nl) retro pixel fonts, used under the terms in `LICENSE.ASSETS`.
- **AI toolchain**: Nemotron 3 (architectural planning and design), GLM 4.7 Flash (code edits and incremental changes), DeepSeek V4 Flash (major implementation tasks and refactorings).

Music:

- **El Manisero**, Moisés Simons (1928), public domain; arrangement by Corey Dunaway.
- **Son de la Loma**, Miguel Matamoros (1922), public domain; arrangement by Corey Dunaway.
- **Hunted by Machines**, [Karl Casey](https://www.youtube.com/@WhiteBatAudio) @ [White Bat Audio](https://whitebataudio.com/), licensed CC-BY 4.0.
- **The Devil's Eyes**, [Karl Casey](https://www.youtube.com/@WhiteBatAudio) @ [White Bat Audio](https://whitebataudio.com/), licensed CC-BY 4.0.
- The public-domain arrangements are rendered with [RoyTheRailfanner's 8-Bit NES Soundfont](https://musical-artifacts.com/artifacts/8369), licensed CC-BY 3.0.

## Licenses

All code is GPL-3.0-or-later.  All creative work made by LCG is CC-BY-SA-4.0.
