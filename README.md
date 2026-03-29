# Broken Odds

Godot 4 prototype for a score-based dice roguelite, structured so Codex can extend it quickly.

## Included

- minimal Godot 4 project
- playable score-target round loop with a 7-die bag and 5 active drawn dice
- explicit face-based dice model with per-die face distributions
- scoring engine for the 6 MVP score categories
- between-round shop with starter special-die offers, relic offers, and bag thinning
- starter relic and special-dice data driving build bonuses and non-standard dice faces
- run gameplay split into dedicated core scripts for bag, relic, and shop concerns
- English/French localization split by theme in `data/i18n/en/` and `data/i18n/fr/`, covering content, UI, and run logs
- full bag inspection in the main UI for active and reserve dice
- data-driven round targets, score categories, and visual tokens
- Broken Odds visual theme pass on the main screen
- music director ready to receive tracks later

## Recommended next step

Add the first player-facing reward or event that lets the player mutate die faces, then localize the static UI and log copy.

## Useful folders

- `data/game/`
- `data/i18n/`
- `data/audio/`
- `data/design/`
- `docs/ARCHITECTURE.md`
- `docs/RULEBOOK_TEMPLATE.md`
- `docs/broken_odds_DA.md`
- `docs/todo.md`

## Local launch

Use `./godot.cmd` from the repository root. The script resolves the Godot install from `winget` and does not depend on `godot` being in your `PATH`.

Examples:

- `./godot.cmd`
- `./godot.cmd --editor`
- `./godot.cmd --headless --path . --quit`

