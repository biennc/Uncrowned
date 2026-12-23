"""Deterministic headless gates. Never rewrite fixtures during a run."""
import json
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import unquote

from balance import parse_result

ROOT = Path(__file__).resolve().parents[1]
REPORTS = ROOT / 'reports'
GOLD = json.loads((ROOT / 'tests/baselines/original.json').read_text('utf8'))
CASES = json.loads((ROOT / 'tests/scenarios.json').read_text('utf8'))


def godot(engine, name, *args, timeout=120):
    logfile = REPORTS / f'{name}.log'
    proc = subprocess.run([engine, '--headless', '--path', ROOT, *args], cwd=ROOT,
                          timeout=timeout, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    logfile.write_bytes(proc.stdout)
    text = proc.stdout.decode('utf8', errors='replace')
    errors = [line for line in text.splitlines() if 'ERROR:' in line]
    if proc.returncode or errors:
        raise ValueError(f'Godot {proc.returncode}, see {logfile} {errors[:2]}')
    return text


def compare(name, text):
    final = parse_result(text, name, GOLD['seed'])
    rows = [json.loads(line.split(' ', 1)[1]) for line in text.splitlines()
            if line.startswith('SIM_SCENARIO_YEAR ')] + [final]
    expected = GOLD['cases'][name]
    if len(rows) != len(expected):
        raise ValueError(f'{name} expected {len(expected)-1} annual records')
    changes = []
    for step, (before, after) in enumerate(zip(expected, rows), 1):
        for key, value in before.items():
            if key not in after or after[key] != value:
                changes.append(dict(scenario=name, day=before['day'], key=key,
                                    before=value, after=after.get(key)))
    return changes


def regression(engine, jobs):
    def run(name):
        text = godot(engine, name, '--', f'--sim-scenario={name}', f"--seed={GOLD['seed']}")
        return compare(name, text)

    with ThreadPoolExecutor(jobs) as pool:
        delta = [c for changes in pool.map(run, GOLD['cases']) for c in changes]
    log = REPORTS / 'regression.json'
    log.write_text(json.dumps(delta, indent=2, ensure_ascii=False), 'utf8')
    if delta:
        raise ValueError(f'{len(delta)} differences, see {log} {delta[:2]}')
    print(f"PASS {len(GOLD['cases'])} original scenarios, all annual and final fields")


def assets():
    root = (ROOT / 'assets').resolve()
    files = {str(p) for p in root.rglob('*') if p.is_file()}
    models = list(root.rglob('*.gltf'))
    refs = 0
    if not models or not (root / 'kaykit/LICENSE-KayKit.txt').is_file():
        raise ValueError('Missing models or KayKit license')
    for model in models:
        obj = json.loads(model.read_text('utf-8-sig'))
        for entry in obj.get('images', []) + obj.get('buffers', []):
            uri = entry.get('uri', '')
            if not uri or uri.startswith('data:'):
                continue
            path = model.parent / unquote(uri)
            if not path.resolve().is_relative_to(root) or str(path.absolute()) not in files:
                raise ValueError(f'{model} invalid reference {uri}')
            if 'byteLength' in entry and entry['byteLength'] != path.stat().st_size:
                raise ValueError(f'{model} buffer size {uri}')
            refs += 1
    print(f'PASS {len(models)} glTF, {refs} references')


def smoke(engine):
    for name, marker in [('self-test', 'SELF_TEST_OK'), ('sim-2years', 'SIM_2YEARS_OK')]:
        text = godot(engine, name, '--', '--' + name)
        if sum(line.startswith(marker) for line in text.splitlines()) != 1 or '_FAIL' in text:
            raise ValueError(f'Missing or contradictory result {marker}')
        print('PASS', marker)
