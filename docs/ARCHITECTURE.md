# Broken Odds Architecture

This bootstrap provides a Godot 4 GDScript foundation meant to be driven by external content rather than hardcoded UI rules.

## Goals

- keep gameplay logic out of scenes
- keep editable runtime data in `data/`
- keep visual direction and music logic behind dedicated services
- make room for a future Markdown rulebook without coupling the runtime to free-form text

## Structure

- `project.godot`: project config and autoloads
- `scenes/main/main.tscn`: entry scene
- `scripts/autoload/content_registry.gd`: loads JSON runtime content
- `scripts/autoload/design_system.gd`: owns visual tokens and builds the theme
- `scripts/autoload/audio_director.gd`: exposes a simple music-state API
- `scripts/autoload/app_state.gd`: orchestrates run flow and feeds the UI
- `scripts/core/score_engine.gd`: pure score-sheet scoring logic
- `scripts/core/run_state.gd`: mutable run state
- `data/game/*.json`: run blueprint, categories, encounters
- `data/audio/music_states.json`: music state definitions
- `data/design/theme_tokens.json`: palette, font sizes, spacing

## What is still provisional

- combat is intentionally simple: score category -> damage -> retaliation
- categories are reusable between turns
- there is no map, meta-progression, reward screen, or build system yet
- there are no real audio assets yet

## Recommended Markdown pipeline

Do not parse arbitrary Markdown directly in the runtime. A cleaner path is:

1. write the design source in `docs/`
2. keep a stable semi-structured format
3. generate runtime JSON into `data/`

That keeps the source readable for you and easy to update with Codex, while the game stays deterministic and simple at runtime.
