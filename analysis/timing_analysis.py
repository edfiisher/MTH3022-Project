"""Analyse actual native Lean timing CSVs. No third-party dependencies.
Run only after representationTimings succeeds; synthetic tests are not timing evidence.
"""
import csv
import statistics as st
from pathlib import Path

ROOT = Path('results')
SIZES = (8, 16, 32, 64)
BLOCKS = set(range(15))


def read_groups(path, key, sizes, policies):
    groups = {}
    with path.open(newline='') as f:
        for row in csv.DictReader(f):
            m, block, batch, elapsed = (int(row[k]) for k in ('m','block','batch','elapsed_ns'))
            name = row[key]
            if m not in sizes or block not in BLOCKS or name not in policies or batch <= 0 or elapsed <= 0:
                raise ValueError(f'invalid timing row: {row}')
            group = groups.setdefault(m, {}).setdefault(block, {})
            if name in group:
                raise ValueError('duplicate timing row')
            group[name] = (elapsed/batch, batch, int(row['checksum']), row)
    if set(groups) != set(sizes):
        raise ValueError('missing size')
    for m, blocks in groups.items():
        if set(blocks) != BLOCKS:
            raise ValueError(f'incomplete blocks at m={m}')
        if any(set(b) != set(policies) for b in blocks.values()):
            raise ValueError(f'incomplete policies at m={m}')
        if len({x[1] for b in blocks.values() for x in b.values()}) != 1:
            raise ValueError(f'batch mismatch at m={m}')
        for name in policies:
            if len({b[name][2] for b in blocks.values()}) != 1:
                raise ValueError(f'checksum drift at m={m}, {name}')
    return groups


def stats(xs):
    q1, _, q3 = st.quantiles(xs, n=4, method='inclusive')
    return st.median(xs), q1, q3


def representation(groups):
    out = []
    for m, blocks in sorted(groups.items()):
        diffs, even, odd, ratios = [], [], [], []
        for block, pair in sorted(blocks.items()):
            low, high = pair['min'], pair['max']
            if low[2] != high[2]:
                raise ValueError('different colour checksum in matched pair')
            for name, data in pair.items():
                predicted = 3*m*m+4*m if name=='min' else 4*m*m+3*m
                expected = dict(starts=3*m, inspections=6*m*m, tests=6*m,
                    assignments=3*m, comparisons=predicted, accepted=3*m*m,
                    rejected=predicted-3*m*m)
                if any(int(data[3][k]) != v for k,v in expected.items()):
                    raise ValueError(f'counter mismatch at m={m}, {name}')
            delta = high[0]-low[0]
            diffs.append(delta)
            (even if block%2==0 else odd).append(delta)
            ratios.append(high[0]/low[0])
        med, q1, q3 = stats(diffs)
        out.append((m, len(diffs), m*(m-1), med, q1, q3,
                    st.median(ratios),st.median(even),st.median(odd)))
    return out


def overhead(groups):
    out = []
    for m, blocks in sorted(groups.items()):
        for name in ('profile','membership'):
            delta = [b[name][0]-b['ignore'][0] for b in blocks.values()]
            ratio = [b[name][0]/b['ignore'][0] for b in blocks.values()]
            out.append((m,name,len(delta),*stats(delta),st.median(ratio)))
    return out


def write(path, header, rows):
    with path.open('w',newline='') as f:
        w=csv.writer(f)
        w.writerow(header)
        w.writerows(rows)


def plot(rows, path):
    vals = [0]+[x/1000 for r in rows for x in r[3:6]]
    lo, hi=min(vals),max(vals)
    pad=max((hi-lo)*.15, .001)
    lo-=pad;hi+=pad
    y=lambda v: 260-(v-lo)/(hi-lo)*180
    svg=['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 650 330" width="650" height="330">',
         '<rect width="650" height="330" fill="white"/>',
         '<g font-family="sans-serif" fill="#182230">',
         '<text x="24" y="25" font-size="17">Matched native representation timings</text>',
         '<text x="24" y="46" font-size="12">Max-cost minus min-cost, median and IQR across 15 paired blocks</text>',
         f'<line x1="82" y1="{y(0):.2f}" x2="610" y2="{y(0):.2f}" stroke="#777" stroke-dasharray="4 3"/>']
    for i in range(5):
        v=lo+(hi-lo)*i/4
        svg.append(f'<line x1="82" y1="{y(v):.2f}" x2="610" y2="{y(v):.2f}" stroke="#ddd"/><text x="75" y="{y(v)+4:.2f}" text-anchor="end" font-size="11">{v:.2g}</text>')
    for i,r in enumerate(rows):
        x=130+i*145
        med,q1,q3=(v/1000 for v in r[3:6])
        svg.append(f'<line x1="{x}" y1="{y(q1):.2f}" x2="{x}" y2="{y(q3):.2f}" stroke="#16697a" stroke-width="3"/><circle cx="{x}" cy="{y(med):.2f}" r="5" fill="#16697a"/><text x="{x}" y="280" text-anchor="middle" font-size="12">{r[0]}</text>')
    svg.extend(['<text x="345" y="303" text-anchor="middle" font-size="12">Part size m</text>',
                '<text transform="translate(19 170) rotate(-90)" text-anchor="middle" font-size="11">Paired difference (µs/run)</text>',
                '</g></svg>'])
    path.write_text(''.join(svg)+'\n')


def main():
    paired=representation(read_groups(ROOT/'representation-timings.csv','representation',SIZES,('min','max')))
    observed=overhead(read_groups(ROOT/'observer-overheads.csv','observer',SIZES[:3],('ignore','profile','membership')))
    write(ROOT/'representation-timing-summary.csv',
          ('m','blocks','extra_comparisons','median_delta_ns','q1_delta_ns','q3_delta_ns',
           'median_ratio','median_even_block_delta_ns','median_odd_block_delta_ns'), paired)
    write(ROOT/'observer-overhead-summary.csv',
          ('m','observer','blocks','median_delta_ns','q1_delta_ns','q3_delta_ns','median_ratio'), observed)
    plot(paired,ROOT/'native-paired-timing.svg')
    print('Validated complete native block data and wrote two tables and one figure.')

if __name__=='__main__':
    main()
