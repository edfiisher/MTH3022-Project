"""Reference experiment: reverse each neighbour row, fixing the vertex order."""
import csv
from itertools import permutations
from pathlib import Path
from reference_experiment import families, order_text


def run(rows, order):
    colours = {}
    tests = comparisons = 0
    for v in order:
        used = [colours[w] for w in rows[v] if w in colours]
        k = 0
        while True:
            tests += 1
            for x in used:
                comparisons += 1
                if x == k:
                    break
            else:
                break
            k += 1
        colours[v] = k
    return tuple(colours[v] for v in range(len(rows))), tests, comparisons


def main():
    out = Path('results/representations-python.csv')
    out.parent.mkdir(exist_ok=True)
    with out.open('w', newline='') as f:
        writer = csv.writer(f)
        writer.writerow(['family','order','same_colouring','same_profile','original_comparisons','reversed_comparisons'])
        for name in ['template5','path6','star6','crown6','complete6']:
            rows = families()[name]
            reversed_rows = [row[::-1] for row in rows]
            changed = total = 0
            for order in permutations(range(len(rows))):
                a, b = run(rows, order), run(reversed_rows, order)
                assert a[:2] == b[:2]
                writer.writerow([name,order_text(order),'true','true',a[2],b[2]])
                total += 1
                changed += a[2] != b[2]
            print(f'{name}: {changed}/{total} orders change the comparison count')
    lean = Path('results/representations-lean.csv')
    if lean.exists():
        def read(path):
            with path.open(newline='') as f:
                return {(r['family'],r['order']):r for r in csv.DictReader(f)}
        assert read(lean) == read(out), 'Lean/reference mismatch'
        print('Exact agreement with Lean representation results.')


if __name__ == '__main__':
    main()
