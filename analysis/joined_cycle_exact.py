"""Independent exact, weighted enumeration and numerical result checks (Python 3)."""
import csv
from fractions import Fraction
from math import comb, isclose, sqrt
from pathlib import Path
from statistics import NormalDist

DATA = Path('analysis/data')
SIMULATOR_EDGES = ((0, 1), (0, 5), (1, 2), (1, 4), (2, 3), (3, 4),
                   (5, 6), (5, 8), (6, 7), (7, 8))
WITNESS_EDGES = ((0, 1), (0, 6), (1, 2), (1, 4), (2, 3), (3, 4),
                 (5, 6), (5, 8), (6, 7), (7, 8))


def joined_edges(a, b):
    # Construct the two cycles independently, starting at vertices 1 and a+1.
    cycles = (list(range(1, a+1)), list(range(a+1, a+b+1)))
    return [(0, cycle[0]) for cycle in cycles] + [
        (u, v) for cycle in cycles for u, v in zip(cycle, cycle[1:]+cycle[:1])]


def edge_set(edges):
    return {tuple(sorted(e)) for e in edges}


def exact(n, edges):
    # Bitmask residual degrees, recursive legal deletion tree, rational weights.
    masks = [0]*n
    for u, v in edges:
        masks[u] |= 1 << v
        masks[v] |= 1 << u
    counts = [0, 0]
    mass = [Fraction(0), Fraction(0)]
    connector = [Fraction(0), Fraction(0)]
    first_failures = [Fraction(0) for _ in range(n)]

    def visit(remaining, deleted, weight):
        if not remaining:
            # Independent greedy: colour classes as vertex bitsets.
            classes = [0, 0, 0]
            for v in reversed(deleted):
                k = next(i for i, members in enumerate(classes) if not masks[v] & members)
                classes[k] |= 1 << v
            fail = int(bool(classes[2]))
            assert classes[0] and classes[1]
            counts[fail] += 1
            mass[fail] += weight
            if deleted[0] == 0:
                connector[fail] += weight
            if fail:
                first_failures[deleted[0]] += weight
            return
        vertices = [v for v in range(n) if remaining & (1 << v)]
        degrees = [(masks[v] & remaining).bit_count() for v in vertices]
        ties = [v for v, d in zip(vertices, degrees) if d == min(degrees)]
        for v in ties:
            visit(remaining ^ (1 << v), deleted + (v,), weight / len(ties))

    visit((1 << n)-1, (), Fraction(1))
    assert sum(mass) == 1
    assert sum(connector) == Fraction(1, n-2)
    assert connector[1]/sum(connector) == Fraction(1, 2)
    assert mass[1] == Fraction(1, 2*(n-2))
    assert first_failures == [mass[1]] + [0]*(n-1)
    return [sum(counts), counts[1], str(sum(mass)), str(sum(connector)),
            str(connector[1]/sum(connector)), str(mass[1])]


def replay(seed, trials):
    """Independent simulator: integer xorshift, induced-degree tables, bitset greedy."""
    masks = [0]*9
    for u, v in SIMULATOR_EDGES:
        masks[u] |= 1 << v
        masks[v] |= 1 << u
    # Precompute legal minimum-degree vertices for all nonempty subsets.
    ties = [None]*512
    for r in range(1,512):
        vs = [v for v in range(9) if r & (1 << v)]
        ds = [(masks[v] & r).bit_count() for v in vs]
        ties[r] = [v for v,d in zip(vs,ds) if d==min(ds)]

    def draw():
        nonlocal seed
        seed ^= (seed << 13) & 0xffffffff
        seed ^= seed >> 17
        seed ^= (seed << 5) & 0xffffffff
        return seed

    failures = cuts = 0
    for _ in range(trials):
        # The original JS order routine draws an unused priority shuffle first.
        for _ in range(8):
            draw()
        r = 511
        deletion = []
        while r:
            choices = ties[r]
            v = choices[(draw()*len(choices)) >> 32]
            deletion.append(v)
            r ^= 1 << v
        classes = [0,0,0]
        for v in reversed(deletion):
            k = next(i for i,m in enumerate(classes) if not masks[v] & m)
            classes[k] |= 1 << v
        fail = bool(classes[2])
        assert not fail or deletion[0]==0
        failures += fail
        cuts += deletion[0]==0
    return seed, cuts, failures


def check_statistics():
    with (DATA/'joined-cycle-replication.csv').open() as f:
        row, = list(csv.DictReader(f))
    with (DATA/'joined-cycle-replication-blocks.csv').open() as f:
        blocks = list(csv.DictReader(f))
    n, k, seed, cuts = (int(row[key]) for key in ('trials','failures','seed','connector_first'))
    assert (n, seed, row['policy']) == (200000, 0x4d544833, 'step')
    assert len(blocks) == 20
    assert int(blocks[0]['initial_state']) == seed
    for i, block in enumerate(blocks):
        assert int(block['block']) == i+1
        assert int(block['zero_based_first_trial']) == i*10000
        assert int(block['trials']) == 10000 and int(block['draws']) == 170000
        assert int(block['failures']) <= int(block['connector_first'])
        if i:
            assert block['initial_state'] == blocks[i-1]['final_state']
    # Cross-language replay of all 200,000 trials, checking each block's state and counts.
    for block in blocks:
        end, first, fail = replay(int(block['initial_state']),int(block['trials']))
        assert (end, first, fail) == tuple(int(block[key]) for key in ('final_state','connector_first','failures'))
    with (DATA/'sensitivity.csv').open() as f:
        old = [r for r in csv.DictReader(f) if r['family']=='joined' and r['n']=='9' and r['policy']=='step']
    assert len(old)==3
    for run in old:
        assert replay(int(run['seed']),int(run['trials']))[2] == int(run['failures'])
    assert sum(int(b['failures']) for b in blocks) == k
    assert sum(int(b['connector_first']) for b in blocks) == cuts
    assert sum(int(b['draws']) for b in blocks) == int(row['draws'])
    p, z = k/n, NormalDist().inv_cdf(.975)
    den = 1+z*z/n
    mid = (p+z*z/(2*n))/den
    half = z*sqrt(p*(1-p)/n+z*z/(4*n*n))/den
    for name, value in [('rate',p), ('standard_error',sqrt(p*(1-p)/n)),
                        ('wilson95_lower',mid-half), ('wilson95_upper',mid+half),
                        ('theory',1/14)]:
        assert isclose(float(row[name]),value,rel_tol=1e-12,abs_tol=1e-15)
    # Exact binomial upper tail, given ideal independent Bernoulli trials.
    numerator = sum(comb(1500,i)*13**(1500-i) for i in range(133,1501))
    tail = Fraction(numerator,14**1500)
    print('Original n=9 ideal-binomial P(X >= 133):',float(tail))
    print('Independent Python replay matched all 20 blocks and original three n=9 step batches.')
    print('Replication count, rate, standard error and Wilson interval checked:',k,p,mid-half,mid+half)


def audit_extended_streams():
    """Check underlying additive states of the earlier mixed-generator streams.

    Each policy starts from the same per-trial seed; the shorter fixed-priority
    prefix is intentional reuse. Check overlap between distinct stream starts,
    not collisions between mixed output words.
    """
    add = 0x6D2B79F5
    states, starts = set(), set()

    def stream(seed, draws):
        assert seed not in starts
        starts.add(seed)
        for i in range(1,draws+1):
            state = (seed+i*add) & 0xffffffff
            assert state not in states
            states.add(state)

    for n in (40,80):
        for p100 in (5,15,40,80):
            for trial in range(16):
                seed = 30220000+n*10000+p100*100+trial
                stream(seed,(n//2)**2)
                stream(seed+2000000,n-1)
                stream(seed+1000000,2*n-1)
    for a,b in ((4,4),(4,8),(8,8),(10,20)):
        for trial in range(500):
            seed = 30230000+a*100000+b*1000+trial
            stream(seed,2*(a+b+1)-1)
    assert len(starts)==2384 and len(states)==218784
    print('Extended mixed-generator audit: 2384 distinct starts, 218784 distinct internal states (excluding policy resets).')


def main():
    assert edge_set(joined_edges(4,4)) == edge_set(SIMULATOR_EDGES)
    # Map from the historical witness labelling to the sensitivity labelling.
    mapping = [0,1,2,3,4,6,5,8,7]
    assert edge_set((mapping[u],mapping[v]) for u,v in WITNESS_EDGES) == edge_set(SIMULATOR_EDGES)
    cases = [('simulator',4,4,SIMULATOR_EDGES), ('historical-witness',4,4,WITNESS_EDGES),
             ('simulator',4,6,joined_edges(4,6)), ('simulator',4,8,joined_edges(4,8)),
             ('simulator',6,6,joined_edges(6,6))]
    out = []
    for label,a,b,es in cases:
        n = a+b+1
        result = exact(n, es)
        if n == 9:
            assert result[:2] == [640,256]  # independently replayed by JS
        out.append([label,a,b,n,*result])
    with (DATA/'joined-cycle-exact.csv').open('w', newline='') as f:
        w = csv.writer(f,lineterminator='\n')
        w.writerow(['labelling','cycle_a','cycle_b','n','legal_orders','failing_orders',
                    'total_weight','connector_first_probability','conditional_failure_probability','failure_probability'])
        w.writerows(out)
    print('Exact enumeration:',out)
    check_statistics()
    audit_extended_streams()


if __name__ == '__main__':
    main()
