import * as K from './kit.js';import {wash,at} from './sets.js';
const{THREE,V3,W,H,g,shot,render,sky,seg,ss,eo,back,lerp,cl,wob,catpos,text,star}=K;
export const DUR=11.4;const A=1.0,B=2.55,C=4.05,Dn=5.85,E=6.65,F=8.6,G=9.7; // done | face scrub | body scrub | rinse | shake | dry | bow | done
export const shots=[0,A,B,C,Dn,E,F,G];
let X,c,sp,sh,dy,dr,bw,bits=[],R0=K.rng(5),base0=[];const CX=-.35,CZ=.15,K0=1.12;const nm=o=>o.name.split('Sit_')[1]??'';
const PC=[0xffb4cb,0xffc9da,0xffb4cb,0xb9e2f2,0xffd6e4,0xffb4cb,0xa9d8ee].map(c=>new THREE.MeshLambertMaterial({color:c}));
const PG=[1,2,3].map(sd=>{const q=new THREE.IcosahedronGeometry(.17,2),a=q.attributes.position,v=V3(0,0,0);for(let i=0;i<a.count;i++){v.fromBufferAttribute(a,i).normalize();const n=1+.16*Math.sin(v.x*9+sd)*Math.sin(v.y*8+sd*2)+.13*Math.sin(v.z*11+v.x*6+sd);v.multiplyScalar(.17*n);a.setXYZ(i,v.x,v.y,v.z)}const nn=q.attributes.normal;for(let i=0;i<a.count;i++){v.fromBufferAttribute(a,i).normalize();nn.setXYZ(i,v.x,v.y,v.z)}return q});
function fluffUp(c){c.puffs=[];const rf=K.rng(21),N=190;for(let i=0;i<N;i++){const y=1-2*(i+.5)/N,a=i*2.39996,r=Math.sqrt(1-y*y),x=Math.cos(a)*r,z=Math.sin(a)*r;if(z>.45&&y>-.3&&Math.abs(x)<.72)continue;if(y>.72)continue;if(z>.5&&y<-.7)continue;
  const m=new THREE.Mesh(PG[i%3],PC[Math.floor(rf()*7)]);const hd=y>-.05;m.position.set(x*(hd?.56:.5),1.0+y*.92,z*.5+(hd?.03:-.03));m.rotation.set(i,i*2,0);m.castShadow=true;c.body.add(m);c.puffs.push({o:m,p:m.position.clone(),q:i%7,r:((i*37)%100)/100})}}
function fluff(c,t,k,big=0,shk=0){c.fluff.forEach(o=>{o.visible=k>.02;o.scale.setScalar(Math.max(.02,k))});for(const p of c.puffs){const a=cl(k*1.5-p.r*.5),f=(a*(.85+.25*p.r)+big*1.75)*(1+shk*Math.sin(t*24+p.q));p.o.visible=f>.03;p.o.scale.setScalar(Math.max(.02,f));const e=1+.85*big;p.o.position.set(p.p.x*e*(1+.04*k),1+(p.p.y-1)*(1+.45*big),p.p.z*e)}}

export async function init(){X=await wash();c=X.add(await K.kitty('dirty_Candyfloss',K0));
  c.root.traverse(o=>{if(o.isMesh)base0.push(o.material)});
  for(const[n,k]of[['2/sponge',.72],['2/shower',1.3],['2/dryer',1.05]]){const Q=new THREE.Group(),m=await K.load(n);if(n!='2/sponge')m.rotation.y=-Math.PI/2;Q.add(m);Q.scale.setScalar(k);X.add(Q);if(n=='2/sponge')sp=Q;else if(n=='2/shower')sh=Q;else dy=Q}
  dr=K.drops(X.s,150);
  c.root.updateMatrixWorld(true);const bx=o=>new THREE.Box3().setFromObject(o),inv=c.head.matrixWorld.clone().invert(),find=n=>[...c.head.children,...c.body.children].find(o=>nm(o)==n);
  const mm=[0x6b5842,0x5f4d39].map(q=>new THREE.MeshLambertMaterial({color:q}));let kk=60;
  const cake=(o,parent,cols,rows,skip,parts,key,dz,y0,y1,xs=1)=>{const b=bx(o).applyMatrix4(parent.matrixWorld.clone().invert()),cw=(b.max.x-b.min.x)*xs/cols,ch=(b.max.y*y1+b.min.y*(1-y1)-(b.max.y*y0+b.min.y*(1-y0)))/rows,x0=(b.min.x+b.max.x)/2-cw*cols/2,yy=b.max.y*y0+b.min.y*(1-y0);const G=Array.from({length:parts},()=>new THREE.Group());const cn=G.map(()=>[V3(0,0,0),0]);for(let i=0;i<cols;i++)for(let j=0;j<rows;j++){const x=x0+cw*(i+.5),y=yy+ch*(j+.5);if(skip(x,y,i,j))continue;const n=Math.min(parts-1,Math.floor((cols-1-i)/cols*parts));const m=new THREE.Mesh(new THREE.BoxGeometry(cw,ch,.06+.03*((i*7+j*3)%3)),mm[(i+j*2)%3?0:1]);m.position.set(x,y,b.max.z+dz);m.castShadow=true;G[n].add(m);cn[n][0].add(m.position);cn[n][1]++}G.forEach((q,n)=>{if(!cn[n][1])return;const ce=cn[n][0].divideScalar(cn[n][1]);q.children.forEach(m=>m.position.sub(ce));q.position.copy(ce);q.name='x';parent.add(q);const w0=c.root.worldToLocal(parent.localToWorld(ce.clone()));q.userData={c:w0,h:parent===c.head};c.mud[kk++]=[q]})};
  const ey=c.eyes.map(o=>bx(o).applyMatrix4(inv)),hb=bx(find('Head')).applyMatrix4(inv),nx=(hb.min.x+hb.max.x)/2,hh=hb.max.y-hb.min.y;
  cake(find('Head'),c.head,16,13,(x,y)=>ey.some(e=>x>e.min.x-.03&&x<e.max.x+.03&&y>e.min.y-.03&&y<e.max.y+.03)||(Math.abs(x-nx)<.17&&y<hb.min.y+hh*.42&&y>hb.min.y+hh*.08),6,'f',.02,.02,.93);
  cake(find('Body'),c.body,10,8,(x,y,i,j)=>(i*5+j*3)%11==0&&j<2,4,'b',.06,.25,.98,.9);
  const all=Object.entries(c.mud).map(([k,o])=>({k,o,c:o[0].userData.c,h:o[0].userData.h}));
  const fr=all.filter(m=>m.c.z>=-.05),bk=all.filter(m=>m.c.z<-.05),head=fr.filter(m=>m.h).sort((a,b)=>b.c.x-a.c.x),bod=fr.filter(m=>!m.h&&m.c.y>=.32).sort((a,b)=>b.c.x-a.c.x),low=fr.filter(m=>!m.h&&m.c.y<.32);
  console.log('mud',head.length,bod.length,low.length,bk.length);
  const plan=(L,t0,t1,s)=>L.forEach((m,i)=>{m.t=lerp(t0,t1,(i+.5)/L.length);m.s=s});plan(head,A+.2,B-.12,0);plan(bod,B+.12,C-.12,0);plan([...low,...bk],C+.35,Dn-.45,3);c.plan=all.sort((a,b)=>a.t-b.t);
  const bg=new THREE.BoxGeometry(.1,.1,.1);for(const m of c.plan)for(let i=0;i<7;i++){const b=new THREE.Mesh(bg,mm[i%2]);X.s.add(b);bits.push({b,m,v:[(R0()-.5)*2.8,1+R0()*1.8,.6+R0()*1.3],s:.6+R0()*.8})}
  fluffUp(c);bw=await K.load('bow_mint');bw.traverse(o=>{if(o.isMesh)o.material=new THREE.MeshLambertMaterial({color:0xffd23f})});const q=new THREE.Group();q.add(bw);c.head.add(q);bw=q;bw.userData={x:hb.max.x-.42,y:hb.max.y+.02,z:hb.max.z-.02}}
// cameras: x,y,z, tx,ty,tz, fov
const CAM={done:[[-.35,4.15,6.5,-.35,3.55,0,38],[-.35,4.05,5.7,-.35,3.5,0,38]],face:[[.05,4.15,4.7,-.3,3.9,0,38],[-.45,4.1,4.4,-.35,3.88,0,38]],body:[[.75,3.75,5.9,-.3,3.6,0,38],[.35,3.65,5.6,-.35,3.55,0,38]],rinse:[[-.9,4.2,6.6,-.35,4.05,0,40],[-.6,4.1,6.2,-.35,4.0,0,40]],shake:[[-.35,3.9,5.6,-.35,3.55,0,38],[-.35,3.9,5.5,-.35,3.55,0,38]],dry:[[.1,4.0,5.9,-.2,3.6,0,40],[-.2,3.95,5.5,-.3,3.6,0,40]],bow:[[-.1,4.5,4.7,-.25,4.05,0,38],[-.2,4.4,4.5,-.28,4.0,0,38]]};
export function frame(t){X.hide();sky('#2f8fe6','#bfe8ff',t);
  const s=t<A||t>=G?'done':t<B?'face':t<C?'body':t<Dn?'rinse':t<E?'shake':t<F?'dry':'bow';const a0={done:0,face:A,body:B,rinse:C,shake:Dn,dry:E,bow:F}[s],b0={face:B,body:C,rinse:Dn,shake:E,dry:F,bow:G}[s];
  const tau=t<A?t:t-DUR,u=s=='done'?(tau+DUR-G)/(DUR-G+A):seg(t,a0,b0),q=t-a0;const ti=s=='done'?tau:t;
  const wet=s=='rinse'?ss(seg(q,.25,.8)):s=='shake'?1:s=='dry'?1-ss(seg(q,.35,1.5)):0;
  catpos(c,CX,X.wy-.2,CZ,0);c.idle(ti,s=='done'?.7:.4);
  const bl=s=='done'?[.35-0,-1.1]:[A+.9,B+.7,F+.62];c.blink(ti,bl,s=='rinse'?.95*ss(seg(q,.2,.4)):s=='shake'?1-ss(seg(q,.62,.75)):s=='dry'?.85*ss(seg(q,.15,.35))*(1-ss(seg(q,1.7,1.85))):0);
  if(s=='face'||s=='body')c.head.rotation.z+=.05*Math.sin(t*14);
  if(wet)c.head.rotation.x+=.12*wet;
  if(s=='shake'){const k=Math.sin(Math.PI*seg(q,.02,.62));c.head.rotation.y=.55*k*Math.sin(q*38);c.root.rotation.y=.22*k*Math.sin(q*38-.6);c.body.rotation.z=.05*k*Math.sin(q*38-1)}
  c.ears.forEach((e,i)=>{e.rotation.z=(i?1:-1)*-.45*wet+e.rotation.z*(1-wet)});
  const sl=.1*wet;c.body.scale.set(1-sl,1-sl*.3,1-sl);if(s=='bow')c.squash(-.13*wob(t,F+.36,3,5));if(s=='done')c.squash(.05*wob(tau+DUR-G,0,2.4,4));
  for(const m of base0){const k=1-.16*wet;m.color.setRGB(k,k,k)}
  c.lather.forEach(o=>o.visible=false);
  const post=s=='shake'||s=='dry'||s=='bow'||s=='done';X.s.updateMatrixWorld(true);
  for(const m of c.plan){m.w=c.body.localToWorld(V3(m.c.x,m.c.y,m.c.z));const d=m.s==3?.4:.13,k=post?0:1-ss(seg(t,m.t-.02,m.t+d));m.o.forEach(o=>{o.visible=k>.02;o.scale.setScalar(Math.max(.02,k));if(m.s==3){o.userData.y??=o.position.y;o.position.y=o.userData.y-.25*(1-k)}})}
  for(const{b,m,v,s:z0}of bits){const z=t-m.t;b.visible=!post&&z>0&&z<.75;if(b.visible){b.position.set(m.w.x+v[0]*z,m.w.y+v[1]*z-5*z*z,m.w.z+.25+v[2]*z);b.scale.setScalar(z0*(1-z));b.rotation.set(z*9,z*7,0)}}
  const f=s=='dry'?.95*ss(seg(q,.4,1.75)):s=='bow'||s=='done'?.95:0;fluff(c,ti,f,0,s=='dry'&&q>.3?.06:.02);
  const bk=s=='bow'?seg(q,.12,.36):s=='done'?1:0;bw.visible=bk>0;if(bk>0){const o=bw.userData;bw.position.set(o.x,o.y+1.5*(1-bk*bk),o.z);bw.rotation.set(-.1,0,-.35+.3*wob(t,F+.36,4,5)*(s=='bow'?1:0));bw.scale.setScalar(.95*(1+.25*(s=='bow'?wob(t,F+.36,4,6):0)))}
  if(s=='face'||s=='body'){const L=c.plan.filter(m=>m.s==0&&m.h==(s=='face'));let i=L.findIndex(m=>m.t>t);if(i<0)i=L.length-1;const b=L[i],a=L[Math.max(0,i-1)],p=a.w.clone().lerp(b.w,i?ss(seg(t,a.t,b.t)):1);p.z=Math.max(p.z+.3,s=='face'?.98:.9);p.y+=.42*Math.sin(t*15)*(s=='face'?1:.7);p.x+=.1*Math.sin(t*30);if(s=='face')p.y=cl(p.y,3.35,4.45);sp.visible=true;sp.position.copy(p);sp.rotation.set(.5,0,.2*Math.sin(t*15))}
  if(s=='rinse'){sh.visible=true;const x=CX+.6*Math.sin(q*3.4-.6),k=ss(seg(q,0,.25))*(1-ss(seg(q,1.6,1.8)));sh.position.set(x+.62,5.25+1.7*(1-k),.5);sh.rotation.set(0,0,1.0);if(q>.2&&q<1.62)dr.rain(t,x,5.0,2.35,.5,1.25);else dr.burst(0,0,0,0)}
  else if(s=='shake')dr.burst(cl(q*1.35,.001,1.19),CX,2.7,.55,1.05,6);else dr.burst(0,0,0,0);
  if(s=='dry'){dy.visible=true;const k=ss(seg(q,0,.3))*(1-ss(seg(q,1.72,1.95)));const p=V3(.92+.05*Math.sin(t*6),3.3+.2*Math.sin(q*3.2),1.0).lerp(V3(2.7,3.6,.8),1-k);dy.position.copy(p);dy.rotation.set(0,-.35,.12*Math.sin(t*4))}
  const[ca,cb]=CAM[s];shot(X,ca,cb,s=='done'?u:ss(u),{t:s=='done'?tau:t,fov:ca[6],sh:s=='rinse'?1.2:.5});render(X);
  if(s=='dry'&&q>.3&&q<1.75){const[x,y]=at(X,.5,3.3+.2*Math.sin(q*3.2),1);g.save();g.strokeStyle='#fff';g.lineCap='round';for(let i=0;i<7;i++){const p=(t*2.6+i*.37)%1,a=Math.PI+(i-3)*.13;g.lineWidth=9*(1-p);g.globalAlpha=.75*(1-p);g.beginPath();g.moveTo(x+Math.cos(a)*(20+230*p),y+Math.sin(a)*(20+230*p));g.lineTo(x+Math.cos(a)*(80+260*p),y+Math.sin(a)*(80+260*p));g.stroke()}g.restore()}
  if(s=='done'){const e=tau+DUR-G;const[x,y]=at(X,CX,3.55,.6);for(let i=0;i<9;i++){const p=((e*.8+i*.21)%1),a=i*2.4;star(x+Math.cos(a)*(290+i*20),y+Math.sin(a)*(330+i*24),50*Math.sin(p*Math.PI)*Math.min(1,e*4)*(1-seg(e,DUR-G+A-.3,DUR-G+A)),1,i%2?'#fff':'#ffe27a')}}
  // one line, the same from the first frame to the last
  [['pov: you found the cat',70,300],['washing game on Roblox',70,386]].forEach(([s,z,y])=>text(s,W/2,y,z,{stroke:'#2a1540',sw:.15,drop:false}));text('Clean a Cat',W/2,478,56,{fill:'#ffd84d',stroke:'#2a1540',sw:.15,drop:false})}
export const cues=[];
