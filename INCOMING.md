# The Uncrowned Lord — Next steps

Updated December 25, 2026

## Development order

Use the [project rules](AGENTS.md) when choosing and reviewing work.

1. **P0** Improve visual detail and application performance together in the playable village.
2. **P1** Play through the first winter, improve clarity and support returning to a saved village.
3. **P2–P3** Deepen the story and vary the ways to play through new mechanics,
   specialized regions, political consequences and optional secrets.
4. **P4** Polish the experience and prepare for release.

## P0 — A detailed village that runs smoothly

### First task

Capture a baseline in the running Godot game. Then try one field, a granary
and a villager using the [harvest models](tools/harvest/README.md). At normal
zoom the player should see crops ripen, grain wait at the field and a villager
carry a load. Test an empty return trip and a full storehouse. The simulation
currently transfers grain daily. Drive the visuals from that transfer so a
walking animation cannot deposit the same grain twice.

### Compare before and after

- Repeat the same camera movement from close-up to overview in the starting
  village of 5 households and a grown village of at least 12. Include normal
  play at 1× and a busy stretch at 4×. Match seed, day, weather, hardware,
  resolution, quality settings, build type and capture duration.
- Capture matching views or short clips. Check silhouettes, movement, lighting
  and seasonal cues while selecting buildings and moving the camera.
- After warm-up, record median and 95th-percentile frame times in milliseconds
  across repeated runs. Check peak memory and loading time when assets or
  startup change. Record baseline variation, a target for the bottleneck and
  acceptable limits for the other costs before editing. Use headless checks
  for simulation correctness and the rendered game for performance comparisons.
- Profile the slowest part first. For example, use simpler distant models or
  batch repeated crops if drawing them dominates frame time. Check simulation
  work separately if the slowdown appears at 4×.

### Acceptance criteria

- At play distance a player can distinguish standing crops, harvested grain
  awaiting transport and a loaded villager. Close-ups add visible detail.
- The targeted bottleneck improves beyond run-to-run variation. Other measured
  costs stay within the recorded budget. Review any remaining trade-off with
  the paired captures and measurements before expanding the scene.
- For presentation-only work, the [self-test and fixed-seed scenarios](README.md#optional-quick-checks)
  still produce the expected results. Record evidence in the PR or handoff.

## How to evaluate new content

For story beats, mechanics, expansions and Easter eggs, identify what changes
for players. Use both questions below in planning and revisit them in playtests.

| Goal | Example | What to observe |
| --- | --- | --- |
| Return tomorrow to the same village | A mayor's promise comes due next season. The journal preserves the choice and its stakes. | After a break, can players explain what they want to do next and resume it? |
| Start another run | A different mayor, alliance or regional specialty opens another way through a shortage. A hidden encounter rewards exploration. | Can players name a different strategy and see its consequences when they try it? |

Keep secrets optional. Give players a reason to return even after missing
several days. Record observed choices separately from ideas still to test.

---

## P1a — Playtest Chapter 1 and improve the player experience

### Goal

Check whether people can play and enjoy the prototype under the same conditions
that the automated management policy has been testing.

### Tasks

- Have nguyxn play the current build on their own computer at least through
  the first winter and ideally to the end of Chapter 1.
- Record answers to these questions.
  1. Is it clear why the village needs houses, fields, firewood, a market, and a church?
  2. Can players spot labor, transport, and storage bottlenecks?
  3. Do growth, winter reserves, taxes, and politics force difficult choices?
  4. Does a particular household, mayor, or event stand out in memory?
  5. What unfinished goal would bring players back tomorrow?
  6. What would players try differently in a new village, and why?
- Look closely at the issues flagged by the simulations.
  - Is hunger at the end of the year too severe?
  - Does the village need relief loans too often?
  - Does rapid growth under low taxes justify the extra debt?
  - Does the rapid decline under high taxes feel unfair?
  - Is the right panel too dense to scan quickly?
  - Do warnings explain the causes clearly enough for players to fix problems?
- Use the playtest to improve information order, prominent warnings, tooltips,
  and explanations for disabled actions. Keep notifications and the journal
  consistent and remove duplicate messages.
- Give brief guidance as each goal comes up in play.
  - Appoint a mayor.
  - Build houses and lay out fields.
  - Stockpile firewood and food before winter.
  - Build a market and a church.
  - Deal with taxes and raiders.

### Acceptance criteria

- A new player can reach the first winter without reading `MECHANICS.md`.
- When the village runs into trouble, the UI shows the main cause and an
  action the player can take to address it.
- At least one political or economic decision gives players real pause.
- Players encounter no progression blockers, overflowing text, or screens
  they cannot exit.

### Decisions for nguyxn after playtesting

- Choose the desired level of difficulty and emphasis on relaxed management,
  survival under pressure, or political maneuvering.
- Set the pace of a game year and the length of Chapter 1.
- Decide how much detail the UI should display, from a complete table of
  figures to warnings about the main causes of problems.

---

## P1b — Add saving and loading and separate the game systems

### Goal

Give the single-script prototype a structure that can support a second region
and Chapter 2 while preserving the existing balance.

### Tasks

- Support multiple save slots. Each save should include the following data.
  - Day, season, weather, resources, stored goods, treasury, and debt.
  - Households, buildings, hexes, fertility, forests, and stone deposits.
  - Mayor, faction relations, event flags, chapter ending, and journal.
  - Save format version, with a plan for handling incompatible older saves.
- Split `scripts/main_3d.gd` into modules with clear responsibilities.
  - Households.
  - Agriculture, weather, and land.
  - Production and logistics.
  - Economy, taxes, merchants, and debt.
  - Society, public order, and reputation.
  - Militia and raids.
  - Story and events.
  - UI, camera, and rendering.
- Run the self-test and simulation scenarios after extracting each module.
  Check that fixed-seed results change only when intended.
- Test balance across multiple seeds.
- Add scenarios for players who focus on agriculture, trade, or military
  strength, and for those who switch between low and high taxes over time.

### Acceptance criteria

- Saving midseason, quitting, reloading, and continuing produces the same
  results as uninterrupted play.
- Adding a system requires few changes to the UI and story code.
- Existing self-tests and simulations still pass after the refactor.

---

## P2 — Introduce a specialized second region or district

This is the largest planned expansion of gameplay and a central part of the
original vision.

### Goal

Players decide what the new region will specialize in and what the first
village stands to gain or lose as a result.

### Proposed design

- Unlock the second region after Chapter 1 or when population, reputation,
  and faction relations meet the required thresholds.
- Offer three specialties to start with.
  1. **Farming.** Fertile soil supports fields and livestock. The region exports
     grain and a variety of foods but has weak defenses and needs seasonal labor.
  2. **Forestry and mining.** This region supplies wood, planks, stone, ore,
     and goods from its smithies. It grows little food and relies on imports.
  3. **Trading port or market town.** Merchants, market fees, large warehouses,
     and favorable prices bring in wealth. Theft and public order are harder
     to manage, and trade depends on roads or rivers.
- Give each region its own local systems.
  - A separate hex map or an extension of the existing map.
  - Households, a storehouse, and a mayor or deputy steward.
  - Local taxes, satisfaction, security, and reputation.
  - Freight routes between the regions by ox cart or boat. Account for travel
    time, capacity, raids, weather, and costs.
- Make the regions depend on each other.
  - Cutting the food supply route leaves the mining region hungry.
  - Unrest in the forest region leaves the first village short of wood and tools.
  - A trading region generates wealth but drives up prices and crime.
- Tie control of the new region to the Chapter 1 ending.
  - **Feudal rule.** Alder grants land in exchange for taxes and military service.
  - **Theocracy.** The Church grants land in exchange for tithes and influence.
  - **Self-rule.** The Council expands independently under pressure from Alder
    and the Church.
  - **Neutrality.** Expansion takes longer because the village must buy or
    negotiate the right to settle.

### Tasks

- Design a shared regional data model that reuses the existing village simulation.
- Add a region switcher, an overview of both regions, transport routes, and
  stock levels for each region.
- Add events for settling the new region, land disputes, and migration between regions.
- Simulate both regions for at least 2 years to test their dependence on each
  other and identify transport bottlenecks.

### Acceptance criteria

- Players choose a specialty and see clear economic and political consequences.
- Goods travel between regions. Cutting a route causes visible shortages.
- The second region presents different challenges from the first village.

---

## P3 — Shape Chapter 2 around the ending of Chapter 1

### Goal

Make decisions from Chapter 1 create new pressures during play in Chapter 2.

### Proposed storylines

- **Feudal rule.** Alder demands regular taxes, calls up the militia, arranges political marriages, and faces succession disputes. In exchange, the village gains protection and permission to settle new land.
- **Theocracy.** The Church demands a tithe and takes control of worship, education, and relief, bringing it into conflict with the Council. Its support brings funding, reputation, and new settlers.
- **Self-rule.** The charter comes under challenge, Alder imposes a trade blockade, the Church withdraws funding, and the Council splits into factions. The village sets its own taxes and land policy.
- **Neutrality.** Pressure from all three factions forces the player to choose a side later at a higher price.

### Systems to add with Chapter 2

- Political marriages between families or factions.
- Succession disputes and struggles for power when a mayor or lord leaves office.
- A few individual household members, such as the head of the household and the heir, each with a distinctive occupation or skill.
- Basic diplomacy through gifts, promises, threats, and temporary alliances.
- Events triggered by hunger, debt, theft, illness, land disputes, or an ambitious mayor.

### Acceptance criteria

- Each ending leads to at least three unique events and one major crisis.
- Chapter 1 choices affect prices, taxes, migration, security, or the right to settle new land in Chapter 2.
- Players want to replay the game to try a different ending.

---

## P4 — Prepare the game for release

### Gameplay and user experience

- Add difficulty and game speed settings.
- Make seasonal and annual reports easier to read. Chart reserves, population, treasury funds, and satisfaction.
- List households with filters for hunger, illness, dissatisfaction, and underemployment.
- Add priority orders for food relief, bulk repairs, militia mobilization and demobilization, and seasonal tax policies.
- Add achievements and long-term goals beyond Chapter 1.

### Presentation

- Polish character animations and keep the mayor and militia easy to recognize in crowds.
- Add ambient sounds, construction noises, event and winter sounds, and subtle background music.
- Use simple visual effects that make weather and seasonal conditions easy to read.
- If the game is going to be released, finalize its title, logo, icon, store artwork, and Steam or demo description.

### Engineering and release

- Export a standalone Windows build and test it on a clean machine.
- Add graphics, audio, and language settings. Support 1280×720 and larger displays.
- Report and log corrupt saves and missing assets.
- Consider a demo page, itch.io release, or Steam playtest to gather outside feedback.
- Check the licenses for all assets, sounds, and fonts before commercial release. The current KayKit assets use CC0.

---

## Work to defer

- Adding dozens of production chains before playtesting the current loop.
- Tracking age, gender, marriage, and inheritance for every individual in every household.
- Large-scale territorial warfare and control of individual units.
- Adding several regions or districts before the second one proves fun to play.
- Switching engines before measuring what limits visual quality and performance in the current game.
- Introducing multiple currencies, banks, or per-item prices before a gameplay decision calls for them.

## Proposed milestones

### Milestone 0 — Village detail and performance

- Compare the harvest scene in the playable village against the P0 baseline.
- Use the measurements to decide which details can scale to more households and buildings.

### Milestone A — Chapter 1 vertical slice

- Playtest, improve usability and balance, add brief guidance, and implement saving and loading.
- New players can understand and finish Chapter 1, saving and resuming along the way.

### Milestone B — Two specialized regions

- Separate the game systems, add the second region and freight routes, and simulate both regions together.
- Players begin to experience the transition from managing a village to governing a district.

### Milestone C — Chapter 2 and political consequences

- Add events specific to each ending, along with basic marriage, succession, and diplomacy systems.
- Chapter 1 decisions have lasting effects that give players reasons to play again.

### Milestone D — Public demo

- Polish sound and animation, prepare a Windows build and a demo page, and gather feedback.
- The demo is ready to share with outside players.
