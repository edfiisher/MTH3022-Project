from fractions import Fraction
from statistics import median, quantiles
import csv
import sys


def witness_probability():
    g = [{1,6},{0,2,4},{1,3},{2,4},{1,3},{6,8},{0,5,7},{6,8},{5,7}]
    def recurse(remaining, deletion, weight):
        if not remaining:
            c = {}
            for v in reversed(deletion):
                used = {c[w] for w in g[v] if w in c}
                k = 0
                while k in used:
                    k += 1
                c[v] = k
            return weight * (max(c.values()) > 1)
        d = min(len(g[v] & remaining) for v in remaining)
        choices = [v for v in remaining if len(g[v] & remaining) == d]
        return sum(recurse(remaining-{v}, deletion+[v], weight/len(choices)) for v in choices)
    return recurse(set(range(9)), [], Fraction(1))


def tripartite_counts(m, interleave):
    c = {}; tests = accepted = rejected = 0
    for v in range(3*m):
        row = [w for w in range(3*m) if w//m != v//m]
        if interleave and v//m == 2:
            row.sort(key=lambda w: w % m)
        used = [c[w] for w in row if w in c]
        k = 0
        while True:
            tests += 1
            comparisons = 0
            found = False
            for x in used:
                comparisons += 1
                if x == k:
                    found = True
                    break
            if found:
                rejected += comparisons
                k += 1
            else:
                accepted += comparisons
                break
        c[v] = k
    return tests, accepted, rejected, accepted+rejected


def summarise_timings(path):
    groups = {}
    with open(path, newline='') as f:
        for row in csv.DictReader(f):
            m, block, batch = (int(row[k]) for k in ('m','block','batch'))
            group = groups.setdefault(m, {}).setdefault(block, {})
            rep = row['representation']
            if rep in group: raise ValueError('duplicate block/representation')
            group[rep] = (int(row['elapsed_ns'])/batch, batch, int(row['checksum']))
    print('m,blocks,predicted_extra_comparisons,median_paired_extra_ns,q1_ns,q3_ns')
    for m, blocks in sorted(groups.items()):
        differences = []
        for pair in blocks.values():
            if set(pair) != {'min','max'}: raise ValueError('incomplete pair')
            low, high = pair['min'], pair['max']
            if low[1:] != high[1:]: raise ValueError('batch or checksum mismatch')
            differences.append(high[0]-low[0])
        q1, _, q3 = quantiles(differences, n=4, method='inclusive')
        print(f'{m},{len(differences)},{m*(m-1)},{median(differences):.3f},{q1:.3f},{q3:.3f}')


if __name__ == '__main__':
    assert witness_probability() == Fraction(1,14)
    print('exact witness probability = 1/14')
    for m in [1,2,8,16,32,64]:
        lo, hi = tripartite_counts(m, True), tripartite_counts(m, False)
        assert lo == (6*m,3*m*m,4*m,3*m*m+4*m)
        assert hi == (6*m,3*m*m,m*m+3*m,4*m*m+3*m)
        print(m, lo, hi)
    if len(sys.argv) == 2:
        summarise_timings(sys.argv[1])
