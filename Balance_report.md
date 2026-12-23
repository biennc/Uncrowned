# The Uncrowned Lord — Balance report (December 22, 2026)

This update addresses all 3 issues in `balance-scenarios.md` and leaves the
visuals unchanged. Each scenario ran in a separate headless Godot 4.8 process
with the fixed seed `20261216`. The original figures come from the stress test.
The new figures come from rerunning the same 7 scenarios and adding
`theocracy_marta_2y`.

## Changes by issue

### 1. Tax rates now involve real trade-offs

- Low, medium, and high taxes change satisfaction by **+4**, **−3**, and
  **−14** respectively. The previous high-tax penalty was −8.
- Low taxes add 0.06 reputation per day. High taxes cost 0.12 per day.
  After day 21, a village without a church loses another 0.04 per day.
- Household wealth affects satisfaction, health, and productivity. Lower
  household earnings now allow high taxes to drain savings. Poor, unhappy
  households under high taxes may leave.
- The village’s appeal to migrants ranges from 0 to 100. Low taxes add 14
  points and high taxes subtract 22. Other factors include satisfaction,
  reputation, food reserves, security, markets, churches, household wealth,
  public order, and debt. Every 2 days the probability of an arrival is
  `clamp((appeal − 45) / 65, 2%, 75%)`. A vacant home is still required.
  Population growth also takes average winter reserves into account.

### 2. Neglect has consequences, and the simulations now cover trade, the Church, and theocracy

- Dietary variety, markets, churches, water, and security carry more weight
  in satisfaction and health. Without a market, the access factor falls from
  0.35 to 0.15. Neglected housing lowers satisfaction. A poor diet over time
  increases illness. Thieves take grain from stores. Ignoring disputes has
  consequences, and ignoring story events can cost faction support,
  reputation, or mayoral loyalty.
- The chapter no longer ends automatically on day 29. The game checks the
  ending when the objectives are met or year 2 ends on day 57. A faction
  needs a relations score of **at least 3** and an outright lead. Otherwise
  the decision is deferred or the village receives the neutral ending,
  “The Village Answers to No One.” Play can continue.
- Completing a church grants +1 Church relations and +3 reputation. A market
  grants +2 reputation and +5 loyalty for Tobin. A watchtower grants +5
  loyalty for Rurik.
- Rurik adds 12 security and 6 public order, reduces theft and disputes, and
  gradually improves reputation. Tobin raises market sale prices by 25% and
  fee revenue by 50%, secures better merchant terms, and boosts household
  income and appeal to migrants. Marta adds 3 satisfaction and cuts operating
  costs by 20%.
- The automated policy builds a market at 6 or more households, a quarry at
  7, and a church and bakery at 8. It adds fields as the population grows,
  keeps spare housing, builds a second logging camp, and adds a smithy when
  tools run low. It repairs buildings, buys supplies during shortages while
  keeping a gold reserve, borrows in emergencies, sells surpluses, and
  mobilizes before raids. The `church` event profile tests the theocracy ending.

### 3. Long-term gold and population trends

- Daily costs in gold include 0.04 per household for administration, 0.15 for
  the mayor, 0.08 per storehouse, 0.12 per market, 0.10 per church, 0.06 per
  granary, 0.15 per watchtower, 0.03 per well, and 0.01 per road hex. Marta
  reduces the total by 20%. Repairs cost 2 gold plus materials.
- Migration and population growth now use probabilities that vary with
  village conditions, as described above.
- The village protects 6 units of seed grain per field from consumption and
  sale. Fields rest after at least 2 consecutive years of cultivation.
  Manure and winter soil recovery apply once per winter, correcting a daily
  recovery bug. Forests regrow faster, logging camps produce more, and winter
  firewood demand is 0.075 units per person per day. Building costs fell
  moderately for bakeries, markets, churches, and smithies. Slightly higher
  spoilage limits the accumulation of surplus food.
- The village can buy up to 30 grain from a merchant, subject to available
  funds. The policy buys below 20 days of food and sells above 160 grain.
  With less than 10 days of food and little gold, it borrows 15 gold from
  the friendliest faction.

## End-of-run results before and after the changes

Each result lists households / population / satisfaction / days of food /
treasury in gold. Debt is shown separately in gold.

| Scenario | Before | After | Ending after changes |
|---|---|---|---|
| Baseline Marta 2y | 13 / 64 / 57.2% / 21.6 / 82.2 | **13 / 59 / 70.0% / 4.5 / 12.1** | Self-rule |
| Tobin 2y | 14 / 62 / 52.7% / 18.6 / 95.5 | **12 / 60 / 76.8% / 16.1 / 11.2** (31.8 debt) | Self-rule |
| Rurik 2y | 12 / 56 / 51.4% / 19.7 / 81.9 | **13 / 59 / 67.8% / 4.9 / 10.9** (15.1 debt) | Self-rule |
| High taxes 2y | 13 / 66 / 50.9% / 23.3 / 134.6 | **5 / 23 / 44.5% / 27.5 / 43.9** | Self-rule |
| Low taxes 2y | 13 / 64 / 60.2% / 21.6 / 53.9 | **17 / 75 / 79.7% / 9.2 / 10.8** (32.7 debt) | Self-rule |
| Neglect 2y | 5 / 23 / 56.5% / 51.6 / 55.9 | **4 / 18 / 50.5% / 21.7 / 29.0** | Neutral |
| Baseline Marta 5y | 13 / 64 / 52.0% / 9.2 / 193.0 | **14 / 71 / 36.9% / 0.7 / 19.6** (29.5 debt) | Self-rule |
| Theocracy Marta 2y (new) | — | **15 / 69 / 73.5% / 8.2 / 11.4** | **Theocracy** |

Every managed scenario built 1 market and 1 church and traded with the
merchant (2–5 trades in 2 years and 15 trades in 5 years). The neglected
village had 0 markets, 0 churches, and 0 trades. Health was 57.6%, reputation
was 14.9, and relations were Alder −2, Church −1, Council −1. The theocracy run
ended with Church +5, Alder +2, and Council −2. Final daily operating costs
ranged from 0.95 to 1.19 gold for 12–17 households, with Marta the least
expensive. The neglected village of 4 households spent 0.37 gold per day.

## Five-year baseline by year after the changes

| Year | Households | Population | Satisfaction (%) | Health | Food (days) | Treasury | Debt | Reputation |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 7 | 27 | 77.7 | 88.0 | 35.1 | 18.9 | 0.0 | 66.9 |
| 2 | 13 | 59 | 70.0 | 80.3 | 4.5 | 12.1 | 0.0 | 83.6 |
| 3 | 14 | 66 | 66.7 | 78.7 | 7.4 | 18.1 | 33.2 | 89.0 |
| 4 | 14 | 70 | 65.8 | 66.8 | 15.5 | 11.9 | 26.4 | 92.8 |
| 5 | 14 | 71 | 36.9 | 59.1 | 0.7 | 19.6 | 29.5 | 99.1 |

## Results against the criteria

- **High taxes** left satisfaction at 44.5% (below 45%) and the village at
  5 households (at most 11). The treasury held 31.8 more gold than the
  baseline. The scenario met 2 of 3 secondary criteria, with only 1 required.
  Appeal was 25.6 against 47.5 in the baseline, and reputation was 47.5
  against 83.6. The village could afford neither a market nor a church.
- **Low taxes** produced 17 households against 13 in the baseline (**+4
  households**) and 75 people against 59. Satisfaction reached 79.7% and
  reputation 97.1. This growth came at the cost of low cash reserves and debt.
- **Neglect** left 4 households and 18 people, a loss of 1 household.
  Satisfaction fell to 50.5%, health to 57.6%, and reputation to 14.9.
  The village ended neutral and performed well below the baseline. It still
  held 21.7 days of food because 2 fields more than fed its small population.
  That result made sense for a small village, so it was left unchanged.
- **Markets, churches, merchants, and theocracy** all appeared in the standard
  simulations. The theocracy run reached +5 Church relations.
- **Long-term performance** improved. The treasury ended year 5 at 19.6 gold,
  down from 193.0, and stopped growing linearly. Population rose from 59 to
  71 between years 2 and 5. Food reserves bottomed out at 0.7 days and never
  reached 0 thanks to food purchases and relief loans (15 trades). Seasonal
  hunger remained a problem at the end of year 5, with 36.9% satisfaction and
  29.5 debt. The policy still stores too little food for 71 people. A player
  who adds fields and granaries should be able to improve on this result.

## Technical verification

- `--self-test` returned **SELF_TEST_OK**. Expanded coverage includes taxes,
  migration probabilities, operating costs, repair wages, faction thresholds
  and ties, markets, churches, merchants, and seed grain.
- Headless import, a 300-frame headless run, and 3,600 frames at a fixed
  30 fps completed without errors.
- `--sim-2years` returned **SIM_2YEARS_OK** with 13 households, 59 people,
  and 70.0% satisfaction.
- The 1280×720 UI screenshot (`--screenshot-policy`) showed no overlap.
  The panel showed medium taxes, operating costs of 0.50 gold per day,
  and a migration appeal score of 69.
- The `SIM_DAY` debug output now uses the correct fertility scale (0.01).
- `MECHANICS.md`, `STORY.md`, and `README.md` were updated to match the code.

## Remaining limitations

- Balance checks so far cover fixed-seed simulations and the self-test.
  nguyxn has yet to play this build on their own machine. Playtesting is
  still needed to judge the pace of year-end hunger and the burden of relief debt.
- Characters still use 3D markers. Saving, loading, audio, a second region,
  and Chapter 2 are pending. The simulation and UI still share one prototype script.
