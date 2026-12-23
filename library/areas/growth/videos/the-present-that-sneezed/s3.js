import * as K from './kit.js';import {front,wash,town,at} from './sets.js';
const{THREE,V3,W,H,g,shot,render,sky,seg,ss,eo,back,lerp,cl,wob,catpos,trot,text,star,load}=K;
const D=await(await fetch('s3.json')).json(),T=D.S.map(s=>s[0]),E=D.S.map(s=>s[1]);const w=(s,n)=>D.W.find(q=>q[3]==s&&q[0].toLowerCase().startsWith(n))[1];
const END=D.end;export const DUR=END+2.4;const cap=K.captions(D,['present','sneezed','achoo','meowed','pop','candy','cane','peppermint','head','presents','everywhere','bigger','bathtub','merry','christmas']);
let F,Q,me,m2,g1,pep,pw,y0,boxes=[],cats=[];
const TI=[[1,1,1],[1,.62,.62],[.62,.86,1],[.66,1,.74],[1,.9,.55],[.86,.72,1]];
async function gift(st,k,c){const m=await load('gift'),G=new THREE.Group();G.add(m);m.scale.setScalar(k);const p={root:G};m.traverse(o=>{if(o.isMesh){o.material=o.material.clone();o.material.color.setRGB(...TI[c%6])}});p.lid=m.children.find(o=>/Lid/.test(o.name));p.ly=p.lid.position.y;p.k=k;
  p.show=(x,y,z,ry=0)=>{G.visible=true;G.position.set(x,y,z);G.rotation.set(0,ry,0);G.scale.setScalar(1);p.lid.position.set(0,p.ly,0);p.lid.rotation.set(0,0,0);p.lid.visible=true;return p};
  p.sneeze=(t,t0)=>{const q=t-t0;if(q<-.3||q>.8)return;const a=seg(q,-.3,0),b=q>0?Math.exp(-q*5):0;G.scale.set(1-.08*a*(q<0)+.16*b*Math.cos(q*22),1+.1*a*(q<0)-.2*b*Math.cos(q*22),1-.08*a*(q<0)+.16*b*Math.cos(q*22));if(q>0){p.lid.position.y=p.ly+1.1*Math.max(0,Math.sin(seg(q,0,.42)*Math.PI));p.lid.rotation.z=.25*Math.sin(seg(q,0,.42)*Math.PI)}};
  p.open=(q,s=1)=>{if(q<=0)return;p.lid.position.set(s*2.4*q,p.ly+7*q-7*q*q,-1.6*q);p.lid.rotation.set(-q*3,0,-s*q*5);p.lid.visible=q<1.2};
  st.add(p);return p}
export async function init(){F=await front(1);Q=await town();Q.s.traverse(o=>{if(/_Lights_/.test(o.name)||/_Lights_/.test(o.parent?.name||''))o.visible=false});me=F.add(await K.person('MeGirlWinter'));m2=Q.add(await K.person('MeGirlWinter'));
  g1=await gift(F,.85,0);pep=F.add(await K.kitty('cat_Peppermint',1.05));pw=Q.add(await K.kitty('cat_Peppermint',1.05));
  const r=K.rng(8);y0=Q.y(0,50);
  // presents all over the square
  const spots=[[-1.9,51.5,.85],[1.7,52,.8],[-3.6,49,.95],[3.5,48.8,1],[.2,48.6,.8],[-5.6,46,1.1],[5.6,46.2,1.05],[-1.8,45.8,.9],[2.1,45.6,.95],[-3.9,43,1],[4.2,43,.95],[0,43.2,1.05],[-6.8,42.5,1],[7,42.6,1.1],[-2.2,40.8,.95],[2.3,40.8,1]];
  for(let i=0;i<spots.length;i++){const[x,z,k]=spots[i];const b=await gift(Q,k,i);b.at=[x,Q.y(x,z),z,(r()-.5)*.7];b.t0=r();boxes.push(b)}
  const N=['Glacier','Wisp','Lullaby','Rainbow','Frosty','Ember','Candyfloss','Cosmo','Marshmallow','Sunbeam','Snowdrop','Galaxy','Cherry','Thunder','Starcoat','Comet'];for(let i=0;i<N.length;i++)cats.push(Q.add(await K.kitty('cat_'+N[i],1.0*spots[i][2]/.85)));
}
const S=[];const add=(t,f)=>S.push([t,f]);const base=(st,t,s=1)=>{st.hide();sky('#4a86d8','#d8ebff',t)};
const fin=(st,t)=>{render(st);K.snow(t)};
const achoo=(st,p,t,t0,sz=150,dx=0,s='ACHOO!')=>{const q=t-t0;if(q<0||q>.75)return;const[x,y]=at(st,p[0],p[1],p[2]);K.puff(x+dx,y,seg(q,0,.5),1.3);text(s,cl(x+dx,330,W-330),Math.min(y-170,430)-60*eo(seg(q,0,.5)),sz,{k:back(seg(q,0,.18),3),a:1-seg(q,.6,.75),rot:-.08,fill:'#8fe8ff',stroke:'#1d3b7a'})};
const GX=5,GZ=25.2,gy=.05;const SN=w(0,'sneezed');
add(0,(t,u,q)=>{base(F,t);g1.show(GX,gy,GZ,.12);const j=Math.max(0,Math.sin(t*9))*(t<SN-.3?1:0);g1.root.rotation.z=.05*Math.sin(t*27)*j;g1.sneeze(t,SN);me.show(5,0,20.2,0,t<SN?'neutral':'gasp',t);if(t>SN){me.arms(1.6,.5);me.up.position.y=.35*Math.max(0,Math.sin(seg(t,SN,SN+.35)*Math.PI))}else me.walk(t);if(t<SN-.6)me.root.position.z=lerp(18.6,20.2,seg(t,0,SN-.6));else if(t<SN){me.LegL.rotation.x=me.LegR.rotation.x=0}shot(F,[5.6,2.1,33.6,5,2.5,24],[5.1,2.4,32,5,2.3,24],u,{t,fov:42});fin(F,t);achoo(F,[5,2.6,GZ],t,SN,165)});
const close=(t,u,e,yaw)=>{base(F,t);me.show(5,0,24,0,e,t);me.Head.rotation.y=yaw;shot(F,[5,4.5,29.3,5,4.3,24],[5,4.5,28.8,5,4.3,24],u,{t,fov:40});fin(F,t)};
add(T[1],(t,u)=>close(t,u,'sideL',-.55*ss(seg(t,T[1],T[1]+.2))));add(T[2],(t,u)=>close(t,u,'sideR',lerp(-.55,.55,ss(seg(t,T[2],T[2]+.25)))));
const A3=w(3,'achoo');
add(T[3],(t,u)=>{base(F,t);g1.show(GX,gy,GZ,.12);g1.sneeze(t,A3);shot(F,[5.4,2.3,31,5,1.7,25],[5.1,2.2,30,5,1.7,25],u,{t,fov:42});fin(F,t);achoo(F,[5,2.6,GZ],t,A3,170)});
const holdBox=(t,e,shk)=>{me.show(5,0,23.6,0,e,t).arms(1.35,.12);g1.show(5+.16*Math.sin(t*26)*shk,1.75+.06*Math.sin(t*31)*shk,25.05,.0);g1.root.scale.setScalar(.72);g1.root.rotation.z=.16*Math.sin(t*26)*shk};
add(T[4],(t,u,q)=>{base(F,t);holdBox(t,'happy',seg(q,.25,.4)*(1-seg(u,.85,1)));me.Head.rotation.y=.35;me.Head.rotation.z=.12;shot(F,[5.3,4.3,32.4,5,3.3,24],[5.1,4.2,31.4,5,3.4,24],u,{t,fov:42});fin(F,t)});
const MW=w(5,'meowed');
add(T[5],(t,u,q)=>{base(F,t);holdBox(t,t<MW-.05?'wide':'scream',t>MW?.35*(1-seg(t,MW,MW+.5)):0);if(t>MW)me.up.position.y=.2*Math.sin(seg(t,MW,MW+.3)*Math.PI);shot(F,[5.1,4.4,31.2,5,3.5,24],[5,4.5,29.6,5,3.8,24],ss(seg(t,MW-.1,MW+.1)),{t,fov:42});fin(F,t);const[x,y]=at(F,5,3.4,25.8);K.pop('MEOW!',x,330,180,t,MW,T[6],{fill:'#ffd84d',stroke:'#7a2a4a',rot:.07})});
add(T[6],(t,u,q)=>{base(F,t);const pull=.12*Math.sin(t*24)*u;g1.show(GX,gy,GZ,0);g1.lid.position.y=g1.ly+.1*Math.abs(Math.sin(t*12))*u;g1.root.scale.set(1-.05*u,1+.08*u,1);me.show(5,0,22.9,0,'grim',t).arms(1.05,.05);me.up.rotation.x=.22;me.up.position.y=pull;me.Head.rotation.x=-.05;shot(F,[5.6,3.6,32.4,5,2.7,24],[5.1,3.4,31.2,5,2.7,24],u,{t,fov:42,sh:1});fin(F,t)});
add(T[7],(t,u,q)=>{base(F,t);g1.show(GX,gy,GZ,0);g1.open(q*1.1);const j=back(seg(q,0,.35),2.4);catpos(pep,GX,gy-.6+1.35*j+.7*Math.sin(seg(q,0,.5)*Math.PI),GZ,0);pep.squash(.22*wob(q,.05,2.6,3.5));me.show(5,0,21.8,0,'gasp',t).arms(1.9,.6);shot(F,[5.2,2.8,32,5,2.6,25],[5,2.7,31,5,2.4,25],u,{t,fov:42,sh:1.5});render(F);K.confetti(t,T[7]-.03,110,W/2,1050);K.snow(t);const[x,y]=at(F,5,2.2,GZ);K.puff(x,y,seg(q,0,.45),2)});
const inBox=(t)=>{g1.show(GX,gy,GZ,0);g1.lid.visible=false;catpos(pep,GX,gy+.75,GZ,0);pep.idle(t)};
add(T[8],(t,u)=>{base(F,t);inBox(t);pep.blink(t,[T[8]+.6]);K.rays(W/2,900,t,.6);shot(F,[4.4,2.6,30.8,5,1.7,25],[5.3,2.5,30.0,5,1.75,25],u,{t,fov:40});fin(F,t)});
add(T[9],(t,u)=>{base(F,t);inBox(t);pep.head.rotation.z=.18*Math.sin(t*3.5);me.show(5.9,0,22.6,-.1,'joy',t).arms(2.6+.2*Math.sin(t*14),.35);shot(F,[5.1,3.4,33,5.3,2.2,24],[5.1,3.4,32.2,5.3,2.25,24],u,{t,fov:42});fin(F,t);K.pop('PEPPERMINT',W/2,250,142,t,w(9,'peppermint')-.05,T[10],{fill:'#fff',stroke:'#d23b4b'})});
const topY=5.05;
add(T[10],(t,u,q)=>{base(F,t);const j0=w(10,'climbed')-T[10],k=seg(q,j0,j0+.75);me.show(5,0,24,0,k<1?'worried':'happy',t).arms(.2,.25);me.Head.rotation.set(0,0,0);if(q<j0){catpos(pep,3.5,0,25.6,.6);pep.squash(-.18*seg(q,j0-.3,j0))}else{catpos(pep,lerp(3.5,5,ss(k)),lerp(0,topY,k)+Math.sin(k*Math.PI)*1.5,lerp(25.6,24.05,k),lerp(.6,0,k));if(k>=1){pep.squash(.16*wob(q,j0+.75,3,4));me.up.position.y=-.12*Math.max(0,Math.exp(-(q-j0-.75)*6));pep.root.position.y+=me.up.position.y;pep.idle(t,.6)}}shot(F,[5.2,3.6,34,5,3.2,24],[5,4.6,33.2,5,4.2,24],ss(seg(q,j0,j0+.7)),{t,fov:42});fin(F,t)});
const head=(t,e,o={})=>{me.show(5,0,24,0,e,t).arms(.1,.05);me.Head.rotation.set(0,0,0);catpos(pep,5,topY,24.05,0);pep.idle(t,.4);shot(F,[5,5.3,32.4,5,4.9,24],[5,5.3,31.6,5,4.95,24],o.u??0,{t,fov:42})};
add(T[11],(t,u)=>{base(F,t);head(t,'neutral',{u});me.face(u>.5?'sideR':'sideL',t);pep.head.rotation.y=u>.5?.5:-.5;fin(F,t)});
add(T[12],(t,u,q)=>{base(F,t);head(t,'wide',{u:1});me.face('wide',1);pep.eyes.forEach(e=>e.scale.setScalar(1));fin(F,t);text('Achoo!',W-300,700,130,{k:back(seg(q,0,.18),3),fill:'#8fe8ff',stroke:'#1d3b7a',rot:.12})});
add(T[13],(t,u,q)=>{base(F,t);head(t,'wide');pep.head.rotation.y=.5*Math.sin(q*13)*(1-u*.5);me.face('worried',1);shot(F,[5,6.4,30.4,5,6.0,24],[5,6.4,29.9,5,6.0,24],u,{t,fov:40});fin(F,t)});
// the square behind
const field=(t,f)=>{boxes.forEach((b,i)=>{b.show(...b.at);const q=(t*1.25+b.t0*3)%1.6;b.root.rotation.z=.05*Math.sin(t*28+i)*(q<.5?1:0);f?.(b,i)})};
add(T[14],(t,u,q)=>{base(Q,t);field(t);const a=ss(seg(q,.15,.75));m2.show(0,y0,55.5,Math.PI*a,'wide',t);m2.Head.rotation.set(0,-.3*(1-a),0);catpos(pw,0,y0+topY,55.5,Math.PI*a);pw.idle(t,.3);shot(Q,[0,y0+5.6,65,0,y0+4.6,54],[0,y0+6.6,66.5,0,y0+4.4,50],ss(seg(q,.3,1)),{t,fov:44});fin(Q,t)});
const sn=(k,i)=>add(T[k],(t,u,q)=>{base(Q,t);const b=boxes[i];field(t);b.show(...b.at);b.sneeze(t,T[k]+.06);const[x,y,z]=b.at;shot(Q,[x+.4,y+2.6,z+6.4,x,y+1.5,z],[x+.1,y+2.4,z+5.8,x,y+1.5,z],u,{t,fov:42,sh:1.4});fin(Q,t);achoo(Q,[x,y+2.5,z],t,T[k]+.06,180)});
sn(15,1);sn(16,0);sn(17,4);
add(T[18],(t,u,q)=>{base(Q,t);field(t);m2.show(0,y0,56.2,Math.PI,'wide',t).arms(.1,.1+.0);catpos(pw,0,y0+topY,56.2,Math.PI);pw.idle(t,.3);shot(Q,[0,y0+7.0,65.5,0,y0+4.0,48],[0,y0+8.2,68,0,y0+4.4,46],ss(u),{t,fov:46});fin(Q,t)});
add(T[19],(t,u,q)=>{base(Q,t);field(t,(b,i)=>b.sneeze(t,T[19]+(i%5)*.13));m2.show(0,y0,54.4,0,'scream',t).arms(2.75,.45);m2.up.position.y=.06*Math.sin(t*30);catpos(pw,0,y0+topY,54.4,0);pw.idle(t,.3);shot(Q,[0,y0+6.2,66,0,y0+4.4,50],[0,y0+6.0,64,0,y0+4.5,50],u,{t,fov:44,sh:1.6});fin(Q,t)});
const popped=(t,i,t0)=>{const b=boxes[i],c=cats[i],q=t-t0;const[x,y,z,ry]=b.at;b.show(...b.at);if(q>0){b.open(q*1.1,i%2?1:-1);const j=back(seg(q,0,.32),2.4);catpos(c,x,y-.5+1.25*j*b.k/.85+.6*Math.sin(seg(q,0,.45)*Math.PI),z,ry*.5);c.idle(t+i,1);c.squash(.2*wob(q,.05,2.6,3.5))}};
[[20,4],[21,1],[22,3],[23,0]].forEach(([k,i])=>add(T[k],(t,u,q)=>{base(Q,t);field(t);popped(t,i,T[k]);const[x,y,z]=boxes[i].at;shot(Q,[x+.5,y+2.9,z+7,x,y+2.1,z],[x+.1,y+2.7,z+6.3,x,y+2.0,z],u,{t,fov:42,sh:1.4});render(Q);K.confetti(t,T[k]-.02,60,W/2,1000);K.snow(t);const p=at(Q,x,y+2,z);K.puff(...p,seg(q,0,.4),1.7)}));
const party=(t,hop)=>{boxes.forEach((b,i)=>popped(t,i,T[23]-.6-i*.05));boxes.forEach((b,i)=>{b.lid.visible=false;if(hop)cats[i].root.position.y+=.4*Math.abs(Math.sin(t*6+i*1.3))})};
add(T[24],(t,u,q)=>{base(Q,t);party(t);m2.show(0,y0,54.2,0,'worried',t).arms(.75,.8);m2.Head.rotation.z=.1*Math.sin(t*3);catpos(pw,0,y0+topY,54.2,0);pw.idle(t,.5);shot(Q,[0,y0+5.6,65,0,y0+4.2,52],[0,y0+5.4,63.4,0,y0+4.4,52],u,{t,fov:44});fin(Q,t)});
add(T[25],(t,u,q)=>{base(Q,t);party(t,1);m2.show(0,y0,54.2,0,'joy',t).arms(2.75+.2*Math.sin(t*12),.45);m2.up.position.y=.25*Math.abs(Math.sin(t*6));catpos(pw,0,y0+topY+m2.up.position.y,54.2,0);pw.idle(t);shot(Q,[0,y0+6,64,0,y0+4.4,52],[0,y0+7.6,65.5,0,y0+4.2,50],eo(u),{t,fov:44,fov1:52});render(Q);K.confetti(t,T[25],130,W/2,700);K.snow(t);K.pop('Merry Christmas!',W/2,260,122,t,T[25]+.05,END,{fill:'#fff',stroke:'#c22f43'})});
S.sort((a,b)=>a[0]-b[0]);
export function frame(t){let i=S.length-1;while(i&&S[i][0]>t+1e-4)i--;const a=S[i][0],b=S[i+1]?.[0]??END;S[i][1](t,cl((t-a)/(b-a)),t-a);if(t<END&&t<T[25])cap(t);K.endcard(t,END-.05)}
export const shots=S.map(s=>s[0]);
const pp=(k)=>[['sfx/CrateOpen',T[k],.8],['sfx/BowPop',T[k]+.03,.7]];
export const cues=[['music/XmasBells',0,.6],['sfx/BoxRustle',.1,.8],['sfx/BoxRustle',.9,.7],['sfx/BubblePop_1',SN,.9],['sfx/BoxThud',SN+.4,.6],['sfx/BubblePop_2',A3,.9],['sfx/BoxThud',A3+.4,.5],['sfx/BoxRustle',T[4]+.25,1],['sfx/CollarJingle',T[4]+.3,.6],['sfx/Meow_1',MW,1.1],['sfx/BoxRustle',T[6],.7],...pp(7),['sfx/PetReveal',T[7]+.1,.6],['sfx/Meow_2',T[8]+.5,.5],['sfx/StepChime',w(9,'peppermint'),.4],['sfx/CatLeave',w(10,'climbed'),.5],['sfx/BowPop',w(10,'climbed')+.75,.7],['sfx/Purr_1',w(10,'climbed')+.9,.7],['sfx/BoxThud',T[12]+.3,.35],['sfx/Meow_3',T[13]+.1,.4],['sfx/BubblePop_1',T[15]+.06,.7],['sfx/BubblePop_2',T[16]+.06,.7],['sfx/BubblePop_3',T[17]+.06,.7],['sfx/VisitorChime',T[18],.5],['sfx/BoxRustle',T[19],.9],...pp(20),...pp(21),...pp(22),...pp(23),['sfx/Meow_1',T[20]+.2,.5],['sfx/Meow_2',T[21]+.2,.5],['sfx/Meow_3',T[22]+.2,.5],['sfx/Meow_1',T[23]+.3,.5],['sfx/Meow_2',T[24]+.8,.4],['sfx/GiftClaim',T[25],.6],['sfx/CollarJingle',T[25]+.3,.6],['sfx/RevealChime',END,.6]];
