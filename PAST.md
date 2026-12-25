# The Uncrowned Lord — Development history

The milestones, checks and limitations below describe the Godot 4.8 prototype
as of December 23, 2026. The design priorities were updated on December 25.

## 1. Design decisions

- Build a dynamic desktop game with a complex story set in medieval Europe.
  *Manor Lords* inspired the progression from a village to a region or district
  and ultimately a kingdom or empire.
- Give the game a distinct story campaign. Mayors, heads of households, and
  envoys have secrets and relationships. Political decisions leave visible
  marks on the map. A smaller scale makes personal consequences easier to see.
- Unity and Unreal were considered for their assets and components. The team
  chose **Godot + KayKit Medieval Hexagon Pack (CC0)**. The cozy hex style
  differs from *Manor Lords*. Each building occupies one hex, which makes it
  harder to convey the feeling of a village growing naturally along a road.
- During the initial prototype, nguyxn prioritized historically plausible
  mechanics. On December 25, 2026, the focus shifted to improving 3D detail
  and application performance together. See the [current priorities](INCOMING.md)
  and [project rules](AGENTS.md).

## 2. Completed milestones

### December 16, 2026 — Design analysis and first prototype

- Analyzed household survival, regional economics, politics, and warfare in
  *Manor Lords* in `DESIGN_ANALYSIS.md`. The main lessons concern families as
  the unit of population, distribution as a player decision, winter pressure,
  and the loss of labor in wartime.
- Built “The First Village,” a 2D prototype starting with 5 families. Players
  could build houses, logging camps, fields, quarries, markets, churches, and
  roads. The prototype covered resources, labor, satisfaction, winter, Alder
  taxes, raids, and the militia. The goal was 12 families and a church.
- Checked imports, headless execution, and screenshot rendering with Godot 4.8.

### December 16, 2026 — Move to a 3D hex map

- Built a KayKit test scene in Godot to judge the engine from a working example.
- nguyxn chose to keep Godot and the KayKit hex assets.
- Ported gameplay to a hex map with a radius of 6 and grass, water, forests,
  and mountains. Added highlighted building sites, placement previews, camera
  rotation, zooming, and panning. Villagers travel from home to work to the
  storehouse and move faster on roads.
- Kept the original 2D version in `legacy/` for reference.

### December 22, 2026 — The mayor and the Chapter 1 storyline

- Added three mayoral candidates, each with a personality, ambition, secret,
  gameplay benefits, and a loyalty score.
  - Marta Bram, administrator.
  - Tobin Corin, merchant.
  - Rurik Dagna, veteran.
- Relations with House Alder, the Church, and the Village Council range from
  −5 to +5.
- Chapter 1 covers the mayor’s appointment, the Alder envoy’s tax demand,
  the mayor’s secret, a raid, the Church’s offer, the Council’s demand for
  self-rule, a disgruntled mayor, and the chapter ending.
- The three faction endings are feudal rule, theocracy, and self-rule. The
  balance update added a neutral outcome if no faction has enough support.
- See `STORY.md` for the story draft.

### December 22, 2026 — Detailed simulation mechanics

- **Households** track population, labor, class, land rights, trade skills,
  health, satisfaction, wealth, fatigue, illness, injury, hunger, and cold.
- **Village satisfaction** averages household scores. The breakdown covers
  staple food, dietary variety, firewood, water, markets, churches, security,
  taxes, and health.
- **Land and farming** track fertility per hex. Farmers sow in spring, tend
  crops in summer, harvest in autumn, and rest fields in winter. Repeated
  planting depletes soil. Rotation and manure restore it. The simulation
  includes weather and forecasts, forest depletion and regrowth, and finite
  stone deposits.
- **Food and storage** distinguish grain, bread, and other foods that add
  dietary variety. Rodents and mold consume supplies. Storage has a capacity
  limit, granaries reduce losses, and seed grain is protected.
- **Production and services** include a mill and bakery, a barn and garden,
  carpenters who make planks, smiths who forge tools and weapons, granaries,
  wells, and watchtowers.
- **Labor and construction** account for skill gained through practice and
  fatigue from unfamiliar work. Tools raise productivity and wear out.
  Construction takes time and labor. Buildings deteriorate and can be repaired.
- **Logistics** keep goods in worksite stockpiles. Workers haul inputs from
  the storehouse and bring finished goods back. Roads, rain, snow, and illness
  affect travel speed. Market access depends on distance. Warnings explain
  supply bottlenecks.
- **The economy** separates treasury funds from household wealth. It includes
  low, medium, and high taxes, market fees, supply and demand pricing,
  traveling merchants, relief loans, and debt. The ending determines whether
  the village owes a tithe or a feudal levy.
- **Society** covers class, common land, the lord’s land, Church land, public
  order, food theft, judgments in land and water disputes, church festivals,
  reputation, and seasonal reports.
- **Militia and raids** draw labor from households, reducing production.
  Militia members need food, weapons, and training. Raiders target wealthy
  or vulnerable villages. Casualties affect individual families. Prisoners
  can be ransomed, handed to Alder, or settled as tenant farmers.
- See `MECHANICS.md` for the systems and formulas.

### December 22, 2026 — Stress testing and balance changes

Stress tests across 7 scenarios exposed three problems.

1. The highest tax rate was the dominant strategy.
2. A neglected village could last 2 years without collapsing. The standard
   simulations had yet to exercise markets, churches, merchants, or theocracy.
3. Over longer runs, gold grew linearly, population stalled, and food reserves
   sometimes reached 0.

The balance update addressed all three problems.

- High taxes impose a −14 satisfaction penalty, reduce reputation, drain
  household savings, and discourage migration. Wealth now affects satisfaction,
  health, and productivity.
- Low taxes encourage growth by improving reputation and appeal to migrants.
- Migration and growth now depend on probabilities influenced by appeal, food
  reserves, satisfaction, reputation, vacant housing, taxes, security, markets,
  and churches. Growth also reflects average winter food reserves.
- Poor dietary variety and inadequate markets, churches, water, or security
  have stronger effects. Theft removes grain from stores. Ignoring events
  and disputes carries a cost.
- The ending no longer triggers automatically on day 29. Relations gained by
  appointing a mayor alone cannot decide the outcome. The game checks when
  the objectives are met or year 2 ends. A faction needs a score of at least
  3 and an outright lead. Ties or insufficient support delay the decision or
  produce a neutral ending.
- Operating costs reflect village size, the mayor’s pay, and public buildings.
  Repairs cost gold and materials.
- The automated policy builds markets and churches, repairs buildings, buys
  during shortages, sells surpluses, and takes out relief loans in emergencies.
- A theocracy scenario and additional indirect benefits give each mayor a
  chance to show their strengths.

The fixed-seed checks produced the following results after the changes.

| Scenario | Main results |
|---|---|
| Marta baseline, 2 years | 13 households, 59 people, 70.0% satisfaction, 12.1 gold in the treasury, self-rule |
| Tobin, 2 years | 12 households, 60 people, 76.8% satisfaction, 31.8 gold in debt |
| Rurik, 2 years | 13 households, 59 people, 67.8% satisfaction, 15.1 gold in debt |
| High taxes, 2 years | 5 households, 23 people, 44.5% satisfaction, 43.9 gold in the treasury |
| Low taxes, 2 years | 17 households, 75 people, 79.7% satisfaction, 32.7 gold in debt |
| Neglect, 2 years | 4 households, 18 people, 57.6% health, 14.9 reputation, neutral ending |
| Marta baseline, 5 years | 14 households, 71 people, 36.9% satisfaction, 19.6 gold in the treasury, 29.5 gold in debt |
| Marta theocracy, 2 years | 15 households, 69 people, Church +5, theocracy |

The detailed reports were recorded at these paths.

- `workspace/proactivity/game-balance-2026-12-22/balance-scenarios.md`
- `workspace/proactivity/game-balance-2026-12-22/balance-fix-report.md`

## 3. Technical checks completed

- Godot 4.8 stable completed a headless import, a headless run, and a
  fixed-frame-rate simulation without script errors.
- `--self-test` covers construction time, households and satisfaction factors,
  crop cycles, rotation, soil depletion, spoilage, storage, bread, planks,
  smithing, hauling, full storage, taxes, migration probabilities, operating
  costs, repairs, faction thresholds, markets, churches, merchants, seed grain,
  hunger, story events, militia, raids, seasonal reports, and a long simulation.
- `--sim-2years` runs the default policy for 2 years.
- `--sim-scenario=<name>` runs one of 8 fixed-seed scenarios covering the
  baseline, all three mayors, high and low taxes, neglect, a 5-year run,
  and theocracy.
- Screenshots at 1280×720 showed no overlap in the main panels.
- The latest package at the time of this report was
  `workspace/your_files/lanh-chua-khong-ngai-balanced.zip`.

## 4. Project structure

- `main.tscn` is the main Node3D scene.
- `scripts/main_3d.gd` contains the entire simulation, UI, camera, and event
  logic in a single prototype script of about 3,555 lines at the time of writing.
- `assets/kaykit/` contains the KayKit Medieval Hexagon Pack under CC0.
- `legacy/` contains the original 2D prototype.
- `DESIGN_ANALYSIS.md` analyzes *Manor Lords* and explains the scope.
- `STORY.md` covers the Chapter 1 storyline.
- `MECHANICS.md` describes the mechanics, formulas, cycles, interactions, and roadmap.
- `README.md` covers setup, controls, systems, and verification commands.

## 5. Current limitations

- nguyxn has yet to playtest on their own computer. Balance checks are limited
  to the self-test and fixed-seed simulations.
- At the end of year 5, the simulated village still faced seasonal hunger,
  36.9% satisfaction, and 29.5 gold in debt. Playtesting will help determine
  whether the pressure feels fair or too punishing.
- Characters still use 3D markers. Character models and animations are pending.
- Saving, loading, audio, a second region or district, and Chapter 2 are pending.
- The simulation does not yet track individual ages, genders, occupations,
  marriages, or inheritance within households.
- Long-distance trade routes, large-scale territorial warfare, multiple
  currencies, banking, and individual retail prices for households are outside
  the current scope.
- The simulation, UI, and events still share one large script. Further additions
  will make it harder to maintain and test.
- The game’s title, storyline, and balance are provisional and may change
  before release.
