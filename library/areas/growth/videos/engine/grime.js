// Anything a cat can be covered in: mud, paint, cake, stone. coat() lays blocks over the front of the cat and recolours
// the game's own mud pieces for the rest; plan() says when each piece comes off, draw() shows it at time t.
import * as K from './kit.js';
const{THREE,V3,g,seg,ss,eo,back,lerp,cl,catpos,wob}=K;
export const nm=o=>o.name.split('_').pop();const bx=o=>new THREE.Box3().setFromObject(o);
export const lam=(col,o={})=>new THREE.MeshLambertMaterial({color:col,...o});
export const box=(a,b,d,col)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(a,b,d),lam(col));m.castShadow=m.receiveShadow=true;return m};
export const WY=2.07,CZ=.12;
export function reach(p,arm,to){p.root.updateMatrixWorld(true);const up=arm.parent,s=arm.position.clone(),l=up.worldToLocal(to.clone()).sub(s);arm.quaternion.setFromUnitVectors(V3(0,-1,0),l.clone().normalize());arm.scale.y=cl(l.length()/1.5,.7,1.9)}
export function bare(c){Object.values(c.mud).flat().concat(c.lather,c.fluff).forEach(o=>o.visible=false)}
export function coat(X,c,{cols,at=(i,j)=>(i+j*2)%3?0:1,bit=cols,top=false,mouth=true,eyes=true,seed=8,parts=[8,5]}){
  const R=K.rng(seed),mm=cols.map(q=>lam(q)),items=[],bits=[];c.root.updateMatrixWorld(true);
  c.nat??=Object.values(c.mud).flat();c.nat.forEach((o,i)=>{const q=o.clone(true);q.traverse(z=>{if(z.isMesh)z.material=mm[at(i*3,i*2,1)]});q.userData={c:o.userData.c,h:o.userData.h};o.parent.add(q);items.push({o:q,c:o.userData.c,h:o.userData.h})});
  const inv=c.head.matrixWorld.clone().invert(),find=n=>[...c.head.children,...c.body.children].find(o=>nm(o)==n);
  const cake=(o,parent,nc,rows,skip,np,dz,y0,y1,xs=1)=>{const b=bx(o).applyMatrix4(parent.matrixWorld.clone().invert()),cw=(b.max.x-b.min.x)*xs/nc,yy=lerp(b.min.y,b.max.y,y0),ch=(lerp(b.min.y,b.max.y,y1)-yy)/rows,x0=(b.min.x+b.max.x)/2-cw*nc/2;const G=Array.from({length:np},()=>new THREE.Group());
    for(let i=0;i<nc;i++)for(let j=0;j<rows;j++){const x=x0+cw*(i+.5),y=yy+ch*(j+.5);if(skip(x,y))continue;const n=Math.min(np-1,Math.floor((nc-1-i)/nc*np));const m=new THREE.Mesh(new THREE.BoxGeometry(cw,ch,.06+.03*((i*7+j*3)%3)),mm[at(i,j,0)]);m.position.set(x,y,b.max.z+dz);m.castShadow=true;G[n].add(m)}
    G.forEach(q=>{if(!q.children.length)return;const ce=V3(0,0,0);q.children.forEach(m=>ce.add(m.position));ce.divideScalar(q.children.length);q.children.forEach(m=>m.position.sub(ce));q.position.copy(ce);parent.add(q);items.push({o:q,c:c.root.worldToLocal(parent.localToWorld(ce.clone())),h:parent===c.head})})};
  const ey=c.eyes.map(o=>bx(o).applyMatrix4(inv)),hb=bx(find('Head')).applyMatrix4(inv),nx=(hb.min.x+hb.max.x)/2,hh=hb.max.y-hb.min.y;
  cake(find('Head'),c.head,16,13,(x,y)=>(eyes&&ey.some(e=>x>e.min.x-.03&&x<e.max.x+.03&&y>e.min.y-.03&&y<e.max.y+.03))||(mouth&&Math.abs(x-nx)<.19&&y<hb.min.y+hh*.42&&y>hb.min.y+hh*.06),parts[0],.02,.02,.97);
  if(find('Body'))cake(find('Body'),c.body,10,8,()=>false,parts[1],.06,.25,.98,.9);
  let lump=null;if(top){c.top??=c.head.children.filter(o=>/^(EarL|EarR|Prop|Glow)$/.test(nm(o)));lump=new THREE.Group();[[0,-.06,0,1.0,.42,.98],[.06,.2,0,.72,.2,.6],[-.24,.18,.08,.34,.18,.4],[.12,.33,-.03,.36,.14,.3]].forEach(([x,y,z,a,b,d],i)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(a,b,d),mm[at(i,i*2,2)]);m.position.set(x,y,z);m.castShadow=true;lump.add(m)});lump.position.set(nx,hb.max.y,(hb.min.z+hb.max.z)/2);c.head.add(lump)}
  items.forEach((m,i)=>{m.r=((i*37)%100)/100;m.t=1e9;for(let k=0;k<5;k++){const b=box(.11,.11,.11,bit[(i+k)%bit.length]);b.visible=false;X.add(b);bits.push({b,m,v:[(R()-.5)*2.8,1+R()*1.8,.6+R()*1.3],s:.6+R()*.8})}});
  const q={items,lump,end:1e9,hx:nx,hy:hb.max.y,
    // right to left as seen, head first, so half the cat is clean while the other half is not
    plan(t0,t1,t2){const L=[...items].sort((a,b)=>b.c.x-a.c.x),H=L.filter(m=>m.h),B=L.filter(m=>!m.h);H.forEach((m,i)=>m.t=lerp(t0,t1,(i+.5)/H.length));B.forEach((m,i)=>m.t=lerp(t1,t2-.05,(i+.5)/B.length));q.order=[...H,...B];q.t0=t0;q.end=t2;return q},
    hide(){items.forEach(m=>m.o.visible=false);bits.forEach(b=>b.b.visible=false);if(lump){lump.visible=false;c.top.forEach(o=>{o.visible=true;o.scale.setScalar(1)})}},
    // k below 1: the coat is still landing on the cat
    draw(t,k=1){for(const m of items){const s=(1-ss(seg(t,m.t-.02,m.t+.13)))*(k>=1?1:back(cl(k*1.6-m.r*.6),1.6));m.w=c.body.localToWorld(V3(m.c.x,m.c.y,m.c.z));m.o.visible=s>.02;m.o.scale.setScalar(Math.max(.02,s))}
      for(const{b,m,v,s}of bits){const z=t-m.t;b.visible=z>0&&z<.75;if(b.visible){b.position.set(m.w.x+v[0]*z,m.w.y+v[1]*z-5*z*z,m.w.z+.25+v[2]*z);b.scale.setScalar(s*(1-z));b.rotation.set(z*9,z*7,0)}}
      if(lump){const le=q.lumpEnd??q.end,f=1-ss(seg(t,le-.1,le+.05));lump.visible=f>.02;lump.scale.setScalar(Math.max(.02,f));const h=back(seg(t,le-.02,le+.3),2.6);c.top.forEach(o=>{o.visible=h>.02;o.scale.setScalar(Math.max(.02,h))})}},
    sponge(t,sp){const L=q.order;let i=L.findIndex(m=>m.t>t);if(i<0)i=L.length-1;const b=L[i],a=L[Math.max(0,i-1)],p=a.w.clone().lerp(b.w,i?ss(seg(t,a.t,b.t)):1);p.z=Math.max(p.z+.3,1.0);p.y+=.3*Math.sin(t*15);p.x+=.1*Math.sin(t*30);p.lerp(V3(2.4,3.2,1.6),1-seg(t,q.t0-.3,q.t0));sp.visible=true;sp.position.copy(p);sp.rotation.set(.5,0,.2*Math.sin(t*15));return p}};
  return q}
export const inTub=(c,t,x,ry=0,a=.6)=>{catpos(c,x,WY-.25+.03*Math.sin(t*3),CZ,ry);c.idle(t,a);bare(c)};
export async function spongeOf(X){const G=new THREE.Group();G.add(await K.load('2/sponge'));G.scale.setScalar(.66);X.add(G);return G}
export const twinkle=(t,t0,n=10,r=260,x=540,y=850)=>{for(let i=0;i<n;i++){const p=((t-t0)*.9+i*.21)%1,a=i*2.4;K.star(x+Math.cos(a)*(r+i*24),y+Math.sin(a)*(r+i*26),50*Math.sin(p*Math.PI),1,i%2?'#fff':'#ffe27a')}};
// a jagged spark between two places on the picture
export function bolt(x0,y0,x1,y1,seed,w=16,a=1){const r=K.rng(Math.floor(seed*997)+3),n=6,dx=x1-x0,dy=y1-y0,L=Math.hypot(dx,dy)||1;const P=[[x0,y0]];for(let i=1;i<n;i++){const j=(r()-.5)*L*.32;P.push([x0+dx*i/n-dy/L*j,y0+dy*i/n+dx/L*j])}P.push([x1,y1]);g.save();g.globalAlpha=a;g.lineJoin='round';g.lineCap='round';for(const[c,k]of[['#2a1540',2.1],['#ffd21f',1.35],['#fffbe0',.6]]){g.strokeStyle=c;g.lineWidth=w*k;g.beginPath();P.forEach((p,i)=>g[i?'lineTo':'moveTo'](...p));g.stroke()}g.restore()}
export function smoke(x,y,t,n=5,c='90,80,100',s=1){for(let i=0;i<n;i++){const p=(t*.6+i/n)%1;g.fillStyle=`rgba(${c},${.55*(1-p)})`;g.beginPath();g.arc(x+Math.sin(i*2.4+t)*50*s,y-p*300*s,(28+60*p)*s,0,7);g.fill()}}
export function hook(t,s,t1,size=104,stroke='#2a1a66',y=320){const k=1-ss(seg(t,t1-.12,t1));if(k>0)K.text(s,540,y,size,{stroke,sw:.19,a:k})}
