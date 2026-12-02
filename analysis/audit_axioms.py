"""Fail closed on missing theorem reports or nonstandard axioms.
Usage: python3 analysis/audit_axioms.py LOG [--draft]
"""
import pathlib
import re
import sys

EXPECTED = ["aFreeCandidate","chooseFrom_findsFree","chooseColour_spec","inspectEntries_count","chooseFrom_count","greedy_inspections","runGreedy_inspections","runGreedy_all_inspections","runGreedy_permutation_inspections","chooseFrom_range_tests","chooseColour_tests","inspectEntries_preserves_tests","greedy_tests_assignmentBudget","runGreedy_final_colour_tests","greedy_transport_profile","runGreedy_transport_profile"]
ALLOWED = {'propext', 'Classical.choice', 'Quot.sound'}

def verify(log, expected):
    reports = {}
    for name, tail in re.findall(r"'([^']+)' (does not depend on any axioms|depends on axioms:\s*\[[^\]]*\])", log):
        short = name.split('.')[-1]
        if short in reports:
            raise ValueError('duplicate report: '+short)
        reports[short] = set(re.findall(r'[^,\s]+', tail.split('[',1)[1].rstrip(']'))) if '[' in tail else set()
    for name in expected:
        if name not in reports:
            raise ValueError('missing axiom report: '+name)
        bad = reports[name]-ALLOWED
        if bad:
            raise ValueError(f'{name}: unexpected axioms {bad}')
    if 'declaration uses' in log and 'sorry' in log:
        raise ValueError('incomplete declaration warning')
    print(f'Axiom policy passed for {len(expected)} named theorems.')

if __name__ == '__main__':
    verify(pathlib.Path(sys.argv[1]).read_text(), ['runGreedy_final_colour_tests'] if '--draft' in sys.argv else EXPECTED)
