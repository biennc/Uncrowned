# The Uncrowned Lord — Simulation mechanics

This document describes the simulation in `scripts/main_3d.gd`. The village is
set in medieval Europe between the 12th and 14th centuries. You serve as steward
in place of a missing lord, working with a mayor and three factions — House
Alder, the Church, and the Village Council. This guide covers the simulation
and leaves graphics aside. Players should be able to trace every outcome to
something that happened in the village.

## Calendar and daily cycle

- A year lasts 28 days. Spring, summer, autumn, and winter each last 7 days.
  At 1× speed, a day takes 18 seconds. The compressed calendar lets players
  sow, harvest, stockpile supplies, and survive winter in a single session.
- Households work → goods accumulate at worksites → workers haul goods to the
  storehouse → the storehouse and market supply households → families eat,
  heat their homes, and drink → health and satisfaction change → migration,
  taxes, and public order respond → political decisions reshape the economy.
- Daily updates run in this order — weather → construction and repairs →
  farming → regrowth and spoilage → household consumption → economy and taxes
  → security and society → population → events.

## Households

Each household has 3–6 members on arrival. The simulation tracks its workforce,
social class (free peasants, tenant farmers, artisans, merchants, or clergy),
land rights, skills in each trade (0–100%), health, satisfaction, wealth,
fatigue, illness, injuries, days spent hungry or cold, and which needs are met.

- **Staple food.** Each person eats 0.11 units per day, taking bread before grain.
- **Dietary variety.** Each person needs 0.035 units of other foods per day.
  A monotonous diet lowers satisfaction and health even when calories suffice.
- **Firewood.** Each person uses 0.025 units per day, rising to 0.075 in winter.
- **Water.** Access is good within 2 hexes of a well, fair up to 4 hexes away,
  and poor beyond that.
- **Market access.** Without a market, the access multiplier is just 0.15.
  Families near a market receive goods more reliably than distant ones, even
  when the storehouse is full. A missing market or church and a poor diet
  gradually reduce satisfaction, health, and productivity. Illness, theft,
  and departures become more likely.
- **Satisfaction.** Each household moves toward a target based on staple food,
  dietary variety, firewood, water, market and church access, security, taxes,
  the mayor, militia service, and the lingering effects of events. Village
  satisfaction is the mean of all household scores. The right panel shows
  how each factor contributes.
- **Health.** The target depends on food, dietary variety, water, firewood,
  and household wealth. Severe dietary shortages and the absence of a market
  or church each carry a penalty. Poor health raises the risk of illness,
  reduces available labor, and slows travel.
- **Immigration.** The village’s appeal ranges from 0 to 100. It reflects
  satisfaction, reputation, food reserves, security, markets, churches, taxes,
  average household wealth, public order, debt, and Tobin’s influence. Every
  2 days, the arrival probability is `clamp((appeal − 45) / 65, 2%, 75%)`.
  Newcomers still need a completed, vacant house. Low taxes add 14 points of
  appeal and high taxes subtract 22.
- **Departures.** Families may leave if village or household satisfaction
  falls too low, or if high taxes leave them poor and unhappy. At least 3
  households remain.
- **Year-end growth.** Health, average winter food reserves, taxes, and
  household wealth determine the chance of growth. A struggling household
  may lose a member.

## Land, farming, weather, and natural resources

- Each hex starts with 55–95% fertility. Fields track their own fertility.
- Workers sow in spring using 6 units of seed grain, tend crops in summer,
  harvest in autumn, and leave fields fallow in winter. Harvest yield ≈
  135 × fertility × crop growth × labor efficiency × field staffing factor.
  Farmers gradually haul the harvest from the field stockpile to the
  storehouse. The village reserves 6 units of seed grain per field. Households,
  bakeries, and merchants cannot consume or sell that reserve.
- Consecutive planting reduces fertility by 0.10 + 0.03 × consecutive years
  of cultivation. Fields recover 0.045 once each winter. Manure from a barn
  adds 0.03. Leaving a field fallow for an entire year restores another 0.08
  and resets the consecutive planting count.
- Daily weather varies by season. A forecast shows tomorrow’s conditions.
  Spring and summer rain helps grain grow but turns roads to mud. Drought
  sharply reduces yields. Storms and heavy rain slow harvesting and building
  and increase spoilage. Frost and snow slow travel and construction.
- Each forest hex holds 160–240 units of wood and regrows 2.4 units per day
  in spring and summer or 0.8 in autumn and winter. Overcutting can exhaust
  all the woodland around a logging camp.
- Mountain deposits contain 180–320 units of stone and yield some ore.
  Quarrying slows as the deposit runs out.

## Production, labor, and construction

Players can build houses, logging camps, fields, mills and bakeries, barns
and gardens, carpenter’s workshops, smithies, granaries, wells, quarries,
markets, churches, watchtowers, and roads.

- A mill and bakery turn 4 grain into about 5 bread, depending on efficiency.
  Bread spoils quickly.
- A barn and garden provide dietary variety. Livestock need grain in winter.
- Carpenters turn wood into planks. Smiths use ore and wood for charcoal to
  make tools and weapons.
- Enough tools for at least 60% of households raise productivity by 18%.
  Fewer than 2 tools cut it by 22%. Tools wear out with use.
- Labor efficiency depends on skill, household workforce, health, fatigue,
  building condition, tools, illness, injuries, and militia service.
- Workers improve with practice. Switching to an unfamiliar trade increases
  fatigue, as do sowing and harvest seasons.
- Construction requires workers and takes 2 worker-days for a house, 5 for a
  church, and 0.5 for a road. Materials leave the storehouse as work begins.
  Rain, storms, and snow delay progress. Wood/stone costs are 18/5 for a
  bakery, 22/8 for a market, 35/15 for a church, and 15/10 for a smithy.
- Buildings deteriorate with age, weather, and use. Condition below 45%
  triggers a warning. Poor condition reduces efficiency, and neglected homes
  lower satisfaction. Repairs cost 2 gold in wages plus 2 planks or 4 wood.

## Hauling and storage

- Finished goods wait at the worksite. A household can carry up to
  5 + 1.5 × its number of workers per trip to the storehouse. Excess goods
  remain at the site.
- Before production begins, workers must bring inputs from the storehouse.
  Bakeries need grain, carpenters need wood, smithies need ore and wood, and
  livestock need feed.
- The central storehouse holds 420 units. Each granary adds 260 units of
  capacity and reduces spoilage to 45% of the usual rate. When storage fills
  up, goods wait at worksites and the panel explains the delay.
- Daily spoilage rates are 0.6% for grain, 4% for bread, and 3% for other
  foods. Rain increases losses by 50%.
- Completed roads increase walking and hauling speed by 45%. Rain, storms,
  snow, and illness slow workers down.

## Economy, taxes, merchants, and debt

- The treasury is separate from household wealth. Household taxes, market
  fees, and surplus sales bring in gold. Expenses include operations, repairs,
  events, relief, diplomatic gifts, debt payments, and the levy under feudal rule.
- Daily administration costs 0.04 gold per household. The mayor earns 0.15.
  Storehouses, markets, churches, granaries, watchtowers, wells, and roads
  add upkeep. Marta cuts the total by 20%. These costs curb gold accumulation
  as the village grows.
- Daily household tax equals the tax rate × household size × social class
  multiplier, capped by household wealth. Low, medium, and high rates are
  0.008, 0.020, and 0.042. Their satisfaction modifiers are +4, −3, and −14.
  High taxes cost 0.12 reputation per day and 22 points of appeal. They drain
  household wealth, affecting productivity, health, and migration. Low taxes
  add 0.06 reputation per day and 14 points of appeal, and allow families to save.
- Wealth affects household satisfaction, health, and productivity. Household
  income combines base earnings, work, market activity, and Tobin’s bonus.
- With adequate reserves, the market sells surplus bread and other foods.
  It collects 0.05 gold per household per day. Tobin multiplies fees by 1.5
  and raises sale prices by 25%. Prices respond to supply and demand. Tobin
  also negotiates lower purchase prices and higher sale prices.
- A traveling merchant visits for 2 days at the end of each season. The
  village can buy up to 30 grain if it can afford it. Automatic purchases
  keep some gold in reserve. Sales protect both the safety stock and seed
  grain. When food is critically low, the automated policy borrows from the
  friendliest faction to buy grain.
- If the treasury falls below zero, the village borrows from the friendliest
  faction at 0.4% daily interest. Repayment starts automatically above 45 gold.
  Warnings show outstanding debt. Theocracy brings a grain tithe and feudal
  rule a periodic gold levy. Completing a market grants 2 reputation.
  Completing a church grants 1 point with the Church and 3 reputation.

## Society, religion, and public order

- Social class follows occupation. The building panel identifies common land,
  the lord’s land, and Church land. Tenure affects taxes and disputes.
- Staffed watchtowers, militia training and mobilization, and relations with
  Alder determine security. Satisfaction, security, Council relations, and
  hunger determine public order.
- Low public order can lead to theft from food stores or disputes over land
  and water. Impose a fine, use grain to provide relief or mediate, or ignore
  the problem and lose public order and reputation. Rurik improves security
  and order while reducing theft, disputes, and reputation loss.
- A church holds a festival at the start of each season, spending a little
  food to raise morale. Church events cover relief and tithes. Reputation
  affects migration and raids.

## Militia and raids

- Only households with enough healthy workers can join the militia.
  Mobilization takes workers away from seasonal tasks, consumes food daily,
  increases fatigue, and improves training.
- Defense depends on mobilized households, weapons (capped by the number of
  militia households), training, watchtowers, security, Rurik, and fatigue.
- Wealth attracts stronger raiders. Reputation and Alder’s protection weaken
  them. After a victory, ransom captives, hand them to Alder, or take them
  on as tenant farmers. After a defeat, the margin of defeat determines how
  much food and gold the village loses. Militia families may suffer injuries
  or deaths. If the village mounts no defense, frightened households may flee.

## Interface and reports

- The top bar shows year, day, season, weather, forecast, resources, and treasury.
- The scrollable right panel shows objectives, satisfaction and its causes,
  days of food left, storage, health, income and expenses, debt, reputation,
  public order, security, warnings and their causes, taxes, prices, merchant
  activity, the mayor, factions, and the journal. Selecting a building shows
  workers and skills, stockpiles, inputs, land, upkeep, and reasons for delays.
- The end-of-season report and the Report button show harvests, spoilage,
  taxes, income and expenses, migration, births, deaths, and faction relations.

## Starting conditions and balance checks

The village starts with 5 households (about 19 people), 90 wood, 8 planks,
25 stone, 4 ore, 75 grain, 18 bread, 14 units of other foods, 6 tools,
2 weapons, and 35 gold. It has a storehouse, 5 houses, a logging camp,
2 fields, a well, a barn and garden, and roads. The target of 12 households,
a church, at least 60 food, and at least 60 wood remains attainable. Winter
puts real pressure on food and firewood. A good harvest and careful storage
can see the village through.

The main balance check is an automated 2-year (56-day) simulation. The default
policy prioritizes a market, quarry, church, and bakery as the village grows.
It adds fields as the population rises, rotates fallow land, builds a second
logging camp or a smithy when wood or tools run low, repairs buildings, buys
supplies during shortages, sells surpluses, and mobilizes before raids. See
the README for instructions. The chapter ending is evaluated only when the
objectives are met or year 2 ends on day 57. A faction must score at least 3
and lead outright. Otherwise, the outcome is deferred or neutral. Play continues.

## Systems left for later

- Individual ages, genders, and occupations within households, marriage,
  and inheritance are outside the current simulation.
- A second region or district, long-distance trade routes, and large-scale
  territorial warfare are still ahead. Raiders and Alder supply the military
  pressure in Chapter 1.
- The economy has a single currency and no banks or individual retail prices
  for households. Current prices cover surplus sales and merchant trades.
- Saving and loading are pending. The existing systems provide a foundation
  for Chapter 2 while preserving the core loop.
