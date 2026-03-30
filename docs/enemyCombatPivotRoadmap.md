# Enemy Combat Pivot Roadmap

## Purpose

This document turns the product direction in `docs/pivot.md` into a concrete production plan.

Scope of this roadmap:

- replace abstract score targets with enemy HP
- keep the current short route for now
- add enemy identity through passives / intents
- preserve as much of the current runtime as possible

Out of scope for this phase:

- branching floor map
- player HP / defense / healing loop
- full meta progression rewrite

## Product Goal

After this phase, Broken Odds should already feel less like a score prototype and more like a crooked casino crawl.

The player should be able to say:

- "I killed a shielded pit boss"
- "that dealer kept healing when I repeated lines"
- "I pushed overkill for a better payout"

not only:

- "I beat a target number"

## Keep / Replace

### Keep

- roll / hold loop
- chips and Mult scoring
- score categories as line identities
- sheet surgery
- charms, blessings, curses, VIP, shops, House Deals
- reserve and bag systems
- retrigger / burnout / chaining infrastructure
- current room-route shell for now

### Replace

- `round_target` as abstract number
- "beat target" wording
- special-rule presentation as generic math rules

### Reinterpret

- score result -> damage packet
- target reached -> enemy defeated
- continue after target -> push overkill
- boss rule -> enemy trait / boss passive

## Phase 1 Deliverable

The first shipped pivot slice should do only this:

1. Each combat room has an enemy.
2. Enemy HP replaces the visible score target.
3. Scoring a line deals damage equal to the line score.
4. The current route structure stays intact.
5. Current boss rules become enemy passives.
6. `Bank / Continue` becomes `safe payout / overkill`.

This is the minimum slice that changes the game's identity without exploding scope.

## New Runtime Model

## Enemy Record

Add a first data file for enemies, for example:

- `data/game/enemies.json`

Each enemy should support:

- `id`
- `label_key`
- `description_key`
- `family`
- `hp_curve` or `hp_base` + `hp_step`
- `rarity` or encounter tier
- `passive_effects`
- `intent_text_key`
- `reward_modifiers`
- `art_key` later

Suggested first fields:

```json
{
  "id": "pit_brute",
  "label_key": "enemy.pit_brute.label",
  "description_key": "enemy.pit_brute.description",
  "family": "brute",
  "tier": "normal",
  "hp_multiplier": 1.0,
  "passive_effects": [
    {
      "effect_kind": "armor_per_score",
      "value": 12
    }
  ]
}
```

## RunState Changes

`RunState` should gain:

- `current_enemy`
- `enemy_hp_max`
- `enemy_hp_current`
- `enemy_armor` if needed
- `enemy_intent_state` if needed later
- `overkill_damage`

The current `round_target` field can remain temporarily as compatibility plumbing, but the player-facing layer should switch to enemy HP.

Recommended approach:

- keep `round_target` internally for one migration pass if useful
- alias it into enemy HP until the code is cleaned up
- then remove the old naming gradually

## Damage Resolution

Current:

- score is added to `round_score`
- if `round_score >= round_target`, the round is beat

New:

- score still contributes to a room-total counter if useful for logs
- but it also subtracts from `enemy_hp_current`
- if damage exceeds remaining HP, the overflow becomes `overkill_damage`

Recommended formula:

- `damage = score`
- `enemy_hp_current = max(0, enemy_hp_current - damage_after_enemy_rules)`
- `overkill_damage = max(0, damage_after_enemy_rules - previous_enemy_hp)`

## Enemy Rules V1

Do not build a giant status system first.

Start with simple room-side rule hooks:

- flat damage reduction per score
- heal after repeated line use
- tax gold on long fights
- lose player Mult under some conditions
- anti-chaining penalty
- anti-repeat penalty

These can mostly reuse:

- `conditional_rules`
- `effect_kind`
- current special-rule plumbing

## UI Refactor V1

## Round HUD

Replace:

- `Cible`

with:

- enemy name
- enemy HP current / max

The progress bar becomes:

- enemy HP bar or damage progress bar

Recommended visible elements:

- enemy name
- enemy passive / intent
- HP bar
- overkill preview once lethal is reached

## Score Feedback

The existing popup can stay mostly intact, but the result text should shift from:

- `+93`

to:

- `93 dégâts`

or equivalent.

It should still show:

- chips
- Mult
- source breakdown

because that system remains valuable.

## Cash-Out Screen

Current language:

- bank now / continue

New language:

- `Take the payout`
- `Push overkill`

The tooltip should explain:

- what you secure now
- what extra overkill can still yield

## Route / Hub

Do not replace the route system yet.

Just re-theme room cards:

- room title
- enemy name
- enemy family or warning tag
- HP to beat

Boss rooms:

- boss name
- boss trait

## Economy and Reward Changes

## Safe Payout

After killing the enemy, the player can still stop immediately and secure:

- base gold
- efficiency reward
- VIP gained so far

## Overkill

Continuing after lethal should no longer feel abstract.

V1 overkill rewards can be:

- existing VIP conversion
- existing gold reward preview
- maybe one enemy-family-specific modifier later

Do not overbuild this part in the first pass.

The first goal is:

- make overkill thematic
- not redesign the whole economy at once

## Enemy Families For The First Pass

Implement a small family set first.

Recommended set:

### 1. Brute

- mostly plain HP
- low complexity
- onboarding enemy type

### 2. Shielded Dealer

- absorbs some damage from every score
- teaches anti-armor play

### 3. Leech

- heals if you repeat the same line
- teaches variety and sheet management

### 4. Tax Collector

- punishes long fights with economy pressure

### 5. Chaining Boss

- explicitly attacks carry-over / post-kill chaining

### 6. Anti-Rig Boss

- hates modified dice, reserve, or repeated line usage

## Existing Boss Rules To Reinterpret

Examples:

- `Closed Register`
  becomes an enemy that forbids safe payout until its passive is broken or until the whole sheet is used
- `Short Stack`
  becomes a boss that shortens every attempt
- `Loaded Ledger`
  becomes a boss that burns an extra line on miss
- `Cold Table` / `Cut Wire`
  already fit enemy anti-chaining identity

## Technical Migration Plan

## Step 1

Add enemy data and enemy snapshot support.

Files likely touched:

- `data/game/enemies.json`
- `scripts/core/run_state.gd`
- `scripts/autoload/app_state.gd`

## Step 2

Switch HUD and logs from target language to enemy language.

Files likely touched:

- `scripts/ui/views/run_overview_view.gd`
- `scripts/ui/views/round_feed_view.gd`
- `scripts/ui/widgets/score_fx_overlay.gd`
- localization files

## Step 3

Replace round-clear logic with enemy-death logic.

Key runtime points:

- scoring application
- reward preview
- bank / continue
- room-end transitions

## Step 4

Move boss-rule surfacing to enemy passive surfacing.

This should mostly be a presentation refactor first, not a full rule rewrite.

## Step 5

Add first enemy families and verify pacing.

## Save Compatibility Strategy

Do not break active saves casually.

Recommended migration:

- if old save has `round_target` and no enemy record:
  - generate a compatibility enemy for the room
  - set enemy HP from existing target / score state

This lets current saves resume during the transition.

## What Not To Do In This Phase

Do not:

- add player HP
- add block / shield / heal for the player
- replace the route with a full map
- retune every content piece around the new combat immediately
- rewrite the entire shop / VIP layer

This phase should change identity, not explode scope.

## Risks

### Risk 1: Cosmetic Rename Only

If this phase only renames `target` to `HP`, it will not be enough.

Mitigation:

- enemy names
- enemy passives
- enemy-family logic
- overkill framing

### Risk 2: Too Much New Combat Logic

If we add player HP now, the scope jumps too hard.

Mitigation:

- keep the current loss condition for phase 1

### Risk 3: Old Content Stops Making Sense

Some charms or bosses may still read like pure score toys.

Mitigation:

- phase 1 only needs reinterpretation where player-facing meaning changes
- deeper retune comes after the combat pivot lands

## Success Criteria

This phase is successful when:

- rooms feel like enemies, not score gates
- bosses feel like opponents, not only restrictions
- overkill is understandable and desirable
- the current route is still playable without a floor map
- existing scoring depth survives the pivot

## Immediate Follow-Up After This Phase

If phase 1 works, the next roadmap should be:

- `branching floor map on top of enemy combat`

That second roadmap should cover:

- node types
- path choice
- enemy-family routing
- elites / bosses
- surgery / broker / VIP node placement
