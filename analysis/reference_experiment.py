"""Independent Python reference for exhaustive simple-graph relabelling.
Run from repository root: python3 analysis/reference_experiment.py
Optional: --compare results/relabellings-lean.csv (after Lean run).
"""
import argparse
import csv
from collections import Counter, defaultdict
from itertools import permutations
from pathlib import Path


def graph(n, edge):
    return [tuple(w for w in range(n) if v != w and edge(v, w)) for v in range(n)]


def crown(m):
    return graph(2*m, lambda v,w: (v < m) != (w < m) and v % m != w % m)


def families():
    return {
        'template5': [(1,2),(0,2,3),(0,1,3,4),(1,2,4),(2,3)],
        'path6': graph(6, lambda v,w: abs(v-w) == 1),
        'cycle5': graph(5, lambda v,w: abs(v-w) in (1,4)),
        'star6': graph(6, lambda v,w: 0 in (v,w)),
        'complete6': graph(6, lambda v,w: True),
        'bipartite6': graph(6, lambda v,w: (v<3) != (w<3)),
        'crown6': crown(3), 'crown8': crown(4),
    }


def wp(rows):
    return sorted(range(len(rows)), key=lambda v: (-len(rows[v]), v))


def sl(rows):
    remaining = set(range(len(rows)))
    removed = []
    while remaining:
        v = min(remaining, key=lambda v: (len(remaining.intersection(rows[v])), v))
        remaining.remove(v)
        removed.append(v)
    return removed[::-1]


def greedy(rows, order):
    colours = {}
    tests = 0
    assert sorted(order) == list(range(len(rows)))
    for v in order:
        used = {colours[w] for w in rows[v] if w in colours}
        k = 0
        while k in used:
            k += 1
        colours[v] = k
        tests += k+1
    assert all(colours[v] != colours[w] for v,row in enumerate(rows) for w in row)
    assert tests == len(rows) + sum(colours.values())
    return len(set(colours.values())), tests


def order_text(p):
    return ';'.join(map(str,p))


FIELDS = ['family','n','relabel_id','new_to_old','algorithm','colour_order',
          'colours','starts','inspections','tests','assignments']


def generate():
    for family, rows in families().items():
        n = len(rows)
        inspections = sum(map(len, rows))
        for idx, p in enumerate(permutations(range(n))):
            # new ID -> old ID; sorted new adjacency IDs match the Lean experiment.
            inv = {v:i for i,v in enumerate(p)}
            relabelled = [tuple(sorted(inv[w] for w in rows[v])) for v in p]
            assert sum(map(len,relabelled)) == inspections
            for algorithm, order in [('greedy', list(range(n))),
                                     ('welsh-powell', wp(relabelled)),
                                     ('smallest-last', sl(relabelled))]:
                colours, tests = greedy(relabelled, order)
                yield dict(zip(FIELDS, [family,n,idx,order_text(p),algorithm,
                    order_text(order),colours,n,inspections,tests,n]))


def compare(lean_path, reference_path):
    def index(path):
        with open(path, newline='') as f:
            out = {}
            for row in csv.DictReader(f):
                key = tuple(row[k] for k in ('family','new_to_old','algorithm'))
                assert key not in out, f'Duplicate row: {key}'
                out[key] = tuple(row[k] for k in FIELDS if k != 'relabel_id')
            return out
    a,b = index(lean_path),index(reference_path)
    assert a.keys() == b.keys(), 'Different experiment coverage'
    for key in a:
        assert a[key] == b[key], f'Mismatch: {key}: {a[key]} != {b[key]}'
    print(f'Exact agreement on {len(a)} rows (ignoring enumeration indices).')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--compare', type=Path)
    parser.add_argument('--output', type=Path, default=Path('results/relabellings-python.csv'))
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    stats = defaultdict(lambda: [Counter(), Counter(), set()])
    with args.output.open('w',newline='') as f:
        writer = csv.DictWriter(f,fieldnames=FIELDS)
        writer.writeheader()
        for r in generate():
            writer.writerow(r)
            counts, tests, inspections = stats[r['family'],r['algorithm']]
            counts[r['colours']] += 1
            tests[r['tests']] += 1
            inspections.add(r['inspections'])
    summary = args.output.with_name('relabellings-summary.csv')
    with summary.open('w',newline='') as f:
        writer = csv.writer(f)
        writer.writerow(['family','algorithm','relabellings','colour_histogram','min_tests','max_tests','mean_tests','inspections'])
        for (family,algorithm),(counts,tests,inspections) in stats.items():
            assert len(inspections) == 1
            total = sum(counts.values())
            writer.writerow([family,algorithm,total,';'.join(f'{k}:{v}' for k,v in sorted(counts.items())),min(tests),max(tests),sum(k*v for k,v in tests.items())/total,next(iter(inspections))])
    print(f'Wrote {sum(sum(c.values()) for c,_,_ in stats.values())} rows to {args.output}')
    if args.compare:
        compare(args.compare,args.output)


if __name__ == '__main__':
    main()
