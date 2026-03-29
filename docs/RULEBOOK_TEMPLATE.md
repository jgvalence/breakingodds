# Dice Roguelite — Game Design Summary

## High concept

A score-driven roguelite inspired by classic five-dice score-sheet structure, Balatro-style specialization, and Clover Pit-style scoring synergies.

The player rolls dice, fills scoring categories, builds a run through relics and special dice, and tries to reach increasingly high score targets. The run becomes about building a scoring engine around one or two preferred categories, then clearing rounds as efficiently as possible.

This document focuses on game design and product rules, not technical implementation.

---

## Core pillars

* Simple to understand in a few seconds
* Fast runs, but not trivial or empty
* Strong score escalation
* Clear specialization and build identity
* Risk versus safety decisions every round
* High replayability through relics, special dice, and category manipulation

---

## Core inspiration

The game starts from classic five-dice score-sheet categories, but it is not a direct adaptation of any branded ruleset.

The goal is not to complete a traditional score sheet over a long match.
The goal is to survive a roguelite run by repeatedly beating score targets.

The fun comes from:

* increasing score requirements
* specializing the score sheet
* stacking synergies
* deciding when to stop a round early for bonus rewards

---

## Run structure

A full game is a run.

A run is made of successive rounds.
Each new round asks for a higher total score than the previous one.
If the player fails to reach the required score, the run ends.

Basic structure:

1. Start run
2. Play round
3. Earn rewards
4. Visit shop or event
5. Play next round
6. Repeat until failure

Optional structure later:

* elite rounds
* bosses
* rare events
* branching choices

---

## Score sheet

The player has a score sheet with 6 available scoring categories.

Recommended base categories:

* 3 of a Kind → score equals the total of all dice
* 4 of a Kind → score equals the total of all dice
* Full House → fixed value: 25
* Sequence of 5 → fixed value: 40
* Five of a Kind → fixed value: 50
* Chance → score equals the total of all dice

Important rule:
Within one round, each category can be used only once.

That means each round gives the player up to 6 scoring opportunities.

This creates a natural tension:

* use many categories for safety
* or specialize hard and try to win early for bonus rewards

---

## Structure of a round

At the start of a round:

* the player sees the score target to beat
* the player has the 6 categories available on the sheet
* all categories begin empty for that round

For each attempt:

1. The player rolls the dice
2. The player may reroll according to the turn rules
3. The player chooses one valid category to fill
4. The score from that category is added to the round total
5. That category becomes unavailable for the rest of the round

The player can continue until:

* the target score is reached and the player chooses to stop
* all 6 categories are used

If the player uses all 6 categories and still does not reach the target, the round is lost.

---

## Why this round structure is important

This structure keeps the game in the right middle ground.

It avoids two bad extremes:

* one single score per round, which feels too short and thin
* a full classic five-dice score sheet, which feels too long and slow

With 6 categories per round, the player gets:

* enough decisions to feel engaged
* enough room to build strategy
* enough pressure to chase strong categories
* a clear reason to specialize the sheet

---

## Early stop system

Once the player reaches the required round score, the player can choose to stop immediately.

This is a key mechanic.

It creates a risk/reward decision:

* stop early and lock in victory
* or continue using more categories if a system later rewards overkill or extra scoring

The main reward for stopping early is efficiency.

The fewer categories used to clear the round, the bigger the reward.

This encourages:

* specialization
* explosive scoring builds
* short successful rounds
* different playstyles

---

## Efficiency bonus

If the player reaches the target while some categories remain unused, the player gains a bonus.

This bonus can be one or more of the following:

* extra gold
* increased reward rarity
* temporary multiplier next round
* better shop choices
* protection against a future curse

Recommended simple version for the first playable design:

* 1 unused category: small gold bonus
* 2 unused categories: medium gold bonus
* 3 or more unused categories: large gold bonus and improved reward choice

The exact reward values can be balanced later.

The important design goal is this:
The player should want to beat the target in as few filled categories as possible.

---

## Build identity

The game should encourage the player to specialize around one or two categories.

Examples:

* a 3 of a Kind build
* a 4 of a Kind build
* a Full House build
* a Sequence build
* a five-of-a-kind jackpot build
* a Chance build based on raw dice value

The score sheet is always recognizable, but the run changes because relics and special dice gradually transform which categories matter most.

This is essential.
The player should not just ask:
“What is the best score available right now?”

The player should ask:
“What is the best score for my build?”

---

## Relics

Relics are permanent run upgrades.

They are one of the main sources of build identity.
They can affect:

* one category specifically
* several categories
* dice behavior
* economy
* risk mechanics
* the score sheet itself

### Types of relic effects

1. Category boosters

* 3 of a Kind scores +50%
* Full House gives extra gold
* Sequence gains flat bonus points
* Five of a Kind gives double rewards if it clears the round

2. Category replacements

* replace Chance with a rarer but stronger category
* replace Full House with a custom category suited to a build

3. Category duplication

* add a second copy of a category to the sheet for that round
* for example, have two 3 of a Kind slots in the same round

4. Score sheet specialization

* remove one weak category and replace it with another copy of a stronger one
* for example, remove Full House and add another 4 of a Kind slot

5. Utility relics

* more rerolls
* more gold after rounds
* cheaper shop prices
* curse resistance

### Important design principle

Relics should not only make numbers bigger.
They should push the player toward a style.

Good relic design should make the player feel:

* “This is a Sequence run.”
* “This run is all about 4 of a Kind.”
* “This run wins by raw Chance scores.”

---

## Score sheet manipulation

This is one of the most important original ideas in the game.

The score sheet stays recognizable, but relics can change it.

Examples:

* remove one category and replace it with another
* duplicate a category to specialize the run
* transform a category into a variant
* make one category more valuable but rarer

This creates the same kind of feeling as symbol specialization in slot-based roguelites.

Instead of changing the board, the game changes how the player scores.

This is one of the main elements that gives the project its own identity.

---

## Special dice

Special dice are run modifiers attached to individual dice.

They change how dice behave or how they contribute to score.

Examples of design directions:

* a die that favors high values
* a die that acts like a wildcard under certain conditions
* a die that gives bonus points when used in a chosen category
* a die that gives gold instead of score
* a cursed die with high upside and dangerous downside

Special dice should be easy to understand and exciting to find.

They should work well with category builds.
For example:

* a die useful for 3 of a Kind builds
* a die that makes Sequence builds easier
* a die that helps hit Five of a Kind more often

---

## Shop

Between rounds, the player can access a shop.

The shop is where the run becomes shaped and personalized.

The shop can offer:

* relics
* special dice
* consumables
* rerolls of shop inventory
* removal of curses
* healing or safety systems if those exist later

### Shop goals

The shop should create interesting spending decisions:

* buy power now
* save for something better later
* invest in specialization
* buy safety to survive the next target increase

The shop should feel like a major part of the run, not just a vending machine.

---

## Events

Yes, events should be included.

Events help avoid a run structure that feels too repetitive.
Without events, the game risks becoming too mechanical:
round → shop → round → shop

Events introduce surprise, risk, and narrative flavor.

### What events can do

* give a choice between reward and curse
* modify the score sheet temporarily
* grant a relic with a downside
* alter one category for the next round
* force a risk decision
* grant gold at a price
* give a rare die in exchange for a permanent penalty

### Examples of event logic

* Gain a powerful relic, but one category becomes weaker
* Gain gold now, but the next round target increases more than normal
* Duplicate one category, but remove another
* Convert one empty slot into a cursed slot

Events should be fast to read and easy to decide.
They are there to create memorable runs and hard tradeoffs.

---

## Curses and negative modifiers

Curses are important because they add texture and pressure.

They can come from:

* events
* cursed relics
* rare shops
* elite rounds or bosses later

### Examples of curse design

* one category gives reduced score
* one category is replaced by a weaker version
* the player starts each attempt with fewer rerolls
* one die is cursed and reduces value under some conditions
* one slot becomes dangerous if filled badly
* reaching the score target late gives reduced rewards

A curse should not simply feel unfair.
It should create an adaptation problem.

The player should think:

* “How do I play around this?”
  not
* “The game randomly ruined my run.”

---

## Target score scaling

Each round requires a higher total score than the previous one.

That increasing demand is the main source of tension.

The score target should rise enough to force growth, but not so fast that runs die before builds begin.

Simple example of progression:

* Round 1: low target
* Round 2: modest increase
* Round 3: noticeable pressure
* Round 4: clear need for build synergies
* Round 5+: survival depends on scaling and specialization

The player should gradually feel:

* at first, basic categories are enough
* later, raw scoring is no longer enough
* finally, only a strong build can keep up

---

## Intended player experience

A good run should feel like this:

* early rounds are readable and manageable
* the player starts finding direction
* the score sheet slowly changes shape
* one or two categories become the core plan
* the player begins clearing rounds with fewer filled slots
* the score engine starts to take off
* eventually the target outpaces the build and the run collapses

That arc is the heart of the game.

---

## What makes the game fun

The game should not feel like plain five-dice score-sheet play.
The fun comes from these specific tensions:

1. Which category should be filled now?
2. Should this round be played safely or greedily?
3. Should the player stop as soon as the target is reached?
4. Should a relic that weakens one category be taken to specialize another?
5. Should gold be spent on reliability or explosive potential?
6. Should a curse be accepted for a powerful reward?

The player should constantly feel they are building an engine, not just rolling dice.

---

## Desired replayability

Replayability should come from combinations of:

* category specialization
* score sheet modification
* relic combinations
* special dice combinations
* event choices
* curse adaptation
* shop randomness

Even if the base sheet begins similarly each run, the resulting build should feel different.

---

## Recommended MVP scope

For the first playable game design version, keep the business rules focused.

### Included in MVP

* one run structure
* rounds with increasing score target
* 6 base categories
* each category usable once per round
* early stop when target is reached
* reward for unused categories
* relics that boost or alter categories
* special dice
* shop between rounds
* occasional events
* optional curses through events or rare rewards

### Not required for MVP

* complex narrative
* many alternate modes
* long meta progression
* huge amount of categories
* giant pool of event text
* overly complicated subsystems

The first goal is to prove the loop is fun.

---

## Product positioning

This game should feel like:

* easy to understand
* satisfying to optimize
* replayable through build creation
* quick to restart after a failed run
* exciting when synergies click

It should appeal to players who enjoy:

* number growth
* score chasing
* build crafting
* risk/reward decisions
* short but deep roguelite sessions

---

## Final design summary

This game is a dice-based score roguelite built around a recognizable five-dice score sheet.

Each round, the player tries to beat a growing score target by filling categories on a 6-slot sheet.
Each category can be used once in that round.
The player may stop as soon as the target is reached, and gains bonus rewards for winning with empty slots remaining.

Between rounds, the player improves the run through relics, special dice, shops, events, and occasional curses.
Relics can boost categories, duplicate them, replace them, or reshape the score sheet to specialize a build.

The long-term fun comes from building a scoring engine around one or two favored categories and clearing rounds more efficiently than before.

The game should feel like a run-based machine for turning dice rolls into increasingly absurd score output.
