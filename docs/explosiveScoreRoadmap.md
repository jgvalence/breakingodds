# Explosive Score Roadmap

## Purpose

This document captures the next major gameplay pass for Broken Odds:

- make runs capable of real score explosions, not only stable consistency
- add more late-game reasons to spend gold and VIP
- create stronger build identities through charms, dice, sheet surgery, and shop services
- borrow the right lessons from Balatro and CloverPit without turning Broken Odds into a clone

This document complements, but does not replace:

- `docs/todo.md`
- `docs/relicAndDiceIdeas.md`
- `docs/RULEBOOK_TEMPLATE.md`

## Status Snapshot

This roadmap started as a pure forward-looking design note. It now partly reflects shipped runtime work.

Already landed in the current branch:

- a first premium upgrade layer for owned charms and dice:
  - charm editions: `Gilded`, `Holo`, `Prismatic`
  - die editions: `Foil`, `Holo`, `Prismatic`
- VIP shop content now does more than reroll:
  - premium dice and charms
  - VIP-only charm and die edition services
- late-game gold sinks now exist through shop sheet surgery:
  - rewrite one line into another `Brelan`
  - rewrite one line into another `Carre`
  - rewrite one line into another `Full House`
  - rewrite one line into another `Sequence of 5`
  - rewrite one line into another `Five of a Kind`
- the 7-charm cap is no longer only a blocker in shops:
  - a full charm rack can now replace an owned charm when buying a new one in the shop
- the scoring rule layer has now been simplified back to `chips * Mult`:
  - the old `xMult` layer was removed
  - legacy `x` effects are converted into additive `Mult`
- CloverPit-style instability is now broader than pure retriggers:
  - random-trigger charms
  - burnout state and burnout presentation
  - an emergency save charm
  - shop-restock manipulation charms
  - a first no-slot temporary charm experiment
- round chaining now has a first shipped base layer:
  - the next score can carry chips from the previous score
  - continuing after target can add chain `Mult`
  - two new charms scale while the round continues
  - two boss rules now attack chaining directly
- VIP deep surgery now goes beyond duplicate core lines:
  - `Low Chance`
  - `Dirty Straight`
  - score explosions now lean on retriggers, scaling, and bigger `Mult` stacks
- a first extra wave of capstone / loop-oriented charms and dice has been added
- a first retrigger layer is now live in the runtime:
  - retrigger rules can replay `chips` and `Mult` sources
  - replayed sources are visible in score FX and combo inspection
  - replay triggers can also pulse the charm or die that caused them
- the retrigger layer now also supports limited charge-based variants:
  - some charms and dice can replay effects only a fixed number of times each round
  - remaining charges are surfaced in item descriptions/tooltips
- a first retrigger content wave is in:
  - charms: `Shattered Mirror`, `Loaded Receipt`, `Side Pot Echo`, `Croupier Relay`, `Afterhours Repeater`
  - dice: `Shard Mirror Die`, `Receipt Die`, `Odd Echo Die`
  - charged pieces: `Red Button Battery`, `Pit Metronome`, `Battery Die`, `Backspin Die`
- a first CloverPit-style instability pass is now in:
  - random-trigger charms now exist in runtime
  - burnout tracking exists for charms and dice
  - one-shot emergency save content now exists
  - shop-manipulation charms can add extra meta / VIP offers
- VIP sheet surgery is no longer limited to the six base lines:
  - `Low Chance`
  - `Dirty Straight`

Still not landed from this roadmap:

- premium copy / mirror services
- higher-complexity retriggers such as copying the highest die, left-neighbor copying, or source conversion
- no-slot / temporary-slot charm experiments

## Current Diagnosis

The current prototype can produce strong, stable runs, but many of them cap out too early.

Observed pattern from a late live save:

- the sheet can already become highly specialized, for example `3x Brelan`, `2x Carre`, `1x Cinq identiques`
- the bag can be heavily tuned toward a few repeated values like `3` and `5`
- charms can stack a lot of chips and Mult on a narrow archetype
- a run can become very reliable and economically rich before it becomes truly explosive

Current scoring ceiling problem:

- most builds increase `chips`
- many builds increase `Mult`
- some builds add stable `Mult`
- but very few builds loop, replay, or re-use scoring sources

Result:

- runs often become "high floor" builds instead of "high ceiling" builds
- the player can feel capped around a few thousand points in a round
- gold can pile up once the bag is already tuned and the sheet is already specialized

What has improved since this note was first written:

- gold now has a real late-run sink through paid sheet surgery
- VIP can now buy premium transformations instead of only convenience
- the shop can keep offering charms even when the rack is full, because replacement is supported
- more build payoffs now scale on previous scores, repeated categories, and specific faces

The game currently lacks enough:

- retriggers
- score carry-over
- capstone items
- late-game shop sinks
- premium charm/die upgrades
- within-round chaining payoffs

## Inspiration We Should Borrow

### From Balatro

Balatro is useful here mostly because it solves three problems very well:

- a hand can be interpreted in many different ways by the build
- multipliers do not only grow, they also re-trigger, copy, convert, and cascade
- some items are not just stronger, they fundamentally change what the run is trying to do

The most relevant families to borrow are:

- retrigger effects
- scaling items that grow during the run
- copy / mirror / "left joker" style effects
- editions / item upgrades
- economy jokers that turn excess resources into new power
- build-around capstones with hard conditions and huge payoffs

### From CloverPit

CloverPit is useful for different reasons:

- it embraces gambling volatility
- it has charms that trigger randomly or through charge-based activations
- it uses store restocks, emergency survival tools, and economy mutations as real build content
- it makes charms feel like weird, risky machines, not only passive stat sticks

The most relevant CloverPit-style ideas to borrow are:

- "triggers randomly" charms
- charge-based charms with a clear activation window
- bailout charms that save a run once, then burn out
- charms that alter shop restocks and item pools
- charms that do not take space, or temporarily create space
- deadline / cycle tempo tools that feel risky but exciting

## Core Design Goals

Broken Odds should support both of these run shapes:

1. high-floor builds
- reliable scoring
- consistent category access
- smooth economy
- good for learning and survival

2. high-ceiling builds
- volatile but huge payoffs
- stronger dependence on specific synergies
- real "this run is broken" moments
- reasons to continue pushing after the target is already beaten

The next score pass should specifically create:

- more score spikes
- more reasons to keep playing inside a round
- more reasons to invest excess gold
- more ways for a run to transform after it is already stable

## Design Pillars

## 1. Retrigger Layer

This was the single most important missing system. A first version is now shipped, but it is still only the foundation.

Today, most sources apply once and stop. To create explosions, the game needs effects that replay scoring sources.

Possible retrigger targets:

- a die replays its own face bonus
- the highest die replays its bonus
- all odd or even dice replay their face bonuses
- the first chip source re-triggers
- the first Mult source re-triggers
- the previous scored line replays partially on the next line
- a specific category replays one source twice

Examples:

- `Shattered Mirror`: every `3` retriggers its face-based bonuses once
- `Double Bottom`: the highest die retriggers all of its active bonuses
- `Loaded Receipt`: the first chip source on each score triggers twice
- `Echo Table`: when a `Carre` scores, the next score this round repeats `40%` of its chips
- `Side Pot`: odd-die Mult bonuses trigger twice

Design rule:

- retrigger should mostly duplicate chips or Mult sources
- retrigger should focus on replaying `chips` and `Mult`, not inventing a second multiplier layer
- retrigger should feel stronger than raw stat growth

What has now landed:

- replay support for `chips` and `Mult` sources
- first-source retriggers
- face-tag retriggers, currently used for `3`-based builds
- odd-parity retriggers
- previous-score carry retriggers
- after-target retriggers

What is still missing for phase 2:

- retriggering only one die or one side of the board
- copying one neighbor's effect
- more varied charged / unstable CloverPit-style trigger logic
- more capstones that turn a stable `Mult` engine into a looping score engine

## 2. Stored Scaling

Some items should grow over time instead of being fully online immediately.

Two good versions:

- per-run scaling
- per-round scaling

Per-run scaling examples:

- every `Brelan` played this run gives future `Brelans` `+1 Mult`
- every `Carre` played this run gives future `Carres` `+8 chips`
- every scored `3` increases a charm's permanent per-`3` bonus by `+1`

Per-round scaling examples:

- every score this round stores `10%` of its chips for the next score
- every time you continue after the target, gain `+1 Mult` for later scores this round
- every burned line gives future lines `+6 chips` this round

Design rule:

- stored scaling is what makes "continue after target" exciting
- scaling should often care about line order and round pacing

## 3. Capstone Charms

Broken Odds needs a clear class of charms whose job is not consistency, but transformation.

Capstone charms should:

- be rare or legendary
- ask for a clear build condition
- add a strong new rule, not only a number

Examples:

- `Carbon Copy`: copy the charm to the left at `50%`
- `Black Prism`: once a line reaches `Mult 8+`, gain another burst of `+2 Mult`
- `Velvet Bridge`: `Full House` and `Carre` share category-specific bonuses
- `Crooked Archive`: the first score of the round contributes `30%` of its chips to the second
- `House Mirror`: the first source of Mult each score becomes `x` instead

Design rule:

- capstones should create a new plan, not just make the current plan slightly better

## 4. Charm Editions

The shop needs a way to improve an owned charm instead of only replacing it.

Charm editions are a strong answer to late-game gold overflow.

Starter editions:

- `Gilded`: `+12 chips`
- `Holo`: `+2 Mult`
- `Prismatic`: a stronger flat `Mult` upgrade than `Holo`
- `Echo`: retrigger once per round
- `Greedy`: cheaper to sell, but more expensive to buy around it

Later edition ideas:

- `Negative`: maybe extra slot later, but not in the first pass
- `Burnout`: huge payoff, then self-destroys after N activations
- `Cursed`: stronger power but adds a downside

Design rule:

- editing an existing charm is one of the best late-game sinks for both gold and VIP

## 5. Die Bonuses, Editions, and Affixes

Dice should not only differ by faces. They should also carry bonus identities.

This is a major missing layer.

Types of die upgrades:

- permanent chips bonus while active
- permanent Mult bonus while active
- retrigger trait
- score storage trait
- risk trait
- category affinity

Starter die editions:

- `Foil Die`: `+6 chips` while active
- `Holo Die`: `+1 Mult` while used in the scored hand
- `Prismatic Die`: bigger `Mult` when that die contributes to the scored hand
- `Glass Die`: `x2` if used in the score, but may crack or vanish after use
- `Echo Die`: the first face-based bonus it receives triggers twice
- `Credit Die`: stores `25%` of unused chips from the previous score this round

Affix ideas:

- `Loaded`: higher chance to roll high values
- `Crooked`: better on odd categories or odd builds
- `Cold`: stronger on first attempt
- `Desperate`: stronger on last roll
- `Archive`: stronger if the same category was played earlier this run
- `Wild`: can count as adjacent values for sequence logic

Design rule:

- future special dice should mix face profile + bonus identity
- a die can become exciting even if its faces alone are not extreme

## 6. Late-Game Gold Sinks

Gold must still matter after the bag is already tuned.

Good late-game gold sinks:

- edit a charm already owned
- over-polish a die beyond normal shop limits
- premium surgery on the score sheet
- add temporary round-only boosters
- lock premium offers for the next shop

Specific services:

- `Overclock a charm`: buy an edition
- `Forge a die`: add a temporary die affix for the next cycle
- `Premium surgery`: replace one sheet line with a rarer line
- `Heat the table`: the next score this round gets `+2 Mult`, then the room target rises
- `Double restock`: reroll only dice offers, only charm offers, or only services

Design rule:

- gold sinks should not only produce more consistency
- some should be pure ceiling plays

## 7. VIP-Only Premium Layer

VIP should not mainly be rerolls.

VIP should buy things normal gold cannot buy.

VIP-only content:

- charm editions
- rare sheet surgery
- capstone charms
- capstone dice
- copy / mirror services
- emergency salvage options after a bad boss

VIP service ideas:

- `Imprint`: copy `50%` of a charm's effect onto another charm
- `Deep Surgery`: replace one sheet line with a premium line
- `Private Table`: open one extra VIP offer
- `Mirror Polish`: add an Echo edition to a die
- `House Favor`: remove one light curse or one boss scar

Design rule:

- VIP should feel like access to the private back room, not a cheap reroll currency

## 8. CloverPit-Style Random and Charge Charms

Broken Odds should not only copy deterministic Balatro logic.

We also want a second flavor:

- unstable
- noisy
- gambling-forward
- machine-like

This is where CloverPit-style design helps.

Examples:

- `Fake Chip`: triggers randomly `10%` to give `+1 extra roll` this attempt
- `Rotten Ledger`: triggers randomly `12%`; gain `+0 chips`, then permanently increase this bonus when 3+ effects trigger in one score
- `Emergency Syringe`: when you would lose the run, get one extra round, then discard this charm
- `Red Button Battery`: after 2 dead attempts in a row, recharge all charge-based charms by `+1`
- `Photo Book`: the next shop restocks only dice pictures / dice-themed offers

Design rule:

- random or charged charms should feel more reckless than standard passive charms
- they are a different flavor pillar, not just extra content

## 9. More Aggressive Sheet Surgery

The sheet is one of the best places to make runs feel personal.

We should add more surgery beyond "make another Brelan" or "make another Carre".

Possible premium lines:

- `Dirty Straight`: lower base value than Sequence, but can start at any broken gap pattern
- `Low Chance`: score low faces twice
- `Loaded Full`: if the pair is `5` or `6`, gain extra Mult
- `Crooked Carre`: a `3+1+1` hand can count if one die is modified
- `The House Special`: one highly conditional premium line for the current cycle only

Surgery styles:

- duplicate an existing line
- replace a line with a premium version
- fuse two lines into one stronger but rarer line
- temporarily loan a line for one cycle

Design rule:

- surgery should be common enough that a run can intentionally become weird

## 10. More Reasons To Continue After Beating The Target

This roadmap should reinforce the "continue" button.

Good reasons to continue:

- stored round scaling
- cross-score chaining
- temporary next-score buffs
- charge recovery
- line sequencing effects

Examples:

- `After you beat the target, future scores this round gain +1 Mult each`
- `Every score after target stores 15% of its chips into the next shop as private credit`
- `After target is beaten, face bonuses retrigger once`

Design rule:

- the player should sometimes want to keep going for power, not only for gold or VIP

## Concrete Content Backlog

## First 12 Capstone Charms

- Landed or partially landed already:
  - `Echo Table`
  - `Thermometer of the Pit`
  - `Dirty Register`
  - `Crooked Archive`
  - `Black Prism`
  - `Crooked Hourglass`
  - `Follow-Through File`
  - `Tripwire Mirror`
  - `Odd Chorus`
  - `Stacked Books`

- `Shattered Mirror`: each `3` retriggers its face bonus
- `Side Pot`: odd-die Mult sources trigger twice
- `Loaded Receipt`: first chip source retriggers
- `Carbon Copy`: copy left charm at half strength
- `Velvet Bridge`: share some bonuses between Brelan and Carre
- `Final Bell`: huge payoff on the last score of the round
- `Emergency Ankh`: save one lost run, then self-destruct
- `Private Ledger`: restock or bias premium shops

## First 8 Die Bonus / Affix Ideas

- Landed or partially landed already:
  - `Echo Die`
  - `Afterhours Die`
  - `Relay Die`
  - `Odd Mirror Die`
  - `Carryover Die`
  - `Afterglow Die`
  - `Trip Stack Die`

- `Foil Die`
- `Holo Die`
- `Prismatic Die`
- `Glass Die`
- `Credit Die`
- `Loaded Die`
- `Desperate Die`

## First 6 VIP-Only Services

- [x] edit a charm into `Gilded`
- [x] edit a charm into `Holo`
- [x] edit a charm into `Prismatic`
- [x] edit a die into `Foil`
- [x] edit a die into `Holo`
- [x] edit a die into `Prismatic`
- imprint one charm onto another at reduced power
- deep sheet surgery
- premium die affix service

## First 6 Gold Sinks

- [x] premium surgery on the score sheet
- [x] buy a new charm and replace an old one at the 7-slot cap
- over-polish a die
- premium rewrite of 2 faces
- dice-only restock
- charm-only restock
- one-shop lock of a chosen offer
- cycle-long temporary room buff

## Technical Requirements

## Scoring Pipeline Changes

The engine needs at least one new layer:

1. line base chips
2. total-based chips
3. chip modifiers
4. Mult modifiers
5. retrigger phase
6. capstone / retrigger finishers
7. round carry-over effects if any

Important:

- retrigger needs its own explicit data model
- source lists must be able to mark a source as replayed or repeated
- UI must show not only the bonus, but also the replay

## Data Model Additions

We likely need support for:

- `retrigger_rules`
- `charge_rules`
- `random_trigger_rules`
- `edition`
- `die_affixes`
- `stored_scaling`
- `round_chain_effects`

## UI / Feedback Requirements

If retriggers exist, the player must see them.

Needed feedback:

- repeated source popups
- die-level popups for replayed bonuses
- charm pulse when a source retriggers
- explicit "echo" or "retrigger" labels in the score popup
- sheet cards that can show a premium or mutated line identity

## Balance Rules

- broad power should mostly live in chips and Mult
- `Mult` is now the only live multiplier layer
- capstone power should come from bigger `Mult`, replay, charge systems, and chaining
- retrigger is allowed to create explosions, but should usually rely on setup
- random CloverPit-style charms should be strong only if the volatility is real
- gold sinks should matter after round 10+, not only early
- VIP should buy transformation, not convenience

## Production TODO

## Phase 1 - Tech Foundations

- [x] add a real retrigger layer to the scoring pipeline
- [x] let score sources be replayed and labeled in the popup
- [x] add runtime support for charm editions
- [x] add runtime support for die affixes / die editions
- [x] add runtime support for charge-based and random-trigger charms

## Phase 2 - First Explosive Content Pass

- [x] add 6 capstone charms
- [x] add 3 retrigger dice
- [x] add 3 scaling charms
- [x] add 2 bailout / burnout charms
- [x] add 3 premium surgery results for the score sheet

## Phase 3 - Economy Pass

- [x] add late-game gold sinks
- [x] move VIP away from cheap rerolls and toward premium transformations
- [x] add 2 VIP-only shop services for charm editing
- [x] add 2 VIP-only sheet surgery services
- [ ] retune costs after the first capstone content exists

## Phase 4 - CloverPit Flavor Pass

- [x] add 4 random-trigger charms
- [x] add 3 charge-based charms
- [x] add 2 shop-restock manipulation charms
- [x] add 1 emergency survival charm
- [x] add 1 no-slot or temporary-slot charm experiment

## Phase 5 - Round Chaining

- [x] add at least one reason to continue after the target besides gold or VIP
- [x] add cross-score carry-over inside the same round
- [x] add 2 charms that scale while the round continues
- [x] add 2 boss rules that attack chaining, not only raw Mult

## Success Criteria

This pass is successful when:

- some runs still aim for consistency
- some runs clearly aim for explosion
- a late run can still spend gold meaningfully
- VIP is exciting even without being a cheap reroll tool
- at least a few builds produce memorable score spikes that feel earned
- the player can describe a run by its gimmick, not only by its biggest number

## Source Links

- Balatro Jokers: https://balatro.fandom.com/fr/wiki/Jokers
- CloverPit Lucky Charms: https://cloverpit.wiki.gg/wiki/Lucky_Charms
