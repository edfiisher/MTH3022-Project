"""Transported orders/rows and exact representation cost range."""
from structural_checks import graph, bounds, cost
from itertools import permutations

def measures(rows, order):
    c={}; lo=hi=actual=tests=0
    for v in order:
        L=[c[w] for w in rows[v] if w in c]; k=0
        while k in L:k+=1
        c[v]=k; a,b=bounds(L,k);lo+=a;hi+=b;actual+=cost(L,k);tests+=k+1
    return c,actual,lo,hi,tests

def main():
    G=graph(5,[(0,1),(0,2),(1,2),(1,3),(2,3),(2,4),(3,4)])
    rows=[sorted(row) for row in G]
    nvar=revvar=spread=0; witness=None
    for order in permutations(range(5)):
        c,x,l,h,_=measures(rows,order)
        _,y,_,_,_=measures([row[::-1] for row in rows],order)
        nvar+=l!=h;revvar+=x!=y
        if h-l>spread:spread=h-l;witness=(order,x,y,l,h)
    print('template variation possible',nvar,'reverse variation',revvar,'largest spread',spread,'witness',witness)
    cases=0
    for p in permutations(range(5)):
        inv={v:i for i,v in enumerate(p)};H=[tuple(inv[w] for w in rows[v]) for v in p]
        for order in permutations(range(5)):
            c,x,l,h,t=measures(rows,order);d,y,a,b,s=measures(H,[inv[v] for v in order])
            assert (x,l,h,t)==(y,a,b,s) and all(c[v]==d[inv[v]] for v in order);cases+=1
    print('transport checks',cases)

if __name__=='__main__':main()
