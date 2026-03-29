# Broken Odds TODO

## Working Rule

- Before starting any new design, implementation, or refactor step, reread `docs/RULEBOOK_TEMPLATE.md` and `docs/broken_odds_DA.md`.
- Treat the rulebook template as the product and gameplay source of truth.
- Treat `broken_odds_DA.md` as the visual direction source of truth unless we explicitly replace part of it.
- Treat `docs/todo.md` as the canonical tracker for progress, decisions, and remaining work.
- Treat local save files under `user://` as the persistence source of truth; Steam Cloud should later sync those same files instead of replacing the local save model.
- Before adding player-facing text, decide where its localization keys live and add English and French entries immediately.

## Code Structure Rules

- Keep one primary responsibility per script whenever possible.
- `scripts/core/run_state.gd` should stay a round-flow orchestrator, not become the home for bag logic, shop logic, relic logic, events, and curses all at once.
- Detailed gameplay systems should live in dedicated scripts under `scripts/core/` such as bag, shop, relic, event, and curse modules.
- `scripts/autoload/app_state.gd` may orchestrate input, logs, and snapshots, but business rules should stay in core systems.
- UI scene scripts should bind and present state; if a screen starts owning too much formatting, rendering, and interaction logic, split it into subviews or sub-scenes.
- Different room contexts should be allowed to use different layouts. Avoid reusing one dashboard-style column template for menu, hub, round, and interstitial screens.
- If a script grows past roughly 300 lines or starts mixing 3 or more concerns, refactor before adding another feature on top.
- Avoid coupling gameplay rules to display strings. Logic should use stable ids, not English labels.

## Localization Rules

- English and French are the starting locales for the project.
- Localization files are split by locale and by theme under `data/i18n/<locale>/`.
- All new player-facing content should have a stable translation key and English/French entries at creation time.
- Data-driven content should prefer `label_key` and `description_key` plus stable ids, not language-specific labels as the source of truth.
- Static UI text, logs, shop text, event text, and reward text should move through the localization layer instead of being hardcoded in scripts.
- Translation keys should be namespaced by domain, for example `category.*`, `special_die.*`, `relic.*`, `event.*`, `ui.*`, `log.*`.
- Business logic must never branch on translated strings.
- When a translation is missing, English fallback is acceptable for the prototype, but the missing key should be added before the feature is considered done.

## Understanding of the Rulebook

The target game is a score-based roguelite, not a combat game.

Core loop expected by the rulebook:

1. Start a run.
2. Play a round with a score target to beat.
3. Fill up to 6 score categories, each usable once in that round.
4. Stop early once the target is reached if that is strategically better.
5. Gain rewards based on efficiency.
6. Visit a shop or event.
7. Repeat with a higher score target until failure.

Important design consequences:

- the player builds around one or two preferred categories
- the sheet can be modified by relics and effects
- special dice, events, and curses create replayability
- the main tension is score scaling, not enemy HP

## DA Context

Key direction from `docs/broken_odds_DA.md`:

- dark casino atmosphere
- broken-probability / mathematical mood
- minimal, readable UI
- subtle glow and glitch effects
- large numbers and strong score presentation
- palette centered on deep black, dark gray, neon violet, casino gold, and danger red

## Current Prototype State

What already exists in the repository:

- Godot 4 project boots correctly
- local launcher: `godot.cmd`
- score-target round loop with increasing targets
- 6 MVP score categories in `data/game/score_categories.json`
- one-use-per-round category locking
- early-stop flow with `bank` versus `continue`
- efficiency gold rewards based on unused categories
- centralized Broken Odds theme tokens in `data/design/theme_tokens.json`
- token-driven visual helpers in `scripts/autoload/design_system.gd`
- first Broken Odds visual pass on the main screen
- run-level dice-builder model: 7 dice in the bag, 5 active dice drawn per round
- between-round shop with special-die offers, relic offers, and standard-die purge
- starter special-dice pool with active-die score bonuses
- starter relic pool with permanent category-specialization bonuses
- explicit face-based dice model: each die now stores 6 faces and rolls resolve from those faces
- starter special dice can already carry non-standard face distributions
- runtime APIs exist for future die-face edits such as shifting a face value, setting a face value, or rewriting a full die
- `scripts/core/run_state.gd` is split around dedicated bag, relic, shop, and event core scripts
- current UI is split into dedicated views for header, run overview, dice, actions, round feed, event, shop, relics, bag, and categories
- content localization lives in `data/i18n/en/*.json` and `data/i18n/fr/*.json`, split by theme (`common`, `content`, `ui`, `log`)
- the current content, static UI copy, and run-log text are localized through stable keys
- first lightweight event flow exists: the Crooked Workbench offers player-facing die-face edits, then hands off to the shop
- current event cadence is data-driven through `run_blueprint.json` and fires on round 1, then every 2 cleared rounds after that
- local persistence now exists through `user://profile.save.json` and `user://run.save.json`, with profile stats and unlocked content separated from the active run save
- active runs now auto-save locally and resume on boot when a valid run save exists
- progression stats now evaluate stat-based unlock conditions for relics and special dice
- in-game debug tools now exist to reset the profile, force unlock stats, save immediately, and inspect the local save paths
- persistent settings now exist through `user://settings.cfg`, with an in-game EN/FR/system language switch and hot UI refresh
- the settings menu now also exposes persistent windowed / maximized / fullscreen display modes
- a first curse system now exists, with a localized curse pool, persistent curse ownership, and negative run modifiers on target, rolls, and rewards
- the game now boots to a front menu with a clear start-run / resume-run entry point instead of dropping directly into the run UI
- the run screen now has a more game-like HUD: clear round objective, phase/next-step guidance, visual dice faces, a cleaner score sheet, and contextual side panels instead of always-on text dumps
- between-room navigation now runs through a room hub: only one room is visited at a time, and the player returns to the hub to choose the next room in the sequence
- the current prototype now launches in fullscreen, uses compact layouts first, and falls back to scroll on run screens when the viewport is too tight
- the room hub now shows a clearer upcoming route, including explicit curse rooms when the house is about to add a penalty
- score resolution now distinguishes base score, additive bonuses, and multiplicative bonuses instead of using flat bonuses only
- standard-die purge is now player-targeted and only allows untouched standards; modified standards are protected
- the main menu, hub, round HUD, dice, actions, shop, event, and side panels now share a stronger Broken Odds visual pass with richer card hierarchy, a clearer route list, and shorter player-facing guidance copy
- interactive room, shop, and event cards now have lightweight hover/lift motion plus simple glyph-based visual identities instead of relying only on text labels
- room transitions, shop purchases, high-score gains, and curse reveals now have dedicated visual feedback through overlay flashes, pulses, reveals, and richer glyphs
- the run screen now has ambient table motion plus center-screen score popups and round-result banners, so scoring, target breaks, round clears, and busts read more like game events than state changes
- the score-modifier pipeline now supports conditional content rules keyed off reserve count and modified dice in the pool
- the content pool now includes 4 events, 12 relics, and 10 special dice, including first reserve-driven and thinning-driven content
- the economy pass now sets 1 starting gold, flatter efficiency rewards with mild round scaling, 2 relic offers per shop, targeted purge at 5 gold, and a steeper late-round target curve
- the run UI now uses distinct layout families: a full-width hub scene for route selection and a separate table layout for active rooms
- the hub must always expose an explicit entry action for the next available room; room progression should never depend only on seeing the lower route cards
- event flows must never dead-end on an empty stage; if a choice becomes invalid or produces no visible targets, the player needs a safe back step or automatic recovery

What is still missing compared with the rulebook:

- broader event pool with stronger tradeoffs and rarer outcomes
- clearer act / ante structure so the run cadence reads as intentional game progression instead of a flat repeating corridor
- deeper relic effects such as category replacement, duplication, or sheet reshaping
- a permanent-item capacity rule so the run cannot stack relics forever; target direction is a 7-slot cap with replace-on-acquire once full
- a cleaner player-facing name for `relics`; current preferred candidate is `charms`, with talismans or another casino-flavored term as fallback
- content generation pipeline from docs to runtime data
- extension of the design system to more custom event, curse, and reward screens
- richer preview and selective-thinning effects beyond the first reserve/redraw and purge content
- Steam Cloud mapping once the local save format is stable

## Done

- [x] Confirm Godot is installed locally via `winget`
- [x] Add a repo-local Godot launcher with `godot.cmd`
- [x] Fix GDScript typing errors so headless startup works on Godot 4.6.1
- [x] Read `docs/RULEBOOK_TEMPLATE.md`
- [x] Read `docs/broken_odds_DA.md`
- [x] Identify the main product gap between current prototype and target design
- [x] Replace combat encounters with round score targets
- [x] Define round progression and target scaling rules
- [x] Reduce the sheet to the 6 base categories described in the rulebook
- [x] Enforce one category use per round
- [x] End the round when the target is reached or all 6 categories are spent
- [x] Add a player choice to stop early once the target is reached
- [x] Add efficiency rewards based on unused categories
- [x] Replace shard/combat rewards with round-end reward flow
- [x] Rework the UI to show target score, used categories, and early-stop state
- [x] Refactor `app_state.gd` from combat orchestration to round orchestration
- [x] Refactor `run_state.gd` to track round categories, target score, and reward state
- [x] Update `score_engine.gd` for the MVP sheet
- [x] Centralize Broken Odds visual tokens in `data/design/theme_tokens.json`
- [x] Expand `scripts/autoload/design_system.gd` into a token-driven component styling layer
- [x] Apply a first UI visual pass aligned with `docs/broken_odds_DA.md`
- [x] Rename the visible project name to Broken Odds
- [x] Decide the run-level dice model: start with a 7-die run pool and draw 5 active dice per round
- [x] Implement the runtime support for the 7-die pool and 5 active drawn dice
- [x] Decide that special dice enter the run pool and can also be removed or swapped by shops and events
- [x] Implement a basic between-round shop
- [x] Implement a first special-dice system
- [x] Implement a first relic system focused on category specialization
- [x] Refactor dice so every die stores explicit faces and roll resolution uses those faces
- [x] Expose bag inspection and future face-mutation APIs in the runtime and UI
- [x] Split run-level gameplay state into dedicated core scripts for bag, relic, shop, and event concerns
- [x] Move localization to separate EN/FR files by theme and localize the current static UI copy and run-log text
- [x] Split `scripts/ui/main_screen.gd` into smaller dedicated view scripts
- [x] Add a first player-facing die-face editing choice
- [x] Add a lightweight event system
- [x] Add local user:// persistence for profile progression and active-run resume
- [x] Split persistent progression from active-run save data
- [x] Add first stat-based unlock conditions for relics and special dice
- [x] Add an in-game debug panel for local save and unlock testing
- [x] Add persistent settings storage in `user://settings.cfg`
- [x] Add an options-level language switch with EN/FR/system and hot refresh across the current UI
- [x] Add a persistent display-mode setting with windowed / maximized / fullscreen options
- [x] Add a first curse or negative modifier system
- [x] Add a proper front menu and start-run flow so the game boots into a clear game-like entry screen
- [x] Rework the run HUD so it reads like a game screen instead of a debug dashboard
- [x] Replace the mixed event/shop/round screen flow with a room hub and one active room at a time
- [x] Make the prototype launch fullscreen and keep the run UI reachable when the layout is taller than the screen
- [x] Make standard-die purge player-targeted and protect modified standards from blind purge
- [x] Make curse gain explicit through a dedicated room in the inter-round route
- [x] Refactor score resolution to support additive bonuses and multiplicative bonuses separately
- [x] Apply a broader visual pass across the menu, hub, round HUD, dice presentation, and side panels so the prototype reads more like a game screen than a tool dashboard
- [x] Add ambient table motion and center-screen score / round-result feedback for major gameplay beats

## MVP Tasks

- [x] Add at least one more event with a real upside/downside tradeoff
- [ ] Expand relics toward score-sheet manipulation instead of pure flat bonuses
- [ ] Add a permanent-item slot cap, currently targeted at 7 relic slots, with explicit replace / keep-old choice when gaining or buying beyond the cap

## Balance and Content

- [x] Tune round targets so early rounds are readable and later rounds require scaling
- [ ] Balance the 6 base categories against each other
- [ ] Reframe round pacing around 3 standard rounds followed by a 4th special-rule round
- [ ] Keep the shop accessible after every cleared round, including before and after special pacing beats
- [ ] Make events rarer and tie them to the post-special-room cadence instead of a generic repeating interval
- [x] Define a small starter pool of relics
- [x] Define a small starter pool of special dice
- [x] Define a first set of face-edit operations through content: +1 to a face and set a face to 6
- [x] Decide that the first face edits land through events
- [x] Define a small starter pool of events
- [ ] Expand face edits to multi-face rewrites, swaps, and downside-bearing mutations
- [x] Define a small starter pool of curses
- [x] Define shop prices and reward values
- [ ] Define the next bag effects beyond the current hooks, such as preview, selective thinning, and stronger reserve manipulation
- [ ] Decide how far relics should go into sheet manipulation in MVP versus post-MVP
- [ ] Add blessing and curse content that interacts with permanent-item slots, replacement pressure, overflow, or temporarily broken/blocked slots
- [ ] Decide whether slot-cap rules apply only to relics or later to other persistent run assets as well

## Technical Follow-Up

- [ ] Decide the source-of-truth format for business rules in `docs/`
- [ ] Decide which runtime JSON files should be generated from the rulebook
- [ ] Map `profile.save.json` and `run.save.json` into Steam Cloud once the local format is stable
- [ ] Add developer-facing validation around save migration and corrupted-save recovery
- [ ] Extend the design system to richer event, curse, and reward screens as they land
- [ ] Add tests for category usage, round win/loss, early stop, reward calculation, shop purchase flow, and event handoff
- [ ] Add tests for dice ownership, dice replacement, draw order, explicit face rolls, relic bonuses, and future reserve interaction rules
- [ ] Add tests for die-face mutation APIs and player-choice event flows
- [ ] Add tests or validation for localization key coverage on content data
- [ ] Remove or repurpose the old encounter data flow once the replacement content path is settled
- [ ] Expose route cadence metadata to the UI so ante / special-room presentation does not rely on hardcoded text in view scripts
- [ ] Introduce runtime support for special-rule rounds once the first concrete special-room ruleset is locked

## Later, Not MVP

- [ ] Elite rounds
- [ ] Boss rounds
- [ ] Branching run choices
- [ ] Larger relic pool
- [ ] More category variants and replacements
- [ ] Full event production pass after the cadence and special-room structure are locked
- [ ] Richer narrative event text
- [ ] Horizontal unlock pool for relics and special dice

## Work Log

- 2026-03-26: Confirmed Godot installation and version.
- 2026-03-28: Added a first real content pack with 4 events, 12 relics, 10 special dice, plus conditional scoring rules for reserve and modified-die synergies.
- 2026-03-28: Tuned the first economy pass with updated round targets, scaled round rewards, new shop offer counts, and re-tiered relic/die prices.
- 2026-03-28: Split the run presentation into a dedicated hub scene layout and a separate active-room layout to get away from the one-template dashboard look.
- 2026-03-26: Added `godot.cmd` so the repo can launch Godot without relying on global `PATH`.
- 2026-03-26: Fixed script compilation issues blocking project startup on Godot 4.6.1.
- 2026-03-28: Added ambient table motion and center-screen feedback for scored categories, target breaks, round clears, and busted runs.
- 2026-03-26: Read the rulebook template and mapped the current prototype gap.
- 2026-03-26: Added a standing reminder to reread the rulebook template before future work.
- 2026-03-26: Replaced the encounter combat loop with score-target rounds, one-use categories, banking, and efficiency rewards.
- 2026-03-26: Read `docs/broken_odds_DA.md` and added it to the required project context. Renamed the tracked game name to Broken Odds.
- 2026-03-26: Centralized Broken Odds design tokens, expanded the design system, and applied the first visual pass to the main screen.
- 2026-03-26: Chosen direction: each run starts with a 7-die pool, each round draws 5 active dice, and shops/events can add, remove, or swap dice in that pool.
- 2026-03-26: Implemented the 7-die pool and 5-active-per-round runtime model and exposed it in the UI.
- 2026-03-26: Added a basic between-round shop with special-die purchases and standard-die purge.
- 2026-03-26: Added a starter special-dice catalog and applied active-die score bonuses to category scoring.
- 2026-03-26: Added a starter relic catalog, relic shop offers, permanent relic score bonuses, and relic tracking in the UI.
- 2026-03-26: Refactored dice to explicit per-die face arrays, switched roll resolution to use those faces, and exposed full bag inspection in the UI.
- 2026-03-26: Split run-state responsibilities into dedicated bag, relic, and shop core scripts.
- 2026-03-26: Split `scripts/ui/main_screen.gd` into dedicated view scripts so the main screen now acts as a UI orchestrator instead of a monolithic panel script.
- 2026-03-26: Finalized the first localization pass with `data/i18n/en/*.json` and `data/i18n/fr/*.json`, split by theme, and moved current UI copy plus run-log text onto translation keys.
- 2026-03-26: Added the first lightweight event system with localized content, a dedicated event panel, and player-facing die-face edits that resolve before the shop.
- 2026-03-26: Verified the current project state with `./godot.cmd --headless --path . --quit`.

- 2026-03-26: Read Clover Pit Charms and Balatro Jokers, then expanded `docs/relicAndDiceIdeas.md` into a larger content backlog with families, design patterns, and v1.0 target counts.
- 2026-03-27: Added local user:// saves for profile progression and active-run resume, plus first stat-based unlock conditions for relics and special dice.
- 2026-03-27: Added an in-game debug panel for local profile/run save testing, including reset, unlock, stat-grant, and manual save helpers.
- 2026-03-27: Added persistent settings in `user://settings.cfg`, plus an in-game EN/FR/system language switch with hot UI refresh.
- 2026-03-27: Added persistent display-mode settings with windowed, maximized, and fullscreen options, applied immediately from the settings panel and saved to `user://settings.cfg`.
- 2026-03-27: Added the first curse system with localized curse content, persistent curse ownership, cadence in `run_blueprint.json`, and save-compatible restore for older runs.
- 2026-03-27: Replaced the direct boot-into-run flow with a front menu, added start/resume actions, and moved the player-facing settings entry out of the run screen.
- 2026-03-27: Reworked the run HUD around a clearer objective sidebar, phase guidance, visual dice faces, a score-sheet presentation, reserve-focused bag info, and contextual panels that hide when inactive.
- 2026-03-27: Added a between-room hub flow so rounds, events, and the market are entered one at a time from a clickable route instead of being displayed together on the same screen.
- 2026-03-27: Switched the prototype to launch fullscreen and wrapped the run layout in a vertical scroll container so bottom actions are no longer cut off on shorter viewports.
- 2026-03-28: Reworked the main screens toward compact layouts first, but kept scroll fallback on run screens because forcing a no-scroll scale-to-fit layout made the prototype less stable and harder to play.
- 2026-03-28: Added an explicit next-room CTA in the round overview and compacted the hub route into a grid so run progression remains accessible even when the full route stack would be visually tight.
- 2026-03-28: Added event-stage fail-safes plus an explicit back step in the event UI so die/face events can no longer strand the player on an empty screen.
- 2026-03-29: Locked the next pacing direction in the tracker: shop after every cleared round, a 3-round cadence into a 4th special-rule room, rarer events tied to the post-special beat, and a Balatro-leaning visual pass on room presentation.
- 2026-03-29: Added a new product constraint to the tracker: permanent run items should likely cap at 7 slots, overflow acquisitions should force a replacement choice, `charms` is the current preferred player-facing rename for `relics`, and future blessings/curses can push on slot pressure.
- 2026-03-27: Reworked standard-die purge into a player-targeted shop action, and protected modified standard dice from purge so only untouched standards are eligible.
- 2026-03-27: Added an explicit curse room to the route, reworked the hub cards into a clearer upcoming-room presentation, and made inter-round steps more visible before entering them.
- 2026-03-27: Refactored scoring into base score, additive bonuses, and multiplicative bonuses, then updated starter dice and relic content to use real multipliers.
- 2026-03-27: Applied a broader Broken Odds visual pass to the menu, hub, run HUD, dice cards, actions, shop, relic, curse, and bag panels, while also shortening several UI strings to reduce dashboard-like text density.
- 2026-03-27: Reworked the shop and event screens into clearer game-like offer/choice cards with contextual action verbs instead of large multiline text buttons.
- 2026-03-27: Added reusable hover/lift UI motion and simple glyph widgets so rooms, offers, curses, relics, and event choices read faster and feel less like plain text panels.
- 2026-03-27: Added room-entry transition flashes, shop purchase feedback, big-score pulse feedback, curse reveal animation, and richer in-code glyph illustration for the most visible room and reward types.

