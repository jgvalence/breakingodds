# Broken Odds Pivot Plan

## Purpose

This document captures the product pivot discussed after the current score-target prototype started feeling too close to "Balatro with fewer choices".

The goal is not to throw away every system already built.

The goal is to move Broken Odds toward a stronger identity:

- crooked casino dungeon
- enemy rooms instead of abstract score gates
- dice, sheet surgery, reserve, and house deals as the real pillars

This document should be treated as the new direction note before more large balance or content work is done on the current score-target model.

## Why Pivot

The current prototype has useful systems, but it still reads as:

- a score game first
- a Balatro-inspired build game second
- its own world only third

That creates 3 problems:

- `5d6` will never beat a 52-card game on raw combinatorial variety
- more score math alone will not create a distinct fantasy
- heavy tuning on the current target-score loop may become obsolete if the room structure changes soon after

The pivot should solve that by moving the fantasy from:

- "beat a number"

to:

- "beat something"

## New Core Fantasy

Broken Odds should feel like:

- a cursed casino crawl
- each room is an opponent, dealer, machine, pit boss, or house construct
- your sheet is not just a score sheet, it is your attack kit
- your dice bag is contraband
- your charms are suspicious objects, favors, and rigged tokens
- the House is an active opponent, not just a background theme

## Design Pillars

### 1. Table Combat

Rooms should be fights.

- each room has an enemy
- the enemy has HP instead of an abstract score target
- every scored line becomes a damage packet
- room rules become enemy intents, traits, armor, healing, tax, escalation, or retaliation

### 2. Rigged Dice Economy

The bag and reserve should matter as smuggling / rigging systems.

- the reserve is not baseline power
- it is unlocked and exploited by builds
- face edits, loaded dice, suspicious dice, and temporary dice should feel like cheating the table

### 3. Sheet Surgery As Build Identity

The sheet should be a contract you distort.

- duplicate lines
- replace lines
- premium lines
- temporary borrowed lines
- lines with upside and downside

The sheet should become one of the main places where runs feel different from one another.

### 4. The House As Opponent

Events, boss rules, and premium systems should all feel like parts of the same world.

- the House makes offers
- the House taxes
- the House rescues
- the House rigs
- the House punishes greed

This is where Broken Odds can become more itself and less "Balatro with dice".

## What We Keep

The pivot should preserve as much useful work as possible.

Keep:

- the dice roll / hold loop
- score categories as line identities
- chips and Mult as the score backbone
- retrigger, chaining, scaling, burnout, and charge systems
- the dice bag and reserve
- charms, blessings, curses, VIP, shops, and House Deals
- sheet slot replacement and duplication
- the current content pipeline and localization pipeline

In practice:

- current score output becomes damage output
- current category identity becomes attack identity
- current room rules become enemy rules

## What Changes

### Replace Score Targets With Enemy HP

Current:

- each room asks for a target number

New:

- each room has an enemy HP pool
- scoring a line deals damage equal to that line's score

### Replace "Special Round Rules" With Enemy Intent / Passives

Current:

- boss rooms have rules that mostly read like generic restrictions

New:

- each enemy has a visible passive or intent
- some are always on
- some trigger after your first score
- some trigger when you repeat a line
- some trigger once the enemy is nearly dead

### Reinterpret "Bank Or Continue"

Current:

- once the target is beaten, you can bank now or continue

New:

- once the enemy is effectively beaten, you can take the safe payout or push for overkill
- overkill should be the identity-preserving replacement for the old continue button

Overkill can feed:

- gold
- VIP
- next-fight buffs
- temporary room loot
- enemy-specific rewards

### Replace Fixed Cycle Rooms Later With A Floor Map

Current:

- 3 standard rooms, then a boss room, with fixed cadence

Later:

- a branching floor map more like Slay the Spire
- path choice becomes part of the run's identity

This should come after the combat pivot, not before it.

## Combat Model V1

This is the recommended first combat version.

### Enemy Side

- every combat room has one enemy
- enemy HP replaces target score
- enemy may have:
  - armor
  - regen
  - taxes
  - line punish
  - anti-repeat effects
  - face-specific hate
  - anti-chaining effects

### Player Side

Do not add player HP yet.

First loss condition should stay:

- if the player runs out of usable sheet lines before killing the enemy, the room is lost and the run ends

This keeps the pivot controlled.

It gives us:

- enemy identity
- combat language
- room tension

without forcing a full RPG rewrite immediately.

### Why No Player HP Yet

Adding player HP now would also require:

- enemy attack cadence
- defense / block / heal systems
- attrition balance across multiple rooms
- rest nodes or healing nodes
- much more UI and balance work

That can come later if the combat pivot works.

## Enemy Mechanics To Explore

Examples that fit the new identity:

- `Leech`: heals for a percentage of nonlethal damage taken
- `Pit Armor`: first X damage of each score is absorbed
- `Greed Tax`: if the fight lasts too long, lose gold
- `Mirror Clerk`: repeated use of the same line heals the enemy
- `Bad Beat`: if you miss, the enemy gains armor
- `Hot Table`: once bloodied, the enemy gains Mult pressure against your chaining
- `Collector`: punishes too many modified dice
- `Floor Judge`: punishes small faces or large faces

Bosses should feel like opponents, not only math modifiers.

## Floor Map Direction

Yes, a floor map is a good next identity move.

But it should be phase 2 of the pivot, not phase 1.

Reason:

- if combat is still abstract, a map only adds route choice on top of a still-not-distinct core
- once rooms are enemies, route choice becomes much more meaningful

Recommended node types for a first map:

- normal enemy
- elite enemy
- boss
- shop
- free event
- House Deal / back-room deal
- surgery room
- black-market / VIP room

Because player HP is not in scope yet, the first floor map does not need a classic campfire / heal node.

Instead it can offer build-shaping rooms:

- dice surgery
- sheet surgery
- charm room
- broker room

## Recommended Sequence

### Phase A: Freeze Wrong Work

Before more major content tuning:

- stop spending big effort on the current target-score economy as if it were final
- stop polishing the fixed 4-room route as if it were the long-term structure
- stop heavy balancing of room targets that may become HP soon after

Bug fixing and small quality improvements are still fine.

### Phase B: Combat Pivot On Current Route

Keep the current route temporarily.

Do this first:

- target becomes enemy HP
- score becomes damage
- boss rules become enemy passives
- current rooms get enemy labels and identities
- cash-out becomes overkill / safe payout language

This gives the game a new identity without rewriting the run map yet.

### Phase C: Enemy Families

Add clear families:

- shield enemy
- heal enemy
- greed-tax enemy
- anti-repeat enemy
- anti-chain enemy
- reserve-hate enemy
- modified-dice enemy

This is where the game starts to feel like a combat crawler rather than a score prototype.

### Phase D: Overkill Layer

Once enemy HP exists:

- define what pushing past lethal means
- make overkill a real decision
- hook chaining, retrigger, and surplus systems into that layer

This preserves the spirit of the old continue button in a more thematic way.

### Phase E: Floor Map

After combat feels right:

- replace the fixed cycle hub with a branching floor map
- let the player choose paths and enemy types
- make room choice part of build planning

### Phase F: Optional Player HP

Only after the earlier phases work:

- consider player HP, enemy attacks, defense, healing, and rest nodes

This should be treated as optional and late.

## What Becomes Obsolete Or Lower Priority

If the pivot is accepted, these items become lower priority or partially obsolete:

- heavy retuning of raw target-score curves
- extensive polish on the fixed 3-room-plus-boss flow as if it were final
- wording and UX built specifically around abstract score targets
- content whose only identity is "more Mult for a line" without enemy interaction

Not obsolete:

- the scoring engine
- retrigger
- chaining
- burnout
- sheet surgery
- charm cap pressure
- reserve systems
- VIP premium layer

These all still matter after the pivot.

## First Implementation Plan

The safest first production slice is:

1. keep the current route
2. rename target to enemy HP in runtime and UI
3. define a first enemy data record:
   - id
   - label
   - HP curve
   - passive / intent
   - rewards
4. reinterpret current boss rules as enemy traits
5. make room result read as kill / overkill, not score target clear
6. then start adding enemy families

This should happen before the floor map.

## Floor Map Plan

After combat rooms work:

1. replace the current hub cards with a branching map
2. keep a small map at first
3. path choice should mainly shape:
   - enemy type
   - access to surgery
   - access to shop
   - access to events and House Deals
4. add elites and bosses as high-risk nodes

The first map does not need to be as large as Slay the Spire.

It just needs to:

- make route choice real
- make enemy selection meaningful
- let the player lean into a build path

## Current Decision

Recommended decision:

- yes to the pivot
- yes to enemy HP
- yes to a floor map later
- no to player HP for the first pass
- no to more major balance work on the old target-score model before the pivot lands

## Immediate Next Step

If we execute this pivot, the next doc after this one should be:

- a concrete implementation roadmap for `enemy HP + intents on the current route`

That roadmap should be technical and production-oriented.

That roadmap now exists in:

- `docs/enemyCombatPivotRoadmap.md`
