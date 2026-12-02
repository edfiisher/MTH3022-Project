/* Reproduce the native replication plot from archived measured summary CSVs. */
function generate(a,b){
 const parse=s=>s.trim().split("\n").slice(1).map(x=>x.split(",")).map(v=>({m:Number(v[0]),extra:Number(v[2]),ratio:Number(v[6]),delta:Number(v[3]),q1:Number(v[4]),q3:Number(v[5])}));
 const x=parse(a),y=parse(b);
 if(x.length!==4||y.length!==4||x.some((v,i)=>v.m!==y[i].m||v.extra!==y[i].extra))throw Error("Inconsistent sizes");
 const csv=["m,extra_comparisons,run1_median_percent,run2_median_percent,run1_median_delta_ns,run2_median_delta_ns",...x.map((v,i)=>[v.m,v.extra,100*(v.ratio-1),100*(y[i].ratio-1),v.delta,y[i].delta].join(","))].join("\n")+"\n";
 const scale=p=>185-p*125;
 let svg='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 650 375" width="650" height="375"><rect width="650" height="375" fill="white"/><g font-family="sans-serif" fill="#17212b"><text x="30" y="28" font-size="17">Membership comparisons versus measured native runtime</text><text x="30" y="48" font-size="12">Median paired max/min runtime ratio minus one (%), 15 blocks per run</text>';
 for(const p of [-1,-.5,0,.5])svg+=`<line x1="80" y1="${scale(p)}" x2="595" y2="${scale(p)}" stroke="${p===0?'#6b7280':'#dce2e7'}" ${p===0?'stroke-dasharray="4 3"':''}/><text x="72" y="${scale(p)+4}" text-anchor="end" font-size="12">${p.toFixed(1)}</text>`;
 x.forEach((v,i)=>{const xx=135+143*i,p=100*(v.ratio-1),q=100*(y[i].ratio-1);svg+=`<circle cx="${xx-9}" cy="${scale(p)}" r="5" fill="#16697a"/><rect x="${xx+4}" y="${scale(q)-5}" width="10" height="10" fill="#b34e20"/><text x="${xx}" y="333" text-anchor="middle" font-size="12">${v.m}</text>`});
 svg+='<text x="338" y="351" text-anchor="middle" font-size="12">Part size m (vertices = 3m)</text><circle cx="110" cy="367" r="4" fill="#16697a"/><text x="121" y="371" font-size="11">Run 1 (a644233)</text><rect x="338" y="363" width="8" height="8" fill="#b34e20"/><text x="352" y="371" font-size="11">Run 2 (726e263)</text></g></svg>\n';
 return {csv,svg};
}
const fs=require('node:fs');const result=generate(fs.readFileSync('analysis/data/native-a644233/representation-timing-summary.csv','utf8'),fs.readFileSync('analysis/data/native-726e263/representation-timing-summary.csv','utf8'));fs.writeFileSync('analysis/data/native-replication.csv',result.csv);fs.writeFileSync('analysis/figures/native-paired-replication.svg',result.svg);
