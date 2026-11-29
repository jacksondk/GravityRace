# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Gravity Race: a 2D Gravity Force-style game in Godot 4.6 using GDScript (see `AGENT.md`). There is no build system, linter or test suite. Open the project in the Godot editor (`project.godot`) and run it with F5. The main scene is `UIScenes/start.tscn`. `export_presets.cfg` holds the export settings.

## Architecture

**Scene flow:** `start.tscn` (level select, player name, high-score table) → `Levels/LevelN.tscn` → `UIScenes/score.tscn` (name/score entry) → back to start. All scene changes go through the `Fade` autoload (`Fade.change_scene_to_file`).

**Autoloads** (`Singletons/`, registered in `project.godot`):
- `GlobalState`: remembers the currently selected level index (0-based) between scenes.
- `Highscore`: persists the player name (`user://user.txt`) and per-level scores (`user://hiscores<level>.data`, encrypted with a fixed password). Each score is `[time_ms, name, timestamp]`, and lower is better. Only the top 10 are kept. `BaseLevel.record_score()` stores a *pending* score here, and the score scene then commits it. F12 on the start screen clears all scores.
- `Fade`: scene transitions.

**Levels:** every level scene has a script that extends `Scripts/BaseLevel.gd` and calls `super(<level number>)` in `_init`. `BaseLevel` owns the physics parameters (`drag`, `gravity`, `thrust`, `rotate_speed`, exported so each level can override them) and `get_start_properties()` (fuel and life). It also handles the restart and exit input and the score hand-off. A level scene must contain these nodes by name, because the scripts look them up with `get_node`:
- `Rocket`
- `Goal`
- `CanvasLayer/GUI`
- optionally `Powerups`
- a tilemap for the walls

Level numbers are 1-based in `Highscore` and `BaseLevel`, but 0-based in `GlobalState` and the level list in `start.gd`. Adding a level means updating `setup_levels()` and the `match` in `start.gd`.

**Rocket** (`Scripts/Rocket.gd`, `Rocket.tscn`, `CharacterBody2D`): it does its own physics in `_process` instead of using Godot's built-in physics. It accumulates a `speed` vector from the level's gravity, thrust and drag, then calls `move_and_collide`. Collisions with nodes under `Powerups` apply the powerup. Other collisions deal damage proportional to impact speed and bounce. Thrust comes from `ui_up` or the Xbox right trigger (axis 5). The run only starts on the first input. When the `Goal` area reports the rocket stayed inside long enough, `finish()` builds the score dictionary. The score is currently just elapsed milliseconds.

**Turrets** (`Levels/Turret.tscn`, `Scripts/Turret.gd`) can be dropped into any level as a direct child of the level node. A turret tracks and shoots the node named `Rocket` while it has line of sight. Its `Bullet`s call `damage(amount)` on whatever they hit, and `BaseLevel.new_rocket()` clears them. The rocket shoots with `ui_select` (space); its friendly bullets call `destroy()` on turrets, which then show a wreck sprite and never fire again until `reset()`.

All levels are laid out in the editor (Level 3 was converted from a procedural maze to a baked tilemap).

Input uses Godot's built-in `ui_*` actions; there are no custom input actions in `project.godot`.
