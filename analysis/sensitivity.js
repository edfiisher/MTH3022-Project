/* Separate seeded sensitivity experiment, dependency-free Node.js. */
  const rng=s=>()=>{s^=s<<13;s^=s>>>17;s^=s<<5;return (s>>>0)/4294967296};
  function graph(n,edges){const g=Array.from({length:n},()=>[]);for(const [u,v] of edges){g[u].push(v);g[v].push(u)}return g}
  function joined(a,b){const es=[[0,1],[0,a+1]];for(const [start,len] of [[1,a],[a+1,b]])for(let i=0;i<len;i++)es.push([start+i,start+(i+1)%len]);return graph(a+b+1,es)}
  function shuffle(a,r){for(let i=a.length-1;i>0;i--){let j=Math.floor(r()*(i+1));[a[i],a[j]]=[a[j],a[i]]}return a}
  function order(g,r,mode){let n=g.length,remaining=g.map(()=>true),d=g.map(x=>x.length),rank=shuffle(g.map((_,i)=>i),r),out=[];for(let i=0;i<n;i++){let min=Infinity,t=[];for(let j=0;j<n;j++)if(remaining[j]){if(d[j]<min){min=d[j];t=[]}if(d[j]===min)t.push(j)}let v=mode==='step'?t[Math.floor(r()*t.length)]:t.reduce((a,b)=>rank[a]<rank[b]?a:b);remaining[v]=false;out.unshift(v);for(let w of g[v])if(remaining[w])d[w]--}return out}
  function colour(g,o){let c=g.map(()=>-1),pos=g.map(()=>-1),q=0,M=0,T=0,history=[];for(const v of o){const used=[];for(const w of g[v]){let x=-1;for(let i=history.length-1;i>=0;i--){q++;if(history[i][0]===w){x=history[i][1];break}}if(x!==c[w])throw Error('lookup mismatch');if(x>=0)used.push(x)}let k=0;for(;;k++){T++;let i=used.indexOf(k);M+=i<0?used.length:i+1;if(i<0)break}c[v]=k;pos[v]=history.length;history.push([v,k])}let Q=0,e=0;for(let v=0;v<g.length;v++)for(const w of g[v]){if(c[v]===c[w])throw Error('improper');if(v<w){Q+=Math.max(pos[v],pos[w]);e++}}if(q!==Q||T!==g.length+c.reduce((a,b)=>a+b,0))throw Error('identity failed');let k=new Set(c).size;if(k<=2&&M!==e+c.filter(x=>x===1).length)throw Error('binary identity failed');return k}
function sensitivity(){
  const rows=['family,n,p,seed,policy,trials,failures'];
  for(const seed of [12345,8675309,20261202])for(const [a,b] of [[4,4],[4,8],[8,8],[10,20]])for(const mode of ['step','priority']){let r=rng(seed),g=joined(a,b),f=0;for(let i=0;i<500;i++){f+=colour(g,order(g,r,mode))>2?1:0}rows.push(['joined',g.length,'',seed,mode,500,f].join(','))}
  for(const seed of [12345,8675309,20261202])for(const n of [40,80])for(const p of [.05,.15,.4,.8]){let r=rng(seed+n*100+Math.round(p*100)),f=[0,0];for(let i=0;i<16;i++){let edges=[];for(let a=0;a<n/2;a++)for(let b=n/2;b<n;b++)if(r()<p)edges.push([a,b]);let g=graph(n,edges);for(const [j,mode] of ['step','priority'].entries())f[j]+=colour(g,order(g,r,mode))>2?1:0}for(const [j,mode] of ['step','priority'].entries())rows.push(['bipartite',n,p,seed,mode,16,f[j]].join(','))}
  const s=rows.slice(1).map(x=>x.split(','));const totals={};for(const [f,n,p,seed,mode,N,k] of s){let key=[f,n,p,mode].join(',');let a=totals[key]??=[0,0];a[0]+=+N;a[1]+=+k}
  const summary=['family,n,p,policy,trials,failures',...Object.entries(totals).map(([k,v])=>[k,...v].join(','))].join('\n')+'\n';
  return {raw:rows.join('\n')+'\n',summary};
}
module.exports = {rng, graph, joined, order, colour, sensitivity};
if (require.main === module) {
  const fs=require('node:fs');const r=sensitivity();
  fs.mkdirSync('analysis/data',{recursive:true});
  fs.writeFileSync('analysis/data/sensitivity.csv',r.raw);
  fs.writeFileSync('analysis/data/sensitivity-summary.csv',r.summary);
  console.log(r.summary);
}
