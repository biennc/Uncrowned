import csv
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import balance as b


def sample(name, seed):
    row = dict.fromkeys(b.METRICS, 1)
    row.update(scenario=name, seed=seed, ending='neutral', first_winter_survived=seed == 1,
               simulated_days=140 if name.endswith('_5y') else 56,
               population=seed * 10 + int(name != b.BASELINE))
    return b.MARKER + json.dumps(row)


class BalanceTests(unittest.TestCase):
    def test_protocol(self):
        line = sample(b.BASELINE, 1)
        for bad in ['', 'SIM_SCENARIO bad', line + '\n' + line, sample('trade_2y', 1),
                    sample(b.BASELINE, 2), line.replace('hungry_days', 'absent'),
                    line.replace('true', '1'), line.replace('"gold": 1', '"gold": NaN')]:
            with self.assertRaises(ValueError):
                b.parse_result(bad, b.BASELINE, 1)

    def test_shutdown_errors(self):
        for failure in [subprocess.TimeoutExpired('godot', 180), FileNotFoundError('godot'),
                        subprocess.CompletedProcess([], 1, '', 'oops'),
                        subprocess.CompletedProcess([], 0, sample(b.BASELINE, 1), 'SCRIPT ERROR: oops')]:
            with patch('balance.subprocess.run', side_effect=[failure]):
                self.assertIn('error', b._simulate(Path('godot'), b.BASELINE, 1))

    def test_report(self):
        def simulate(args, **kwargs):
            name, seed = (x.split('=')[1] for x in args[-2:])
            if name == b.BASELINE and seed == '2':
                raise OSError('failure')
            text = 'SIM_SCENARIO_YEAR {}\n' + sample(name, int(seed))
            return subprocess.CompletedProcess(args, 0, text, '')

        with tempfile.TemporaryDirectory(dir=b.ROOT) as temp, patch('balance.subprocess.run', simulate):
            out = Path(temp)
            for seeds, status in [([1], 0), ([1, 2], 1)]:
                self.assertEqual(status, b.run_balance(Path('godot'), out, ['farm_2y'], seeds, 2))
                data = json.loads((out / 'balance.json').read_text(encoding='utf-8'))
                s = data['summary']['farm_2y']
                self.assertEqual(s['pairs'], 1)
                self.assertEqual(s['delta']['population']['mean'], 1)
                self.assertEqual(len(data['errors']), status)
                self.assertIn('--seed=1', (out / 'balance.md').read_text(encoding='utf-8'))
                with (out / 'balance.csv').open(encoding='utf-8-sig') as f:
                    self.assertEqual(len(list(csv.DictReader(f))), 2 * len(seeds))
