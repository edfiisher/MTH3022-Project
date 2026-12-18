/* Reproduce the separate n=9 uniform-step replication and its figure.
 * Uses exactly the sensitivity experiment's graph, order, colour and RNG.
 * The seed is fixed before inspecting outcomes; do not select it by the result.
 */
'use strict';
const fs = require('node:fs');
const assert = require('node:assert/strict');
const {rng, graph, joined, order, colour} = require('./sensitivity.js');

const SEED = 0x4d544833; // ASCII MTH3, decimal 1297369139
const TRIALS = 200000;
const BLOCK = 10000;
const ORIGINAL_SEEDS = [12345, 8675309, 20261202];
const SIZES = [[4,4], [4,8], [8,8], [10,20]];
const Z = 1.959963984540054;
const P0 = 1/14;
const SCALE = 2**32;

function stats(f, n) {
  const p = f/n, se = Math.sqrt(p*(1-p)/n);
  const den = 1+Z*Z/n, mid = (p+Z*Z/(2*n))/den;
  const half = Z*Math.sqrt(p*(1-p)/n+Z*Z/(4*n*n))/den;
  return {p, se, lo:mid-half, hi:mid+half};
}
function csv(path, header, rows) {
  fs.writeFileSync(path, [header, ...rows.map(row => row.join(','))].join('\n')+'\n');
}
function readCsv(path) {
  const [header,...rows] = fs.readFileSync(path,'utf8').trim().split('\n').map(r=>r.split(','));
  return rows.map(r=>Object.fromEntries(header.map((k,i)=>[k,r[i]])));
}
function edges(g) {
  return g.flatMap((row,v)=>row.filter(w=>v<w).map(w=>[v,w])).sort((a,b)=>a[0]-b[0]||a[1]-b[1]);
}

// Confirm exact labels, not just order and size.
const g = joined(4,4);
assert.deepEqual(edges(g), [[0,1],[0,5],[1,2],[1,4],[2,3],[3,4],[5,6],[5,8],[6,7],[7,8]]);
assert.deepEqual(g.map(row=>row.length), [2,3,2,2,2,3,2,2,2]);

// Independently recompute all legal ties by filtering the residual induced graph.
// Feed each legal branch to the repository simulator using a draw inside its
// selection bin. The unused priority shuffle receives eight dummy draws.
let leaves=0, failingLeaves=0;
function checkOrders(remaining, deletion, draws) {
  if (!remaining.length) {
    let i=0;
    const scripted=[...Array(g.length-1).fill(0.5),...draws];
    const o=order(g,()=>scripted[i++],'step');
    assert.equal(i,scripted.length);
    assert.deepEqual(o,[...deletion].reverse());
    // Independent greedy set implementation; no history scan or observer.
    const c=new Map();
    for (const v of o) {
      const used=new Set(g[v].filter(w=>c.has(w)).map(w=>c.get(w)));
      let k=0; while (used.has(k)) k++;
      c.set(v,k);
    }
    const k=new Set(c.values()).size;
    assert.equal(colour(g,o),k);
    assert.ok(k===2 || k===3);
    leaves++;
    failingLeaves+=Number(k===3);
    return;
  }
  const d=remaining.map(v=>g[v].filter(w=>remaining.includes(w)).length);
  const ties=remaining.filter((_,i)=>d[i]===Math.min(...d));
  ties.forEach((v,i)=>checkOrders(remaining.filter(w=>w!==v),[...deletion,v],[...draws,(i+0.5)/ties.length]));
}
checkOrders(g.map((_,i)=>i),[],[]);
assert.equal(leaves,640);
assert.equal(failingLeaves,256);
console.log({legalOrders:leaves, failingOrders:failingLeaves});

// Audit all original xorshift32 streams by their actual output states.
// The same nonzero state gives the same subsequent stream. Track overlap
// between distinct starts separately from the intentional resets.
const oldStates=new Set(), n9States=new Set(), starts=new Set(), audit=[];
const raw=readCsv('analysis/data/sensitivity.csv');
function originalStream(seed, label, run, n9=false) {
  const r=rng(seed), local=new Set();
  let reused=0, n9Overlap=0, last=seed;
  const result=run(()=>{
    const u=r(), state=u*SCALE;
    assert.ok(state!==0 && !local.has(state),'within-stream repeated state');
    local.add(state);
    reused+=Number(oldStates.has(state));
    if(n9) n9Overlap+=Number(n9States.has(state));
    last=state;
    return u;
  });
  for(const state of local){oldStates.add(state); if(n9)n9States.add(state);}
  audit.push([label,seed,Number(starts.has(seed)),local.size,last,reused,n9?n9Overlap:'']);
  starts.add(seed);
  if(n9)assert.equal(n9Overlap,0);
  return result;
}
function originalCount(family,n,p,seed,policy) {
  const matches=raw.filter(x=>x.family===family && +x.n===n && x.p===String(p) && +x.seed===seed && x.policy===policy);
  assert.equal(matches.length,1);
  return +matches[0].failures;
}
for(const seed of ORIGINAL_SEEDS)for(const [a,b] of SIZES)for(const mode of ['step','priority']){
  const h=joined(a,b);
  const count=originalStream(seed,`joined-${h.length}-${mode}`,r=>{
    let f=0;
    for(let i=0;i<500;i++)f+=Number(colour(h,order(h,r,mode))>2);
    return f;
  },h.length===9&&mode==='step');
  assert.equal(count,originalCount('joined',h.length,'',seed,mode));
}
for(const seed of ORIGINAL_SEEDS)for(const n of [40,80])for(const p of [.05,.15,.4,.8]){
  const counts=originalStream(seed+n*100+Math.round(p*100),`bipartite-${n}-${p}-both-policies`,r=>{
    const f=[0,0];
    for(let i=0;i<16;i++){
      const es=[];
      for(let a=0;a<n/2;a++)for(let b=n/2;b<n;b++)if(r()<p)es.push([a,b]);
      const h=graph(n,es);
      for(const [j,mode] of ['step','priority'].entries())f[j]+=Number(colour(h,order(h,r,mode))>2);
    }
    return f;
  });
  for(const [j,mode] of ['step','priority'].entries())assert.equal(counts[j],originalCount('bipartite',n,p,seed,mode));
}

// One continuous stream, no resetting per trial or block. Record block states
// for exact replay. Never pool the new result with the original seed batches.
let state=SEED, draws=0, overlap=0, failures=0, firstConnector=0, prev=0, adjacentFailures=0;
const source=rng(SEED), blocks=[];
assert.ok(!starts.has(SEED));
function random(){
  const u=source(); state=u*SCALE; draws++;
  // An invertible xorshift cannot repeat any state before returning to its start.
  assert.ok(state!==0 && state!==SEED);
  overlap+=Number(oldStates.has(state));
  return u;
}
for(let offset=0;offset<TRIALS;offset+=BLOCK){
  const begin=state, before=draws;
  let f=0, cuts=0;
  for(let i=0;i<BLOCK;i++){
    const o=order(g,random,'step'), k=colour(g,o);
    assert.ok(k===2||k===3);
    const cut=Number(o.at(-1)===0), fail=Number(k===3);
    assert.ok(!fail||cut);
    cuts+=cut; f+=fail;
    adjacentFailures+=prev*fail; prev=fail;
  }
  assert.equal(draws-before,BLOCK*(2*g.length-1));
  blocks.push([offset/BLOCK+1,offset,BLOCK,begin,state,draws-before,cuts,f]);
  failures+=f; firstConnector+=cuts;
}
console.log({seed:SEED, trials:TRIALS, failures, firstConnector, draws, overlap, distinctOldStates:oldStates.size,
  originalN9States:n9States.size, adjacentFailures, ...stats(failures,TRIALS)});
audit.push(['replication-9-step',SEED,0,draws,state,overlap,'']);
csv('analysis/data/joined-cycle-stream-audit.csv',
  'stream,initial_seed,seed_previously_used,draws,final_state,states_already_seen_in_original_streams,overlap_with_earlier_original_n9_step_streams',audit);
csv('analysis/data/joined-cycle-replication-blocks.csv',
  'block,zero_based_first_trial,trials,initial_state,final_state,draws,connector_first,failures',blocks);
const s=stats(failures,TRIALS);
csv('analysis/data/joined-cycle-replication.csv',
  'family,n,cycle_a,cycle_b,policy,rng,seed,trials,failures,rate,standard_error,wilson95_lower,wilson95_upper,theory,connector_first,draws,original_stream_state_overlap,adjacent_failure_pairs',
  [['joined',9,4,4,'step','xorshift32',SEED,TRIALS,failures,s.p,s.se,s.lo,s.hi,P0,firstConnector,draws,overlap,adjacentFailures]]);

// Plot only uniform-step results. Keep the original four estimates and show
// the new n=9 replication separately, on a common vertical scale.
const pts=readCsv('analysis/data/sensitivity-summary.csv').filter(x=>x.family==='joined'&&x.policy==='step')
  .map(x=>({n:+x.n,N:+x.trials,f:+x.failures,...stats(+x.failures,+x.trials)}));
const X=n=>80+(n-9)*18, Y=p=>310-p*2000, orange='#b34e20', blue='#16697a', purple='#57469d';
let svg='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 820 395" width="820" height="395"><rect width="820" height="395" fill="white"/><g font-family="sans-serif" fill="#182230"><text x="30" y="25" font-size="18">Smallest-last: failure on joined even cycles</text><text x="30" y="47" font-size="12">Uniform choice among current minimum-degree vertices; nominal 95% Wilson intervals</text><text x="80" y="67" font-size="13">Original sensitivity (1,500 trials per size)</text><text x="550" y="67" font-size="13">Separate n=9 replication</text>';
for(const p of [0,.02,.04,.06,.08,.10,.12]){
  svg+=`<path d="M80 ${Y(p)}H476 M550 ${Y(p)}H790" stroke="#d9dfe4"/><text x="68" y="${Y(p)+4}" text-anchor="end" font-size="12">${(100*p).toFixed(0)}%</text>`;
}
// The family has odd n >= 9; show predictions at valid sizes only.
svg+='<polyline fill="none" stroke="'+blue+'" stroke-width="2.5" points="'+Array.from({length:12},(_,i)=>{const n=9+2*i;return X(n)+','+Y(1/(2*(n-2)));}).join(' ')+'"/>';
function point(x,q,color){
  return `<path d="M${x} ${Y(q.lo)}V${Y(q.hi)} M${x-5} ${Y(q.lo)}H${x+5} M${x-5} ${Y(q.hi)}H${x+5}" stroke="${color}" stroke-width="2"/><circle cx="${x}" cy="${Y(q.p)}" r="4.5" fill="${color}"/>`;
}
for(const q of pts)svg+=point(X(q.n),q,orange)+`<text x="${X(q.n)}" y="330" text-anchor="middle" font-size="12">${q.n}</text>`;
svg+=`<path d="M550 ${Y(P0)}H790" stroke="${blue}" stroke-width="2" stroke-dasharray="6 4"/>`+point(610,pts[0],orange)+point(730,s,purple);
svg+=`<text x="610" y="330" text-anchor="middle" font-size="12">1,500</text><text x="730" y="330" text-anchor="middle" font-size="12">200,000</text><text x="610" y="${Y(pts[0].hi)-9}" text-anchor="middle" font-size="12" fill="${orange}">${(100*pts[0].p).toFixed(2)}%</text><text x="730" y="${Y(s.hi)-9}" text-anchor="middle" font-size="12" fill="${purple}">${(100*s.p).toFixed(2)}%</text><text x="277" y="350" text-anchor="middle" font-size="12">Vertices n</text><text x="670" y="350" text-anchor="middle" font-size="12">Trials at n=9</text><text x="80" y="377" fill="${blue}" font-size="12">Theory: 1/[2(n−2)]</text><text x="300" y="377" fill="${orange}" font-size="12">Original sensitivity</text><text x="550" y="377" fill="${purple}" font-size="12">Separate replication</text></g></svg>\n`;
fs.writeFileSync('analysis/figures/joined-cycle-failure.svg',svg);
