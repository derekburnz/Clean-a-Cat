import * as K from './kit.js';import {front,wash,at} from './sets.js';
const{THREE,V3,W,H,g,shot,render,sky,seg,ss,eo,back,lerp,cl,wob,catpos,text,star,aim}=K;
const D=await(await fetch('t1b.json')).json(),T=D.S.map(s=>s[0]),E=D.S.map(s=>s[1]);const w=(s,n)=>D.W.find(q=>q[3]==s&&q[0].toLowerCase().replace(/[^\w']/g,'').startsWith(n))[1];
const END=D.end;export const DUR=END+2.2;const cap=K.captions(D,['blue','purple','crown','rainbow','cat','splash','fluffy','fluffier','fluff','ball','brown','mud','gary','wash','wet']);
// beats of the one long take in the wash room
const B={front:[.15,T[4]-.15],turn:[T[3]-.05,T[3]+.55],back:[T[3]+.35,T[4]+.1],crown:[T[4]+.55,T[5]+.45],rinse:[T[7]-.12,T[8]+.05],dry:T[10]+.55,big:T[13],pop:T[14]+.78,cut:T[15]};
let X,F,c,me,me2,bea,cc,cj,sp,sh,dy,dr,bits=[],puffs=[],drip=[],wind=[],R0=K.rng(5);const CX=-.35,CZ=.15,K0=1.1;const base0=[];
const nm=o=>o.name.split('Sit_')[1]??'';
function reach(p,arm,to,o={}){p.root.updateMatrixWorld(true);const up=arm.parent,s=arm.position.clone(),l=up.worldToLocal(to.clone()).sub(s);const len=p.q.sh?Math.max(1.35,1.5):1.5;arm.quaternion.setFromUnitVectors(V3(0,-1,0),l.clone().normalize());arm.scale.y=cl(l.length()/len,.7,1.9)}
const PC=[0x8fd0f5,0xa9dcfa,0xc9b0f0,0x8fd0f5,0xffa9cf,0xa9dcfa,0xffe9a8].map(c=>new THREE.MeshLambertMaterial({color:c}));
// a tuft of fluff: a lumpy low ball, never a smooth balloon
const PG=[1,2,3].map(sd=>{const q=new THREE.IcosahedronGeometry(.17,2),a=q.attributes.position,v=V3(0,0,0);for(let i=0;i<a.count;i++){v.fromBufferAttribute(a,i).normalize();const n=1+.16*Math.sin(v.x*9+sd)*Math.sin(v.y*8+sd*2)+.13*Math.sin(v.z*11+v.x*6+sd);v.multiplyScalar(.17*n);a.setXYZ(i,v.x,v.y,v.z)}const nn=q.attributes.normal;for(let i=0;i<a.count;i++){v.fromBufferAttribute(a,i).normalize();nn.setXYZ(i,v.x,v.y,v.z)}return q});
function fluffUp(c){c.puffs=[];const rf=K.rng(21),N=190;for(let i=0;i<N;i++){const y=1-2*(i+.5)/N,a=i*2.39996,r=Math.sqrt(1-y*y),x=Math.cos(a)*r,z=Math.sin(a)*r;if(z>.45&&y>-.3&&Math.abs(x)<.72)continue;if(y>.72)continue;if(z>.5&&y<-.7)continue;
  const m=new THREE.Mesh(PG[i%3],PC[Math.floor(rf()*7)]);const hd=y>-.05;m.position.set(x*(hd?.56:.5),1.0+y*.92,z*.5+(hd?.03:-.03));m.rotation.set(i,i*2,0);m.castShadow=true;c.body.add(m);c.puffs.push({o:m,p:m.position.clone(),q:i%7,r:((i*37)%100)/100})}}
function fluff(c,t,k,big=0,shk=0){c.fluff.forEach(o=>{o.visible=k>.02;o.scale.setScalar(Math.max(.02,k))});for(const p of c.puffs){const a=cl(k*1.5-p.r*.5),f=(a*(.85+.25*p.r)+big*1.75)*(1+shk*Math.sin(t*24+p.q));p.o.visible=f>.03;p.o.scale.setScalar(Math.max(.02,f));const e=1+.85*big;p.o.position.set(p.p.x*e*(1+.04*k),1+(p.p.y-1)*(1+.45*big),p.p.z*e)}}
export async function init(){X=await wash();F=await front();
  c=X.add(await K.kitty('dirty_Rainbow',K0));me2=X.add(await K.person('Me'));
  c.body.traverse(o=>{if(o.isMesh)base0.push([o,o.material])});
  c.crown=[];c.bal=[];for(const o of[...c.body.children,...c.head.children]){const n=nm(o);if(/^(Prop|Glow)$/.test(n))c.crown.push(o);if(/Balloons|Prop2/.test(n))c.bal.push(o)}
  const n0=X.s.children.length;for(const[n,k]of[['2/sponge',.62],['2/shower',1.25],['2/dryer',1.35]]){const G=new THREE.Group(),m=await K.load(n);if(n=='2/shower')m.rotation.y=-Math.PI/2;if(n=='2/dryer')m.rotation.y=-Math.PI/2;G.add(m);G.scale.setScalar(k);X.add(G);if(n=='2/sponge')sp=G;else if(n=='2/shower')sh=G;else dy=G}
  dr=K.drops(X.s,120);
  // mud: what comes off in which beat. The first patch is a wide one, so clean fur sits beside mud from the start.
  c.root.updateMatrixWorld(true);const bx=o=>new THREE.Box3().setFromObject(o),inv=c.head.matrixWorld.clone().invert(),find=n=>[...c.head.children,...c.body.children].find(o=>nm(o)==n);
  const mm=[0x5d5140,0x574b3a].map(q=>new THREE.MeshLambertMaterial({color:q}));let kk=30;
  const cake=(o,parent,cols,rows,skip,parts,key,dz,y0,y1,xs=1)=>{const b=bx(o).applyMatrix4(parent.matrixWorld.clone().invert()),cw=(b.max.x-b.min.x)*xs/cols,ch=(b.max.y*y1+b.min.y*(1-y1)-(b.max.y*y0+b.min.y*(1-y0)))/rows,x0=(b.min.x+b.max.x)/2-cw*cols/2,yy=b.max.y*y0+b.min.y*(1-y0);const G=Array.from({length:parts},()=>new THREE.Group());const cn=G.map(()=>[V3(0,0,0),0]);for(let i=0;i<cols;i++)for(let j=0;j<rows;j++){const x=x0+cw*(i+.5),y=yy+ch*(j+.5);if(skip(x,y,i,j))continue;const n=Math.min(parts-1,Math.floor((cols-1-i)/cols*parts));const m=new THREE.Mesh(new THREE.BoxGeometry(cw,ch,.06+.03*((i*7+j*3)%3)),mm[(i+j*2)%3?0:1]);m.position.set(x,y,b.max.z+dz);m.castShadow=true;G[n].add(m);cn[n][0].add(m.position);cn[n][1]++}G.forEach((q,n)=>{if(!cn[n][1])return;const ce=cn[n][0].divideScalar(cn[n][1]);q.children.forEach(m=>m.position.sub(ce));q.position.copy(ce);q.name='x';parent.add(q);const w0=c.root.worldToLocal(parent.localToWorld(ce.clone()));q.userData={c:w0,h:parent===c.head};c.mud[kk++]=[q]})};
  const ey=c.eyes.map(o=>bx(o).applyMatrix4(inv)),hb=bx(find('Head')).applyMatrix4(inv),nx=(hb.min.x+hb.max.x)/2,hh=hb.max.y-hb.min.y;
  cake(find('Head'),c.head,16,13,(x,y)=>ey.some(e=>x>e.min.x-.03&&x<e.max.x+.03&&y>e.min.y-.03&&y<e.max.y+.03)||(Math.abs(x-nx)<.17&&y<hb.min.y+hh*.42&&y>hb.min.y+hh*.08),4,'f',.02,.02,.93);
  cake(find('Body'),c.body,10,8,(x,y,i,j)=>(i*5+j*3)%11==0&&j<2,3,'b',.06,.25,.98,.9);
  // the lump of mud the crown hides in
  c.lump=new THREE.Group();[[0,.05,0,.74,.2,.5],[.04,.2,0,.5,.2,.4],[-.22,.17,.05,.2,.16,.3],[.27,.13,.1,.18,.18,.24],[.02,.33,-.02,.24,.12,.22]].forEach(([x,y,z,a,b,d],i)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(a,b,d),mm[i%2]);m.position.set(x,y,z);m.castShadow=true;c.lump.add(m)});c.lump.position.set(nx,hb.min.y+hh*.9,(hb.min.z+hb.max.z)/2+.12);c.head.add(c.lump);
  const all=Object.entries(c.mud).map(([k,o])=>({k,o,c:o[0].userData.c,h:o[0].userData.h})),fr=all.filter(m=>m.c.z>=0),bk=all.filter(m=>m.c.z<0);
  console.log('MUD',JSON.stringify(all.map(m=>[m.k,m.h?'h':'b',+m.c.x.toFixed(2),+m.c.y.toFixed(2),+m.c.z.toFixed(2)])));
  const low=fr.filter(m=>m.c.y<.45),up=fr.filter(m=>m.c.y>=.45).sort((a,b)=>(b.c.x-a.c.x)||(b.c.y-a.c.y));const head=up.filter(m=>m.h&&m.c.y>1.2),mid=up.filter(m=>!head.includes(m));
  const plan=(L,t0,t1,s)=>L.forEach((m,i)=>{m.t=lerp(t0,t1,(i+.5)/L.length);m.s=s});
  // right to left as seen, so half the cat is clean while the other half is still mud
  const f0=c.mud[30][0],f1=c.mud[31][0],hv=all.filter(m=>m.o[0]===f0||m.o[0]===f1).concat(all.filter(m=>m.k=='2'));for(const m of hv){for(const L of[head,mid,low]){const i=L.indexOf(m);if(i>=0)L.splice(i,1)}}for(const L of[bk]){hv.forEach(m=>{const i=L.indexOf(m);if(i>=0)L.splice(i,1)})}plan(hv,.75,1.75,0);plan(mid,1.8,T[2]-.05,0);plan(head,B.crown[0],B.crown[1],2);const bl=bk.filter(m=>m.c.y<.5),bu=bk.filter(m=>m.c.y>=.5);plan(bu.sort((a,b)=>b.c.y-a.c.y),B.back[0],B.back[1],1);plan([...low,...bl],B.rinse[0]+.3,B.rinse[1]-.25,3);
  c.plan=all.sort((a,b)=>a.t-b.t);
  const bg=new THREE.BoxGeometry(.1,.1,.1),bm=[0x4f4536,0x64573f].map(q=>new THREE.MeshLambertMaterial({color:q}));
  for(const m of c.plan)for(let i=0;i<6;i++){const b=new THREE.Mesh(bg,bm[i%2]);X.s.add(b);bits.push({b,m,v:[(R0()-.5)*2.8,1+R0()*1.8,.6+R0()*1.3],s:.6+R0()*.8})}
  // the game's own fluff puffs, mirrored copies fill the outline when the dryer goes too far
  const col=[0xff9cc6,0xc7a6f2,0x8fd4f7,0xffe08a,0xa8ecc8,0xffb48a];
  fluffUp(c);
  for(let i=0;i<46;i++){const m=new THREE.Mesh(PG[i%3],new THREE.MeshLambertMaterial({color:col[i%6]}));X.s.add(m);const a=R0()*6.283;wind.push({m,v:[Math.cos(a)*(1.5+3.2*R0()),1.6+4.2*R0(),1.2+3*R0()],s:.4+R0()*.9})}
  // the spa
  me=F.add(await K.person('Me'));bea=F.add(await K.person('BeaGirl'));cc=F.add(await K.kitty('dirty_Rainbow',1.05));Object.values(cc.mud).flat().concat(cc.lather).forEach(o=>o.visible=false);fluffUp(cc);
  F.s.updateMatrixWorld(true);const rc=new THREE.Raycaster();const row=[];for(let z=14;z>-8;z-=2)row.push(z+':'+[0,2,4,5,6,8].map(x=>{rc.set(V3(x,8,z),V3(0,-1,0));return rc.intersectObjects(F.s.children,true).filter(h=>h.object.visible)[0]?.point.y.toFixed(1)}).join(','));console.log(row.join(' | '));
}
// one camera for the whole wash: keys of [time, x,y,z, tx,ty,tz, fov]
let KEYS,SPLIT=0;const cam=t=>{KEYS??=[[0,-.15,3.75,6.7,-.3,3.3,0,38],[T[1]+.6,-.3,3.7,6.1,-.3,3.25,0,38],[T[2]+.2,-.5,3.6,5.4,-.35,3.2,0,37],[T[3]+.3,-.2,3.8,6.2,-.3,3.25,0,38],[T[4]+.3,-.3,3.8,5.5,-.35,3.2,0,38],[T[5]+.3,-.35,4.1,5.0,-.35,3.7,0,36],[T[6]+.4,0,4.1,7.6,0,3.6,0,41],[T[7]+.8,-.1,3.9,7.0,-.2,3.5,0,41],[T[8]+.25,-.35,3.6,5.6,-.35,3.35,0,41],[T[9]+.4,-.35,3.6,5.3,-.35,3.15,0,38],[T[10]+.6,0,3.8,7.0,-.1,3.35,0,40],[T[12],-.1,3.75,7.0,-.2,3.35,0,40],[T[13]+.7,-.3,3.7,7.6,-.35,3.45,0,41],[T[14]+.4,-.35,3.6,7.0,-.35,3.4,0,41],[T[15],-.35,3.6,6.3,-.35,3.35,0,41]];
  let i=0;while(i<KEYS.length-2&&t>KEYS[i+1][0])i++;const a=KEYS[i],b=KEYS[i+1],u=ss(seg(t,a[0],b[0]));const v=a.map((q,j)=>lerp(q,b[j],u));v[1]+=.16;v[4]+=.16;const z=ss(seg(t,T[1]-.2,T[2]));v[3]+=lerp(-.02,.25,z);v[1]+=lerp(-.2,0,z)*0;v[0]-=0;v[1]+=lerp(-.22,0,z);v[4]+=lerp(-.05,0,z);return v};
const yaw=t=>lerp(0,Math.PI-.5,ss(seg(t,...B.turn)))*(1-ss(seg(t,T[4]+.5,T[4]+.95)))+Math.PI*2*ss(seg(t,T[8]+.1,T[8]+1.25));
const wetAt=t=>seg(t,B.rinse[0]+.2,B.rinse[1]-.2)*(1-ss(seg(t,B.dry,T[11]+.5)));
const _c=new THREE.Color();
function washRoom(t){X.hide();sky('#2f8fe6','#bfe8ff',t);
  const wet=wetAt(t),q=t-B.pop;const f1=ss(seg(t,T[11]-.05,T[11]+.4)),f2=ss(seg(t,T[12]-.05,T[12]+.45)),f3=ss(seg(t,B.big-.05,T[14]+.12)),after=q>0?1:0;
  // the cat
  catpos(c,CX,X.wy-.2,CZ,yaw(t));c.idle(SPLIT?0:t,SPLIT?0:.55);if(SPLIT)c.head.rotation.set(0,0,0);const scr=t<B.crown[1];
  if(scr&&t>B.front[0]){c.head.rotation.z+=.05*Math.sin(t*15);}
  if(t>T[2]&&t<T[3])c.head.rotation.z+=.1*wob(t,T[2],2.5,3);
  c.blink(t,[1.35,T[2]+.7,T[8]+.7,T[9]+.6,T[9]+1.05,T[12]+.3,T[14]+.8],Math.max(ss(seg(t,B.rinse[0],B.rinse[0]+.15))*(1-ss(seg(t,B.rinse[1]-.1,B.rinse[1]+.1))),.8*ss(seg(t,B.dry,B.dry+.2))*(1-ss(seg(t,T[12],T[12]+.2)))));
  if(wet>0){c.head.rotation.x+=.16*wet;c.head.rotation.y*=1-wet}
  // shake after the bath
  c.ears.forEach((e,i)=>{e.rotation.z=(i?1:-1)*-.55*wet+e.rotation.z*(1-wet)});
  const slim=wet*.1;c.body.scale.set((1-slim)*(1+.05*f1+.07*f2),1-slim*.3,(1-slim)*(1+.05*f1+.07*f2));
  for(const[o,m]of base0){const n=nm(o)||nm(o.parent);if(/Mud|Fluff|Eye/.test(n)||o.parent?.name=='x'||o.parent===c.lump)continue;const k=1-.17*wet;m.color.setRGB(k,k,k)}
  // crown and balloons: caked and brown until their beat
  const kc=ss(seg(t,B.crown[0]+.15,B.crown[1]));{const z=seg(t,B.crown[1]-.25,B.crown[1]-.05);c.lump.visible=z<1;c.lump.scale.setScalar(Math.max(.02,1-ss(z)));const y=back(z,2.6);c.crown.forEach(o=>{o.visible=z>0;o.scale.setScalar(Math.max(.02,y))})}c.crown.forEach(o=>o.traverse(q=>{if(q.isMesh)q.material.color.setRGB(lerp(.36,1,kc),lerp(.29,1,kc),lerp(.22,1,kc))}));
  const kb=back(seg(t,T[8]+.02,T[8]+.5),2.4);c.bal.forEach(o=>{o.visible=kb>.02;const p=o.userData.p??=o.position.clone();o.scale.setScalar(Math.max(.02,kb));o.rotation.z=.07*Math.sin(t*2.2)});
  c.lather.forEach(o=>o.visible=false);
  // mud
  X.s.updateMatrixWorld(true);for(const m of c.plan){m.w=c.body.localToWorld(m.h?V3(m.c.x,m.c.y,m.c.z):V3(m.c.x,m.c.y,m.c.z));const d=m.s==3?.35:.14,k=1-ss(seg(t,m.t-.02,m.t+d));m.o.forEach(o=>{o.visible=k>.02;if(m.s==3){o.userData.y??=o.position.y;o.position.y=o.userData.y-.22*(1-k);o.scale.setScalar(Math.max(.02,k))}else o.scale.setScalar(Math.max(.02,k))})}
  for(const{b,m,v,s}of bits){const z=t-m.t;b.visible=z>0&&z<.75;if(b.visible){b.position.set(m.w.x+v[0]*z,m.w.y+v[1]*z-5*z*z,m.w.z+.2+v[2]*z);b.scale.setScalar(s*(1-z));b.rotation.set(z*9,z*7,0)}}
  // fluff
  fluff(c,t,Math.max(0,f1*.5+f2*.35+(after?.12*wob(q,0,2.5,4):0)),after?0:f3,after?0:.03+.05*f3);
  if(after)c.squash(.16*wob(q,0,2.6,3.5));
  // the main character at the side of the tub
  const mood=t<T[2]?'smile':t<T[3]?'gasp':t<T[4]?'smile':t<T[4]+.55?'joy':t<T[6]?'gasp':t<T[8]?'smug':t<T[9]?'joy':t<T[10]?'sad':t<T[13]?'smile':t<B.pop?'scream':'joy';
  const mx=lerp(1.5,1.12,ss(seg(t,T[1]-.3,T[1]+.5)));me2.show(mx,0,-1.35,-.2,mood,t);me2.up.rotation.x=.06;
  const from=V3(CX,X.wy+1,CZ);
  // tools
  if(t<B.crown[1]+.2){const L=c.plan.filter(m=>m.s<3);let i=L.findIndex(m=>m.t>t);if(i<0)i=L.length-1;const b=L[i],a=L[Math.max(0,i-1)];const u=i==0?1:ss(seg(t,a.t,b.t));const pa=a.w.clone(),pb=b.w.clone();const p=pa.lerp(pb,u);p.z=Math.max(p.z+.35,1.0);if(p.y>4.3)p.z=.75;p.y-=.62*(1-ss(seg(t,.45,.8)));p.x+=.12*(1-seg(t,.5,.8));p.x+=.13*Math.sin(t*30);p.y+=.05*Math.cos(t*30);sp.visible=true;const out=ss(seg(t,B.crown[1],B.crown[1]+.2));p.lerp(V3(2.2,4.6,1),out);p.lerp(V3(1.0,3.0,1.0),ss(seg(t,T[2]-.02,T[2]+.2))*(1-ss(seg(t,T[3]-.1,T[3]+.2))));sp.position.copy(p);sp.rotation.set(.35,0,.22*Math.sin(t*30));reach(me2,me2.ArmR,p.clone().add(V3(.2,.05,-.1)))}
  const rin=ss(seg(t,T[6]+.1,T[6]+.5))*(1-ss(seg(t,B.rinse[1],B.rinse[1]+.35)));
  if(rin>.01){sh.visible=true;const p=V3(CX+.95+.18*Math.sin(t*7),5.75,.45).lerp(V3(2.8,5.6,.2),1-rin);sh.position.copy(p);sh.rotation.set(0,0,1.0);reach(me2,me2.ArmR,p.clone().add(V3(.45,-.1,0)))}
  if(t>B.rinse[0]&&t<B.rinse[1])dr.rain(t,CX+.12*Math.sin(t*7),5.35,2.3,.45,1.55);else dr.burst(0,0,0,0);
  const dk=ss(seg(t,T[10]+.1,T[10]+.45))*(1-ss(seg(t,B.pop,B.pop+.3)));
  if(dk>.01){dy.visible=true;const p=V3(1.05+.08*Math.sin(t*6),4.15+.14*Math.sin(t*4),.95).lerp(V3(2.7,3.6,.6),1-dk);dy.position.copy(p);dy.rotation.set(0,-.35,.12*Math.sin(t*4));reach(me2,me2.ArmR,p.clone().add(V3(.15,-.45,0)))}
  // puffs thrown off at the pop
  for(const{m,v,s}of wind){m.visible=q>0&&q<1.6;if(m.visible){const e=(1-Math.exp(-q*2.6))/1.3;m.position.set(CX+v[0]*e,3.6+v[1]*e*.6-.9*q*q,.4+v[2]*e*.5);m.scale.setScalar(Math.max(.01,s*(1-ss(seg(q,.7,1.6)))))}}
  const k=SPLIT?[0,CX,3.75,6.9,CX,3.35,0,36]:cam(t);if(SPLIT){me2.root.visible=sp.visible=sh.visible=dy.visible=false}const shk=t>B.rinse[0]&&t<B.rinse[1]?2.2:f3>0&&!after?2.5*f3:.6;shot(X,k.slice(1,7),k.slice(1,7),0,{t,fov:k[7],sh:shk});render(X);
  // 2D: water streaks from the dryer, sparkles
  if(!SPLIT&&dk>.8&&t>B.dry){const[x,y]=at(X,.62,4.15,.9);g.save();g.strokeStyle='rgba(255,255,255,.75)';g.lineCap='round';for(let i=0;i<7;i++){const p=((t*2.6+i*.37)%1),a=Math.PI+(i-3)*.13;g.lineWidth=9*(1-p);g.globalAlpha=1-p;g.beginPath();g.moveTo(x+Math.cos(a)*(20+230*p),y+Math.sin(a)*(20+230*p));g.lineTo(x+Math.cos(a)*(80+260*p),y+Math.sin(a)*(80+260*p));g.stroke()}g.restore()}
  const spark=(t0,t1,n,r)=>{if(t<t0||t>t1)return;const[x,y]=at(X,CX,3.5,.6);for(let i=0;i<n;i++){const p=((t-t0)*.9+i*.21)%1,a=i*2.4;star(x+Math.cos(a)*(r+i*24),y+Math.sin(a)*(r+i*30),52*Math.sin(p*Math.PI)*(1-seg(t,t1-.3,t1)),1,i%2?'#fff':'#ffe27a')}};
  spark(T[2]+.3,T[3]-.1,6,190);spark(T[8]-.1,T[9]-.1,12,230);spark(B.pop+.1,T[15]+.2,10,260);spark(B.crown[1]-.05,T[6]+.2,5,150);
  if(t>T[8]&&t<T[9])K.confetti(t,T[8]+.05,70,W/2,800);
  if(t>=B.pop)K.flash(.9*(1-seg(q,0,.22)));K.flash(.75*(1-seg(Math.abs(t-T[8]),0,.18)))}
// the spa: cat on the front desk, the owner on the other side
const S=[];const add=(t,f)=>S.push([t,f]);const base=t=>{F.hide();F.light(4,0,1,t>T[21]&&t<T[22]?8:-4,9,9);sky('#2f8fe6','#bfe8ff',t)};export const SPA={F:()=>F};
const DESK=[4.3,0,3.4,8];
const DX=3.6,DY=3.3,DZ=-1,FL=.55,BX=3.9,BZ=4.2;
const catDesk=(t,ry=0)=>{catpos(cc,DX,DY,DZ,ry);cc.idle(t,.8);fluff(cc,t,.85)};
const meDesk=(t,e)=>me.show(5.7,FL,-3.4,-.12,e,t).arms(.15,.08);
// the owner walks in, seen over the cat
add(T[15],(t,u,q)=>{base(t);catDesk(t,Math.PI);const z=lerp(14,5.5,u);bea.show(2.0,FL,z,Math.PI,'joy',t).walk(t);shot(F,[2.7,5.9,-7.2,2.9,4.1,4],[2.8,5.7,-6.4,2.9,4.1,4],u,{t,fov:44});render(F)});
const beaCU=(t,e,a,b,u)=>{base(t);bea.show(BX,FL,BZ,Math.PI,e,t);shot(F,[BX-.5,4.5,-2.4+a,BX,4.1,BZ],[BX-.3,4.5,-2.4+b,BX,4.15,BZ],u,{t,fov:42})};
add(T[16],(t,u)=>{beaCU(t,'shout',0,.5,u);bea.arms(1.3+.1*Math.sin(t*14),.15,.1,.1);render(F)});
add(T[17],(t,u)=>{beaCU(t,'angry',1.0,1.5,u);bea.Head.rotation.y=.22*Math.sin(t*11);bea.arms(.5,.5);render(F)});
add(T[18],(t,u)=>{base(t);catDesk(t,.1);cc.blink(t,[T[18]+.9]);meDesk(t,t<w(18,'mud')?'sideR':'grim');me.arms(.1,.1,1.6+.05*Math.sin(t*9),.1);shot(F,[5.9,5.2,8.2,4.1,4.3,-1.5],[5.6,5.1,7.2,4.1,4.35,-1.5],u,{t,fov:42});render(F)});
add(T[19],(t,u,q)=>{const m=E[19]+.12-T[19];if(q<m){beaCU(t,'gasp',1.6,2.1,q/m);bea.arms(.9,-.2);render(F)}else catCU(t)});
const catCU=t=>{base(t);catDesk(t,0);const q=t-E[19]-.12;cc.head.rotation.z=.22*ss(seg(q,0,.25));cc.blink(t,[],.9*ss(seg(q,.5,.7)));cc.squash(.12*wob(q,.05,3,4));shot(F,[DX+.3,4.9,4.6,DX,4.35,DZ],[DX+.1,4.8,4.0,DX,4.35,DZ],ss(seg(q,0,1.5)),{t,fov:40});render(F);if(q<.75)K.pop('Meow!',760,480,120,t,E[19]+.14,E[19]+1.0,{fill:'#ffd84d'})};
add(T[20],(t)=>catCU(t));
const JX=1.6;
add(T[21],(t,u,q)=>{base(t);const j=seg(q,.35,.9),e=j<1?'gasp':'joy';const ry=Math.PI-1.0;bea.show(4.1,FL,3.2,ry,e,t);bea.arms(1.25,j<1?.2:-.28);const tx=4.1+Math.sin(ry)*1.2,tz=3.2+Math.cos(ry)*1.2,ty=FL+1.95+(j==1?.05*Math.sin(t*3):0);catDesk(t);catpos(cc,lerp(DX,tx,j),lerp(DY,ty,j)+Math.sin(j*Math.PI)*1.7,lerp(DZ,tz,j),lerp(0,ry-.0,ss(j)));cc.idle(t,.6);cc.squash(j==0?-.18*seg(q,.05,.35):.14*wob(q,.9,3,4));if(j==1)cc.blink(t,[T[21]+1.5]);shot(F,[13,5.5,1.4,3.6,4.1,1.15],[9.6,4.9,.4,4.0,3.6,2.7],ss(u),{t,fov:54,fov1:42});render(F);if(j==1)K.hearts(q,.95,540,640,7,330)});
const half=document.createElement('canvas');half.width=W;half.height=H;const hc=half.getContext('2d');
add(T[22],(t,u,q)=>{const k=eo(seg(q,0,.25));SPLIT=1;washRoom(B.pop+1.62+.4*u);hc.drawImage(K.cv,0,0);washRoom(.12+.35*u);SPLIT=0;const o=W/2+W*.5*(1-k);g.save();g.beginPath();g.rect(o,0,W,H);g.clip();g.drawImage(half,o-W/2,0);g.restore();g.fillStyle='#fff';g.fillRect(o-7,0,14,H);
  const p=back(seg(q,.15,.4));text('4 YEARS',270,330,112,{k:p,fill:'#fff',stroke:'#2a1540'});text('1 BATH',810,330,112,{k:p,fill:'#ffd84d',stroke:'#2a1540'})});
S.sort((a,b)=>a[0]-b[0]);
export function frame(t){if(t<B.cut)washRoom(t);else{let i=S.length-1;while(i&&S[i][0]>t+1e-4)i--;const a=S[i][0],b=S[i+1]?.[0]??END;S[i][1](t,cl((t-a)/(b-a)),t-a)}
  hook(t);if(t<END&&t>T[1]-.03)cap(t);K.endcard(t,END-.05)}
// the whole hook line is there on frame one
const HOOK=[['THIS CAT HAS NOT','#fff'],['HAD A BATH IN','#fff'],['4 YEARS','#ffd84d']];
function hook(t){const k=1-ss(seg(t,T[1]-.12,T[1]+.05));if(k<=0)return;const gr=g.createLinearGradient(0,0,0,760);gr.addColorStop(0,`rgba(30,14,50,${.5*k})`);gr.addColorStop(1,'rgba(30,14,50,0)');g.fillStyle=gr;g.fillRect(0,0,W,760);HOOK.forEach(([s,c],i)=>text(s,W/2,[235,362,535][i],[108,108,190][i]*(1+(i==2?.05*wob(t,w(0,'four'),2.5,4):0)),{fill:c,stroke:'#2a1540',sw:.19,k:lerp(.9,1,k),a:k}))}
export const shots=[0,...T.slice(1)];
export const cues=[['music/SpaB',0,.55],['sfx/MudPlop',.02,.6],['sfx/SpongeLoop',.1,.5,T[2]-.2],['sfx/BrushSwish_1',.75,.6],['sfx/MudPlop',1.1,.6],['sfx/BrushSwish_2',1.5,.6],['sfx/MudPlop',2.4,.5],['sfx/BrushSwish_3',2.7,.6],['sfx/StepChime',T[2]+.3,.55],['sfx/SpongeLoop',T[3],.5,T[4]-T[3]],['sfx/BrushSwish_2',T[3]+.1,.6],['sfx/BrushSwish_1',T[3]+.7,.6],['sfx/StepChime',T[4]+.05,.55],['sfx/SpongeLoop',B.crown[0],.5,B.crown[1]-B.crown[0]],['sfx/MudPlop',B.crown[1]-.25,.7],['sfx/RevealChime',B.crown[1]-.1,.4],['sfx/RinseLoop',B.rinse[0],.9,B.rinse[1]-B.rinse[0]],['sfx/PetReveal',T[8]-.02,.7],['sfx/Meow_3',T[9]+.95,.45],['sfx/DryerHum',B.dry,.5,B.pop-B.dry],['sfx/BubblePop_1',T[11],.6],['sfx/BubblePop_2',T[12],.6],['sfx/StarUp',B.big,.4],['sfx/BubblePop_3',B.pop,.9],['sfx/GiftClaim',B.pop+.03,.5],['sfx/Meow_1',E[19]+.12,.75],['sfx/CatLeave',T[21]+.33,.4],['sfx/BowPop',T[21]+.9,.6],['sfx/Purr_1',T[21]+1.0,.9],['sfx/StepChime',T[22]+.1,.5],['sfx/RevealChime',END,.6]];
