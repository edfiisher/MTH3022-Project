import * as React from 'react';
export default function ColouringStepper({vertexCount:n, orders, edges}) {
  const [orderIndex, setOrder] = React.useState(0);
  const [stepIndex, setStep] = React.useState(0);
  if (orders.length === 0) return React.createElement('p', {}, 'No vertex orders supplied.');
  // Clamp selections if Lean reevaluates with fewer orders or events.
  const order = Math.min(orderIndex, orders.length-1);
  const frames = orders[order].frames;
  const step = Math.min(stepIndex, frames.length-1);
  const frame = frames[step];
  const h = React.createElement;
  // Circle centred at (250,250), radius 205. Small n avoids division by zero.
  const R = 205;
  const positions = Array.from({length:n}, (_,k) => {
    if (n === 1) return [250,250];
    if (n === 2) return [250,k === 0 ? 90 : 410];
    const angle = 2*Math.PI*k/n - Math.PI/2;
    return [250+R*Math.cos(angle), 250+R*Math.sin(angle)];
  });
  const radius = n < 3 ? 22 : Math.min(22, 0.8*R*Math.sin(Math.PI/n));
  const fontSize = Math.min(radius, 2.8*radius/(String(Math.max(0,n-1)).length));
  // More edges mean fainter lines, clamped to keep dense connections visible.
  const opacity = Math.max(0.12, Math.min(0.8, 12/Math.max(1,edges.length)));
  const inspectingEdge = (u,v) => frame.inspected !== null &&
    ((u === frame.current && v === frame.inspected) ||
     (v === frame.current && u === frame.inspected));
  const lines = edges.map(([u,v],i) => h('line', {
    key: 'e'+i, x1: positions[u][0], y1: positions[u][1],
    x2: positions[v][0], y2: positions[v][1], stroke: '#64748B', strokeWidth:inspectingEdge(u,v) ? 4 : 1,
    strokeDasharray:inspectingEdge(u,v) ? '8 4' : undefined,
    opacity:inspectingEdge(u,v) ? 1 : opacity}));
  const nodes = positions.map(([x,y],v) => h('g', {key: 'v'+v},
    h('title', {}, 'Vertex '+v+': '+(frame.classLabels[v] === 'uncoloured' ? 'uncoloured' : 'colour '+frame.classLabels[v])),
    frame.current === v ? h('circle', {cx:x, cy:y, r:radius+6,
      fill:'none', stroke:'#111827', strokeWidth:2}) : null,
    frame.inspected === v ? h('rect', {x:x-radius-5, y:y-radius-5,
      width:2*radius+10, height:2*radius+10, fill:'none',
      stroke:'#111827', strokeWidth:2, strokeDasharray:'4 3'}) : null,
    h('circle', {cx:x, cy:y, r:radius, fill:frame.colours[v],
      stroke:'#111827', strokeWidth:frame.assigned === v ? 4 : 1}),
    fontSize >= 9 ? h('text', {x:x, y:y-fontSize/8, fontSize,
      textAnchor:'middle', fill:frame.inks[v]}, String(v)) : null,
    fontSize >= 15 && frame.classLabels[v].length <= 3 ?
      h('text', {x:x, y:y+fontSize*0.65, fontSize:fontSize*0.6,
        textAnchor:'middle', fill:frame.inks[v]}, 'c'+frame.classLabels[v]) : null));
  return h('div', {},
    h('label', {}, 'Vertex order: ', h('select', {
      value:order, onChange:e => {setOrder(Number(e.target.value)); setStep(0);}},
      ...orders.map((o,i) => h('option', {key:i,value:i}, o.label)))),
    h('div', {},
      h('button', {disabled:step === 0,
        onClick:() => setStep(Math.max(0,step-1))}, 'Previous'),
      h('span', {'aria-live':'polite'}, ' Event '+step+' of '+(frames.length-1)+' '),
      h('button', {disabled:step === frames.length-1,
        onClick:() => setStep(Math.min(frames.length-1,step+1))}, 'Next'),
      h('button', {onClick:() => setStep(0)}, 'Reset')),
    h('input', {type:'range', min:0, max:frames.length-1, value:step,
      disabled:frames.length === 1, 'aria-label':'Trace event',
      onChange:e => setStep(Number(e.target.value)), style:{width:'100%'}}),
    h('svg', {width:'100%', viewBox:'0 0 500 500', preserveAspectRatio:'xMidYMid meet',
      role:'img', 'aria-label':frame.caption, fontFamily:'sans-serif', fontSize:14},
      h('rect', {width:500, height:500, fill:'#FFFFFF'}), ...lines, ...nodes),
    n === 0 ? h('p', {}, 'Empty graph: no vertices.') : null,
    h('p', {'aria-live':'polite'}, frame.caption),
    frame.current !== null ? h('p', {}, 'Current vertex: '+frame.current+
      '. Neighbour colours encountered: '+(frame.encountered.length ? frame.encountered.join(', ') : 'none')+
      (frame.candidate !== null ? '. Candidate: '+frame.candidate+
        (frame.alreadyUsed ? ' (rejected).' : ' (available; not assigned yet).') : '.')) : null,
    h('p', {}, 'Legend: outer ring = current vertex; dashed box and dashed thick edge = neighbour being inspected; thick vertex border = just assigned. Fills and c labels show assigned colours only.'),
    h('details', {}, h('summary', {}, 'Vertex colour classes (c = colour class)'),
      h('ul', {}, ...frame.classLabels.map((k,v) => h('li', {key:v},
        'Vertex '+v+': '+(k === 'uncoloured' ? 'uncoloured' : 'colour '+k))))));
}
