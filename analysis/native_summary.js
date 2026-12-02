/* Regenerate the combined primary-session table and plot from recorded measurements. */
function generate(summaries,ids,commits){
 const parse=s=>s.trim().split("\n").slice(1).map(x=>x.split(","));
 const all=summaries.map(parse);
 if(all.some(a=>a.length!==4||a.some((v,i)=>+v[0]!==[8,16,32,64][i]||+v[2]!==+v[0]*(+v[0]-1)||v[1]!=="15"||!Number.isFinite(+v[6]))))throw Error("Invalid primary summaries");
 const csv=["run,commit,m,extra_comparisons,median_delta_ns,q1_delta_ns,q3_delta_ns,median_relative_percent",...all.flatMap((a,i)=>a.map(v=>[ids[i],commits[i],v[0],v[2],v[3],v[4],v[5],(100*(Number(v[6])-1)).toFixed(6)].join(",")))].join("\n")+"\n";
 const colors=["#16697a","#b34e20","#68569a"],y=v=>285-(v+2)*30;
 let svg='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 760 380" width="760" height="380"><rect width="760" height="380" fill="white"/><g font-family="sans-serif" fill="#17212b"><text x="26" y="28" font-size="18">Native representation timing: three primary sessions</text><text x="26" y="49" font-size="12">Median paired max/min runtime ratio minus one (%); 15 blocks per session and size</text>';
 for(let p=-2;p<=5;p++)svg+=`<line x1="78" y1="${y(p)}" x2="718" y2="${y(p)}" stroke="${p===0?'#667085':'#e1e6eb'}" ${p===0?'stroke-dasharray="4 3"':''}/><text x="68" y="${y(p)+4}" text-anchor="end" font-size="11">${p}%</text>`;
 for(let i=0;i<4;i++){let x=140+175*i;svg+=`<text x="${x}" y="310" text-anchor="middle" font-size="13">${all[0][i][0]}</text>`;for(let j=0;j<3;j++){let p=100*(+all[j][i][6]-1);svg+=`<circle cx="${x+(j-1)*16}" cy="${y(p)}" r="5" fill="${colors[j]}"/>`}}
 svg+='<text x="398" y="334" text-anchor="middle" font-size="12">Part size m (vertices = 3m)</text>';
 for(let j=0;j<3;j++)svg+=`<circle cx="${106+225*j}" cy="358" r="5" fill="${colors[j]}"/><text x="${119+225*j}" y="362" font-size="12">Session ${j+1} (${commits[j]})</text>`;
 return {csv,svg:svg+'</g></svg>\n'};
}
const fs=require('node:fs');
const commits=["a644233","726e263","1780c83"];
const ids=["46957088311","46958272347","46959143357"];
const result=generate(commits.map(c=>fs.readFileSync('analysis/data/native-'+c+'/representation-timing-summary.csv','utf8')),ids,commits);
fs.writeFileSync('analysis/data/native-all-three-runs.csv',result.csv);
fs.writeFileSync('analysis/figures/native-paired-replication.svg',result.svg);
