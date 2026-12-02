"""Independent checks, Python 3 standard library only."""
from itertools import permutations, combinations_with_replacement
import random

def graph(n, edges):
    g=[set() for _ in range(n)]
    for u,v in edges: g[u].add(v); g[v].add(u)
    return g

def crown(m):
    return graph(2*m, ((i,m+j) for i in range(m) for j in range(m) if i!=j))

def greedy(g, order):
    c={}; tests=0
    for v in order:
        used={c[w] for w in g[v] if w in c}; k=0
        while True:
            tests+=1
            if k not in used: break
            k+=1
        c[v]=k
    assert tests==len(g)+sum(c.values())
    assert all(c[v]!=c[w] for v in range(len(g)) for w in g[v])
    return c,tests

def delete(g, priority):
    r=set(range(len(g))); out=[]; rank={v:i for i,v in enumerate(priority)}
    while r:
        v=min(r,key=lambda v:(len(g[v]&r),rank[v])); r.remove(v); out.append(v)
    return out

def connected(g,r):
    if not r:return True
    seen={next(iter(r))}; todo=list(seen)
    while todo:
        for w in (g[todo.pop()]&r)-seen:seen.add(w);todo.append(w)
    return seen==r

def crown_states(m):
    g=crown(m);seen=set()
    def visit(r):
        if r in seen:return
        seen.add(r);assert connected(g,r)
        if not r:return
        d=min(len(g[v]&r) for v in r)
        for v in r:
            if len(g[v]&r)==d:visit(r-{v})
    visit(frozenset(range(2*m)))
    return len(seen)

def cost(row,k):return len(row)+sum(row.index(j)+1 for j in range(k))

def bounds(row,k):
    counts=sorted((row.count(j) for j in range(k)),reverse=True);q=len(row)-sum(counts)
    return len(row)+k*(k+1)//2,len(row)+k*(q+1)+sum((k-i-1)*a for i,a in enumerate(counts))

if __name__=='__main__':
    for m in range(3,9):print('crown reachable states',m,crown_states(m))
    rng=random.Random(3022)
    for m in [10,20,50,100]:
        g=crown(m)
        for _ in range(100):
            p=list(range(2*m));rng.shuffle(p);c,t=greedy(g,delete(g,p)[::-1]);assert len(set(c.values()))==2 and t==3*m
        print('crown random priorities',m,100)
    g=graph(9,[(0,1),(0,6),(1,2),(1,4),(2,3),(3,4),(5,6),(5,8),(6,7),(7,8)])
    d=delete(g,range(9));c,t=greedy(g,d[::-1]);print('bipartite witness',d,sorted(c.items()),t);assert d==list(range(9)) and len(set(c.values()))==3
    cases=0
    for r in range(7):
        for row in combinations_with_replacement(range(4),r):
            k=0
            while k in row:k+=1
            values=[cost(p,k) for p in set(permutations(row))];assert (min(values),max(values))==bounds(row,k);cases+=1
    print('membership multiset bounds',cases)
