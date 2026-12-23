# What The Uncrowned Lord can learn from Manor Lords

Analysis date — December 16, 2026

The aim is to identify design principles for a story-driven indie desktop game
with a complex plot while keeping its content, visuals, and systems original.

## 1. What experience does Manor Lords offer?

Building a medieval settlement is the starting point. The central experience
is taking responsibility for the people who live there.

> A lord receives a small tract of land and must turn a handful of families
> into a self-sustaining community. Surplus goods, trade, and a citizen militia
> then give the lord a chance to compete with rivals for territory.

Three layers of play overlap.

1. **Household survival** depends on housing, food, firewood, markets,
   churches, and satisfaction.
2. **The regional economy** covers resource extraction, production, storage,
   transport, trade, taxes, and settlement specialization.
3. **Politics and warfare** involve territorial claims, relations with
   neighboring lords, militias, mercenaries, and war.

The same villagers work, consume goods, and fight. A costly victory can leave
the village weaker if too many families lose members in battle.

## 2. Five design principles worth adapting

### 2.1. Make families the basic unit of population

Each burgage plot is home to a family. Families have jobs and needs, and
members can be called up for militia duty. Opening another workshop means
moving a family away from another job.

**For this project**, simulate households. A surname, occupation, home,
satisfaction score, and a few relationships can be enough for players to
remember a family. Those details also give stories a chance to emerge from play.

### 2.2. Let the town grow around roads and markets

Roads, markets, and residential plots shape each neighborhood. Plot size and
backyard space influence what a family can produce at home.

**For this project**, a simple version could let players lay roads and mark
residential areas. Houses could appear along the roads, some with a garden,
chicken coop, or small workshop. A town that feels as if it grew over time
matters more here than a historically exact model of every burgage plot.

### 2.3. Give players control over distribution

Goods travel from the worksite to storage, then to the market and finally to
households. Long distances, too few haulers, or a poorly placed market can
stop supplies from reaching families even when the village has plenty in stock.

**For this project**, show villagers walking and carrying goods. Players can
spot a distant field, a pile of wood waiting for a hauler, or a market without
vendors. Watching the village at work teaches players how the system fits together.

### 2.4. Use the seasons to put decisions on a deadline

Winter slows farming, raises demand for firewood and food, and exposes gaps in
preparation. As satisfaction falls, new families stop arriving and growth stalls.

**For this project**, give players different decisions each season. In winter,
should they burn wood to heat homes, save it to build a church, or sell it to
pay taxes?

### 2.5. Show the economic and personal cost of war

Militia members leave village jobs to take up arms. Each casualty costs the
village labor, reduces production, and affects a family that players may know.

**For this project**, even a small skirmish can be memorable when its effects
are visible. After a raid, players should see a workshop standing idle, a
family grieving a relative, and a change in village satisfaction.

## 3. What to leave out at solo-developer scale

- Realistic 3D graphics and detailed terrain simulation.
- Dozens of production chains from the outset.
- Multiple regions, comprehensive diplomacy, and large real-time tactical battles.
- A simulation of every individual in every household.
- Many layers of taxation, trade, and development before the core loop is fun.

New players can find *Manor Lords* slow and difficult to read. This project can
keep the depth while making causes and consequences easier to see through early
warnings, short-term goals, named characters, and story choices tied directly
to the economy.

## 4. An original direction for The Uncrowned Lord

### Premise

You are the steward of a border village after a civil war. The former lord
has disappeared, the deed granting his title has burned, and three powers
claim the land.

- The old noble house wants to restore feudal rule.
- The Church wants to turn the village into an ecclesiastical estate.
- The Village Council wants self-rule.

Population growth is only part of the challenge. Every building, tax, and
battle shifts the balance of power.

### Core loop

1. Build homes to attract families.
2. Assign households to farming, logging, quarrying, markets, and services.
3. Build up a surplus before winter.
4. Spend village resources to resolve political and story events.
5. Expand into settlements with their own specialties.
6. Use the militia, diplomacy, or political marriages to gain control of the region.

### How the design differs from Manor Lords

- A campaign with a defined storyline guides play beyond the sandbox.
- Mayors, heads of households, and envoys have secrets, relationships, and ambitions.
- Political choices reshape the map. Villages may be abandoned, the Church may
  claim land, or a single family may gain control of the market.
- A smaller scale makes the consequences for individual people easier to see.
- The three political paths lead to feudal rule, theocracy, or self-rule.

## 5. Scope of the original prototype, “The First Village”

The prototype tests one question.

> Is it fun and tense to grow a settlement from 5 families to 12 before winter?

### Included in the prototype

- A 2D map with camera panning and zooming.
- 5 named families at the start, with villagers who walk to work.
- Houses, logging camps, fields, quarries, markets, churches, and roads to build.
- Wood, food, stone, and gold.
- Automatic labor assignments with manual staffing adjustments for a selected building.
- Days, seasons, food and firewood consumption, and satisfaction.
- New families arriving when homes are available and the village is appealing enough.
- An envoy demanding taxes, with three possible responses.
- A raid warning and a button to mobilize the militia.
- The goal of reaching 12 families and building a church.

### Outside the initial scope

- Multiple regions or districts.
- Full diplomacy.
- Battles with direct control over individual units.
- Long production chains.
- Saving, loading, audio, and final artwork.

## 6. Prototype evaluation criteria

The prototype succeeds if, within 15–20 minutes, players can do the following.

- Understand why they need more housing, food, and labor without a lengthy guide.
- Watch villagers carry goods and recognize transport or staffing bottlenecks.
- Face at least one difficult choice involving growth, winter reserves, and politics.
- Remember at least one family or event from the session.
- Want to keep playing to unlock a second region.

## References

- [Official Manor Lords Steam page](https://store.steampowered.com/app/1363080/manor_lords/)
- [Analysis of the household, seasonal, and distribution loops](https://teemo.dev/game-design/manor-lords/systems/core-loop/)
