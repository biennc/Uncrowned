# The Uncrowned Lord — 3D Hex Prototype

In this Godot 4.8 prototype, you guide a handful of families through their first
winter and decide who will rule the village. Families work the land and carry
what they produce to the storehouse. The food and gold you spend on political
bargains come out of the same reserves that keep those families alive.

The design draws on *Manor Lords*. The 3D hex grid uses the **KayKit Medieval
Hexagon Pack** (CC0). The original 2D prototype is still available for reference.
Open `legacy/legacy_2d.tscn` in the editor and press **F6** to run it.

## Development priorities

Improve **3D detail and performance together** in the playable village first.
Start with the fields, granary and villagers. Compare the same views and
frame times in small and grown villages before extending the art across the map.

Then deepen the story, vary the mechanics and expand the world. Consider
what brings someone back to their village tomorrow and what makes a fresh
run worth playing. Optional secrets can reward exploration.

Follow the [project rules](AGENTS.md) and [roadmap](INCOMING.md) when planning
and reviewing changes.

## Open the project

1. Install the standard edition of Godot 4.8 stable. The project does not require .NET or C#.
2. Open Godot and select **Import**.
3. Select `project.godot` in this folder.
4. Click **Play** to run the project, or open `main.tscn` and press **F6** to run the 3D hex scene.

## Prototype objectives

- Grow the village to **12 families**.
- Build a **small church**.
- Stockpile at least **60 food** and **60 wood** for winter, which begins on day 22.
- Appoint one of three candidates as mayor and balance your relations with
  House Alder, the Church, and the Village Council.
- Respond to the Alder envoy’s tax demand on day 3, uncover the mayor’s secret
  around day 7, and prepare for a raid announced on day 9 that strikes on day 11.
  Consider the Church’s offer and the Council’s demand for self-rule around day 19.
- Chapter 1 can end when you meet the objectives or at the end of year 2
  (day 57). A faction must have a relations score of at least 3 and lead both
  rivals outright to secure a feudal, theocratic, or self-governing ending.
  Otherwise, the decision is deferred or the village remains neutral. You can
  keep playing after the chapter ends.

## Controls

- **WASD or arrow keys** move the camera.
- **Right-drag** rotates the camera. **Middle-drag** pans across the map.
- **Scroll** to zoom.
- **Left-click** to select a building or place one on a hex. Green marks a
  valid site. Red marks an invalid site and the game explains why.
- **Esc or right-click** cancels build mode.
- **Space** pauses or resumes play. **1 / 2 / 3** set the speed to 1× / 2× / 4×.

## Implemented systems

See `MECHANICS.md` for formulas, update cycles, and how the systems interact.

- **Households** track members, workers, social class, land rights, skills,
  health, satisfaction, wealth, fatigue, illness, and injuries. Village
  satisfaction averages the household scores. The right panel breaks down
  the factors behind that average.
  When workers reach their assigned sites, farmers hoe the soil in spring
  and tend growing crops. Woodcutters split logs while timber is available
  near the camp. Pausing the game freezes the stroke.
- **Land and weather** vary across the map and through the seasons. Each hex
  has its own fertility. Fields are sown in spring, harvested in autumn, and
  left fallow in winter. Repeated planting exhausts the soil. Weather forecasts
  help you plan. Forests regrow, while stone deposits eventually run out.
- **Food stores** track grain, bread, and other foods that add variety to the
  diet. Storage space is limited. Granaries reduce losses to rodents and mold.
- **Production and construction** include a bakery, a barn and garden, a
  carpenter’s workshop for planks, a smithy for tools and weapons, wells, and
  watchtowers. Tools wear out and workers learn their trades. Construction
  takes time and labor. Buildings deteriorate and can be repaired.
- **Transport and distribution** depend on workers hauling inputs from the
  storehouse and finished goods back from worksite stockpiles. Roads, rain,
  and snow affect travel time. Market access depends on distance. Warnings
  identify the causes of supply bottlenecks.
- **Finance and trade** keep the treasury separate from household wealth.
  Low, medium, and high taxes change satisfaction by +4, −3, and −14 respectively.
  They also affect reputation, household wealth, and the village’s appeal to
  migrants. Operating costs scale with village size and public buildings.
  Repairs cost gold and materials. Markets collect fees, prices respond to
  supply and demand, and a traveling merchant visits at the end of each season.
  The friendliest faction can lend emergency funds. The Chapter 1 ending may
  impose a tithe or a feudal levy.
- **Migration and population growth** depend on the village’s appeal and its
  winter reserves. Seed grain is protected. Fallow rotation and manure restore
  fertility.
- **Village life** includes public order, crime, disputes over land and water,
  church festivals, reputation, and seasonal reports.
- **Militia and raids** draw workers away from their families. Mobilized
  villagers need food, weapons, and training. Raiders target wealthy or poorly
  defended villages. Casualties affect the households that sent people to
  fight. You can ransom prisoners, hand them over to Alder, or settle them as
  tenant farmers.
- **The mayor** walks the village after appointment. Look for Marta's white
  coif and ledger, Tobin's feathered hat and satchel, or Rurik's crested
  helmet. All three wear a purple mantle and gold badge. See [Chapter 1](STORY.md).

## Project structure

- `main.tscn` and `scripts/main_3d.gd` contain the current 3D hex prototype.
  The main script handles the simulation, UI, camera and events.
- `scripts/village_terrain.gd` batches the ground and water tiles.
  `scripts/settler_presentation.gd` animates the households and mayor using
  distance walked. The work poses follow the simulation clock. Households
  and the mayor share the grid in `scripts/village_paths.gd`.
  Visible detours and stops leave trip timing and patrol decisions unchanged.
  `scripts/harvest_presentation.gd` shows crop growth, grain left on the field
  and one round trip for the first field that delivers grain each day.
  The daily simulation handles the entire transfer, including partial loads.
- `legacy/legacy_2d.tscn` and `legacy/main_2d.gd` contain the original 2D prototype.
- `assets/kaykit/` contains the KayKit Medieval Hexagon Pack 1.0 under **CC0**.
  Commercial use is permitted and attribution is optional. See
  `assets/kaykit/LICENSE-KayKit.txt` and the original pack at
  https://kaylousberg.itch.io/kaykit-medieval-hexagon
- `DESIGN_ANALYSIS.md` examines *Manor Lords* and explains the prototype’s scope.
- `MECHANICS.md` documents the simulation, formulas, and update cycles.
- `STORY.md` covers the Chapter 1 cast, three factions, events, and three faction endings.
- The [Three.js harvest preview](tools/harvest/README.md) includes an offline
  scene and the generator for the game models in `assets/harvest/`.

## Optional quick checks

After importing the project, run these commands from its root with the Godot
4.8 executable on your path. The headless checks cover farm transport,
household movement, work poses and the mayor. The other commands run camera sweeps in
a 1280×720 window at 1× and 4×.

```sh
godot --headless --path . --script tools/check_harvest.gd
godot --headless --path . --script tools/check_village_paths.gd
godot --headless --path . --script tools/check_work.gd
godot --headless --path . --script tools/check_mayor.gd
godot --path . --disable-vsync --resolution 1280x720 --script tools/village_bench.gd
godot --path . --disable-vsync --resolution 1280x720 --script tools/village_bench.gd -- --crops
```

The movement check samples 16 game seconds on days 1, 15, 57 and 71 at
both speeds. It counts villagers inside building cores and pairs closer
than 0.28 world units on each frame. It also checks arrival timing, changes
of assignment, militia, new construction and immigration. To measure an
older imported checkout, point `--path` at it, pass the absolute path of
the new check to `--script` and append `-- --measure-only`.

The work check follows the five starting households at both speeds. It
checks that feet stay planted, tools reach the ground or chopping block
and workers put tools away when they leave, change roles or muster.

The mayor check tests all three appointments, mesh reuse, patrol timing,
pause and rerouting after construction. On the same days and speeds it
checks clearance from buildings and counts close passes with households.

Add `-- --captures=<absolute-directory>` to the default sweep to save matching
views. The default days are 1, 15 and 57. The crop sweep covers days 14, 70
and 71. Compare repeated `VILLAGE_BENCH` rows using the [P0 protocol](INCOMING.md).
Each row times 100 rendered frames after 24 warm-up frames, with a fixed
1/60-second simulation step before the speed multiplier. The scene load time
and peak Godot allocator usage are process-wide. Use one first-frame sample
and the final peak from each launch.

The following options run against the game scene directly.

- `-- --self-test` checks construction time, households, satisfaction factors,
  crops, rotation, soil depletion, spoilage, storage, bread, planks, smithing,
  hauling, full storage, taxes, migration probabilities, operating costs,
  repairs, faction thresholds, markets, churches, merchants, seed grain,
  hunger, story events, militia, raids, seasonal reports, and a long simulation.
  It prints `SELF_TEST_OK` and exits on success.
- `-- --sim-2years` simulates 56 days (2 years) using the default management
  policy. It prints weekly figures and `SIM_2YEARS_OK`.
- `-- --sim-scenario=<name>` runs a fixed-seed scenario. Available names are
  `baseline_marta_2y`, `tobin_2y`, `rurik_2y`, `tax_high_2y`, `tax_low_2y`,
  `neglect_marta_2y`, `baseline_marta_5y`, and `theocracy_marta_2y`.
- `-- --screenshot` captures the village overview.
- `-- --screenshot-policy` captures the policy, market, and merchant panel.
- `-- --screenshot-mayor` captures the mayor selection panel.
- `-- --screenshot-event` captures the Alder envoy event.
