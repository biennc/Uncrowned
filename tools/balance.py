"""Run independent Godot scenarios and write a paired multi-seed balance report."""
import csv
import json
import math
import statistics
import subprocess
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BASELINE = 'baseline_marta_2y'
SCENARIOS = [BASELINE, 'tobin_2y', 'rurik_2y', 'tax_high_2y', 'tax_low_2y',
             'neglect_marta_2y', 'baseline_marta_5y', 'theocracy_marta_2y',
             'farm_2y', 'trade_2y', 'military_2y', 'seasonal_tax_2y',
             'alder_2y', 'council_2y', 'novice_2y']
COUNTS = 'simulated_days families population min_families hungry_days cold_days'.split()
METRICS = COUNTS + ('approval min_approval food_days min_food_days avg_health '
                    'min_happiness gold max_gold debt max_debt reputation order '
                    'security family_wealth_total merchant_trades max_backlog').split()
WINTER = 'first_winter_survived'
MARKER = 'SIM_SCENARIO '
TIMEOUT = 180


def parse_result(stdout, scenario, seed):
    lines = [s[len(MARKER):] for s in stdout.splitlines() if s.startswith(MARKER)]
    if len(lines) != 1:
        raise ValueError(f'Expected one SIM_SCENARIO line, received {len(lines)}')
    row = json.loads(lines[0])
    if not isinstance(row, dict) or row.get('scenario') != scenario:
        raise ValueError('Unexpected scenario')
    if type(row.get('seed')) is not int or row['seed'] != seed:
        raise ValueError('Unexpected seed')
    for key in METRICS:
        value = row.get(key)
        if type(value) not in (float, int) or not math.isfinite(value):
            raise ValueError(f'Missing or invalid metric {key}')
        if key in COUNTS and (value < 0 or int(value) != value):
            raise ValueError(f'Invalid count for {key}')
    if type(row.get(WINTER)) is not bool or not isinstance(row.get('ending'), str):
        raise ValueError('Invalid first_winter_survived or ending value')
    days = 140 if scenario.endswith('_5y') else 56
    if row['simulated_days'] != days or max(row['cold_days'], row['hungry_days']) > days:
        raise ValueError('Invalid simulated day count')
    if row['max_backlog'] < 0:
        raise ValueError('Negative max_backlog')
    json.dumps(row, allow_nan=False)
    return row


def _simulate(engine, scenario, seed):
    args = [str(engine), '--headless', '--path', str(ROOT), '--',
            f'--sim-scenario={scenario}', f'--seed={seed}']
    try:
        proc = subprocess.run(args, cwd=ROOT, capture_output=True, encoding='utf-8',
                              errors='replace', timeout=TIMEOUT)
        errors = [s for s in (proc.stdout + '\n' + proc.stderr).splitlines()
                  if s.lstrip().startswith(('SCRIPT ERROR:', 'ERROR:'))]
        if proc.returncode or errors:
            details = errors or [proc.stderr or proc.stdout]
            raise ValueError(f'Godot exit={proc.returncode} {details[0][:600]}')
        return parse_result(proc.stdout, scenario, seed)
    except (ValueError, OSError, OverflowError, subprocess.TimeoutExpired) as exc:
        return dict(scenario=scenario, seed=seed, error=str(exc), command=args)


def _stats(values):
    return dict(mean=statistics.mean(values), median=statistics.median(values),
                min=min(values), max=max(values), stddev=statistics.pstdev(values))


def _summary(rows, baseline):
    pairs = [(r, baseline[r['seed']]) for r in rows if r['seed'] in baseline]
    summary = dict(n=len(rows), pairs=len(pairs),
                   endings=dict(Counter(r['ending'] for r in rows)))
    if rows:
        summary['metrics'] = {k: _stats([int(r[k]) if k == WINTER else r[k] for r in rows])
                              for k in METRICS + [WINTER]}
    if pairs:
        summary['delta'] = {k: _stats([r[k] - b[k] for r, b in pairs])
                            for k in METRICS + [WINTER]}
    return summary


def _notable(rows):
    if not rows:
        return []
    flags = {r['seed']: [] for r in rows}
    for row in rows:
        if not row[WINTER]:
            flags[row['seed']].append('did not survive the first winter')
    for key, select in [('min_food_days', min), ('min_approval', min),
                        ('hungry_days', max), ('cold_days', max),
                        ('max_debt', max), ('max_backlog', max)]:
        extreme = select(rows, key=lambda r: r[key])
        if select == max and not extreme[key]:
            continue
        flags[extreme['seed']].append(f'{key}={extreme[key]:g}')
    return [dict(scenario=r['scenario'], seed=r['seed'], reasons=flags[r['seed']])
            for r in rows if flags[r['seed']]]


def _report(data):
    lines = ['# Balance Lab', '', f"{len(data['runs'])} valid runs, {len(data['errors'])} errors.",
             'Values are averages across valid runs. Hunger and cold each count at most once per day if any household is affected. Backlog measures the peak quantity of goods waiting at worksites.', '',
             '| Scenario | Runs | Winter survival | Population | Satisfaction | Food (days) | Gold | Debt | Hunger days | Cold days | Peak backlog |',
             '|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|']
    fields = ['population', 'approval', 'food_days', 'gold', 'debt',
              'hungry_days', 'cold_days', 'max_backlog']
    for name, s in data['summary'].items():
        if s['n']:
            m = s['metrics']
            values = ' | '.join(f"{m[k]['mean']:.2f}" for k in fields)
            lines.append(f"| `{name}` | {s['n']} | {m[WINTER]['mean']:.1%} | {values} |")
    lines += ['', f'## Mean differences from `{BASELINE}`', '',
              'Each difference is the scenario result minus the baseline result for the same seed, averaged over matched pairs. The five-year scenario runs longer than the two-year baseline.', '',
              '| Scenario | Pairs | Δ population | Δ satisfaction | Δ food (days) | Δ gold | Δ debt | Δ hunger days | Δ cold days | Δ peak backlog |',
              '|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|']
    for name, s in data['summary'].items():
        if name != BASELINE and s['pairs']:
            values = ' | '.join(f"{s['delta'][k]['mean']:+.2f}" for k in fields)
            lines.append(f"| `{name}` | {s['pairs']} | {values} |")
    if not any(s['pairs'] for k, s in data['summary'].items() if k != BASELINE):
        lines += ['', 'No valid pairs are available for comparison.']
    for key, label in [(WINTER, 'Winter survival rate'), ('hungry_days', 'Mean days of hunger'),
                       ('max_backlog', 'Mean peak backlog')]:
        chart = {k: s['metrics'][key]['mean'] for k, s in data['summary'].items() if s['n']}
        scale = 1 if key == WINTER else (max(chart.values(), default=0) or 1)
        lines += ['', '## ' + label, '', '```']
        for name, value in chart.items():
            bar = '█' * round(30 * value / scale)
            text = f'{value:.1%}' if key == WINTER else f'{value:.2f}'
            lines.append(f'{name:22} {bar:30} {text}')
        lines.append('```')
    lines += ['', '## Notable seeds', '',
              'These runs include first-winter failures and extreme values. Ties go to the first seed.', '']
    for r in data['notable']:
        lines.append(f"- `--sim-scenario={r['scenario']} --seed={r['seed']}` — {', '.join(r['reasons'])}")
    if data['errors']:
        lines += ['', '## Excluded runs with errors', '']
        for r in data['errors']:
            lines.append(f"- `--sim-scenario={r['scenario']} --seed={r['seed']}` — {r['error']}")
    return '\n'.join(lines) + '\n'


def run_balance(engine: Path, output: Path, scenarios: list[str], seeds: list[int], jobs: int) -> int:
    """Write all reports, including partial results. Return 1 on any failed run."""
    if jobs < 1 or not seeds or not scenarios or any(s not in SCENARIOS for s in scenarios):
        raise ValueError('Specify at least one job, a seed, and a valid scenario')
    names = list(dict.fromkeys([BASELINE, *scenarios]))
    seeds = list(dict.fromkeys(seeds))
    output.mkdir(parents=True, exist_ok=True)
    tasks = [(engine, name, seed) for name in names for seed in seeds]
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        results = list(pool.map(lambda args: _simulate(*args), tasks))
    rows = [r for r in results if 'error' not in r]
    by_name = {name: [r for r in rows if r['scenario'] == name] for name in names}
    baseline = {r['seed']: r for r in by_name[BASELINE]}
    data = dict(runs=rows, errors=[r for r in results if 'error' in r],
                summary={k: _summary(v, baseline) for k, v in by_name.items()},
                notable=[r for group in by_name.values() for r in _notable(group)])
    (output / 'balance.json').write_text(json.dumps(data, indent=2, ensure_ascii=False,
                                                  allow_nan=False) + '\n', encoding='utf-8')
    columns = ['scenario', 'seed', WINTER, *METRICS, 'ending', 'error']
    columns.extend(sorted(set().union(*(r.keys() for r in rows)).difference(columns)))
    with (output / 'balance.csv').open('w', newline='', encoding='utf-8-sig') as file:
        writer = csv.DictWriter(file, fieldnames=columns, extrasaction='ignore')
        writer.writeheader()
        for r in results:
            writer.writerow({k: json.dumps(v, ensure_ascii=False) if isinstance(v, (dict, list))
                             else v for k, v in r.items()})
    (output / 'balance.md').write_text(_report(data), encoding='utf-8')
    print(f"Balance Lab {len(rows)}/{len(tasks)} — {output / 'balance.md'}")
    return int(bool(data['errors']))
