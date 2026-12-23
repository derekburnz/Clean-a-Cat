import {THREE,W,H,cl,seg,ss,eo,back,lerp,wob,rng,load,g,stage,cat,text,words,logo,pill,star,bubble,bokeh,proj,draw3,aim} from './lib.js';
export const DUR=14;
const T0=1.7,SL=.92,N=5,RIN=T0+SL*N+.15,RE=RIN+1.7,SH=RE+.05,SE=SH+.8,BOW=SE+.15;
export const cues=[['music/SpaA',0,.5],['sfx/MudPlop',.12,.7],['sfx/Meow_3',.75,.5],['sfx/BubblePop_1',T0-.12,.6]];
const ORDER=[[1,6,11,10],[3,4],[2,5,9,13],[7,8,19,20],[17,18,15,16,12,14]];
let st,c,sp,shw,foam=[],bow,drops,muds=[],wz=2.587,bits=[];const r=rng(5);
const order=[];ORDER.forEach((s,i)=>s.forEach((m,j)=>order.push([m,T0+i*SL+.22+j*(SL-.34)/s.length,i])));
order.forEach(([m,t],i)=>{cues.push([i%2?'sfx/MudPlop':`sfx/BubblePop_${i%3+1}`,t,.5])});
for(let i=0;i<N;i++){cues.push([`sfx/BrushSwish_${i%3+1}`,T0+i*SL+.08,.55],[`sfx/BrushSwish_${(i+1)%3+1}`,T0+i*SL+.45,.5])}
cues.push(['sfx/SpongeLoop',T0,.28,2],['sfx/SpongeLoop',T0+2,.28,2],['sfx/RinseLoop',RIN,.5,1.7],['sfx/FoamDrop',RIN+.5,.5],['sfx/FurShake',SH,1.1],['sfx/RevealChime',SE,.7],['sfx/BowPop',BOW,.8],['sfx/Meow_1',BOW+.45,.55],['sfx/StepChime',BOW+1.3,.35],['sfx/Purr_1',BOW+1.5,.7]);
const TG=[[-.42,1.28,.62],[0,1.66,.36],[.44,1.2,.6],[0,.72,.5],[.02,.38,.55]];
export async function init(){st=stage();const bath=await load('bath');st.s.add(bath);
  c=await cat('Marshmallow_dirty',1.5);c.root.position.set(-.1,wz-.48,-.05);st.s.add(c.root);for(const k in c.mud)c.mud[k].forEach(o=>o.material.color.setRGB(1.12,.84,.62));
  for(const l of c.lather){l.userData.t=T0+(l.userData.h?1.1:1.9+2.2*r());}
  // foam on the water
  const mo=await load('mound');[[-1.25,-.35,1],[1.2,-.4,1.15],[.95,.5,.75],[-1.2,.45,.7],[1.75,.1,.9],[-1.75,.1,.75]].forEach(([x,z,s])=>{const m=mo.clone(true);m.position.set(x,wz-.02,z);m.scale.setScalar(s);st.s.add(m)});
  // foam puffs that pop up where the sponge has been
  const pf=[await load('puff1'),await load('puff2'),await load('puff3')];
  const P=[[-.5,1.42,.36,0],[-.5,1.05,.12,0],[-.15,1.72,.2,1],[.2,1.7,.1,1],[0,1.62,.42,1],[.5,1.44,.36,2],[.52,1.08,.12,2],[-.18,.72,.36,3],[.2,.66,.38,3],[.42,.55,.0,3],[-.42,.55,.0,3],[0,.42,.5,4],[-.32,.26,.34,4],[.33,.26,.34,4],[.45,.2,.0,4],[-.45,.2,.0,4],[-.02,.12,.52,4]];
  P.forEach(([x,y,z,s],i)=>{const f=pf[i%3].clone(true);const h=y>1;const hp=c.head.position;const q=new THREE.Group();q.add(f);
    if(y>1.6){q.position.set(x,y-.0,z);q.rotation.x=-1.2}else{q.position.set(x,y,z);q.rotation.y=Math.abs(x)>.38?Math.sign(x)*(z<.4?1.35:.5):0}
    if(h){q.position.sub(hp);c.head.add(q)}else c.body.add(q);q.userData={t:T0+s*SL+.35+(i%3)*.17,k:.52+.12*(i%2),y:q.position.y,d:r()*.35};foam.push(q)});
  sp=await load('sponge');sp.scale.setScalar(.95);st.s.add(sp);
  shw=new THREE.Group();{const q=await load('shower');q.rotation.y=-Math.PI/2;shw.add(q)}shw.scale.setScalar(1.7);st.s.add(shw);
  bow=await c.bow('pink',.8);
  const dg=new THREE.CapsuleGeometry(.022,.22,2,6),dm=new THREE.MeshBasicMaterial({color:0x8fd8ff,transparent:true,opacity:.85});drops=Array.from({length:70},()=>{const m=new THREE.Mesh(dg,dm);st.s.add(m);m.userData={x:r(),z:r(),p:r()};return m});
  const bg=new THREE.BoxGeometry(.09,.09,.09),bm=new THREE.MeshLambertMaterial({color:0x7a4e2d});
  order.forEach(([m,t])=>{for(let i=0;i<4;i++){const b=new THREE.Mesh(bg,bm);st.s.add(b);const p=(c.mud[m]?.[0]?.userData.c??new THREE.Vector3(0,1,.5)).clone().multiplyScalar(1.5).add(c.root.position);p.z+=.25;b.userData={t,p,v:[(r()-.5)*3.2,1.6+r()*1.6,.8+r()*1.4],s:.6+r()};bits.push(b)}});
}
export function frame(t){
  const clean=order.filter(o=>o[1]<=t).length/order.length;
  bokeh(t,'#4fbfd8','#8fe0e6');
  // cat
  const shake=t>SH&&t<SE?Math.sin((t-SH)*52)*Math.sin(seg(t,SH,SE)*Math.PI):0;
  const scr=t>T0&&t<RIN?Math.sin(t*15)*.035:0;
  c.idle(t,shake?0:1);c.root.rotation.y=.16*Math.sin(t*.5)*(shake?0:1)+shake*.22;c.head.rotation.z+=scr+shake*.42;
  c.squash(.05*wob(t,.1,2.4,4)+.16*wob(t,BOW,3,4)+.012*Math.sin(t*4));
  c.root.position.y=wz-.48+.42*Math.max(0,Math.sin(seg(t,BOW+.35,BOW+.8)*Math.PI));
  c.blink(t,[.9,1.15,BOW+.9,BOW+2.4],t<SE?ss(seg(t,T0+.5,T0+.7))*(1-ss(seg(t,T0+SL*2.6,T0+SL*2.7)))+ss(seg(t,RIN,RIN+.15))*(1-ss(seg(t,SE-.1,SE+.05))):0);
  for(const[m,tt]of order){const k=1-ss(seg(t,tt,tt+.16));(c.mud[m]||[]).forEach(o=>{o.visible=k>.02;o.scale.setScalar(Math.max(.02,k))})}
  const rin=t-RIN;
  for(const l of c.lather){const k=back(seg(t,l.userData.t,l.userData.t+.3))*(1-ss(seg(rin,.25+.5*(1.7-l.userData.c.y)/1.7,.8+.5*(1.7-l.userData.c.y)/1.7)));l.visible=false;l.scale.setScalar(Math.max(.02,k))}
  for(const f of foam){const o=f.userData,go=seg(rin,.2+o.d,.95+o.d);const k=back(seg(t,o.t,o.t+.28))*(1-ss(go));f.visible=k>.02;f.scale.setScalar(Math.max(.02,k*o.k*(1+.04*Math.sin(t*6+o.d*20))));f.position.y=o.y-.5*go*go}
  // sponge path
  const si=cl((t-T0)/SL,0,N-.001),i=Math.floor(si),fr=si-i;const a=TG[i],b=TG[Math.min(i+1,N-1)],mv=ss(seg(fr,.84,1));
  let x=lerp(a[0],b[0],mv),y=lerp(a[1],b[1],mv),z=lerp(a[2],b[2],mv);const on=seg(t,T0-.45,T0),off=seg(t,RIN-.2,RIN+.2);
  const rub=fr<.86?Math.sin((t-T0)*24)*.17:0;
  sp.visible=on>0&&off<1;sp.position.set((x+rub)*1.5-.1+2.6*(1-eo(on))+3*off*off,y*1.5+wz-.48+Math.abs(rub)*.25+1.6*(1-eo(on))+off,z*1.5+.12);sp.rotation.set(.25,-.25*x,-.2+rub*1.1);
  // shower
  const s1=eo(seg(t,RIN-.25,RIN+.1)),s2=ss(seg(t,RE-.1,RE+.25));shw.visible=s1>0&&s2<1;const sx=.55*Math.sin((t-RIN)*3.6);
  shw.position.set(sx+.85+3.2*(1-s1)+3.4*s2,5.35+1.2*(1-s1)+s2,1.0);shw.rotation.set(0,0,1.13+.07*Math.sin(t*4));
  const wet=t>RIN+.08&&t<RE;drops.forEach(d=>{const u=d.userData,p=(u.p+t*2.1)%1;d.visible=wet;d.position.set(sx*(1-.2*p)+(u.x-.5)*(.7+1.5*p),lerp(5.3,2.6,p),.95+(u.z-.5)*(.6+.5*p));});
  if(t>SH&&t<SE+.35){drops.forEach((d,i)=>{const u=d.userData,p=(u.p*.7+seg(t,SH+.05,SE+.3)*1.4)%1;const A=u.x*6.283,ra=.8+3*p;d.visible=p>.04&&t>SH+.08;d.position.set(Math.cos(A)*ra-.1,3.7+Math.sin(A)*ra-1.2*p*p,.9);d.rotation.z=A+1.57})}else drops.forEach(d=>d.rotation.z=0);
  for(const b of bits){const u=b.userData,q=t-u.t;b.visible=q>0&&q<.7;if(b.visible){b.position.set(u.p.x+u.v[0]*q,u.p.y+u.v[1]*q-5.5*q*q,u.p.z+u.v[2]*q);b.scale.setScalar(u.s*(1-q));b.rotation.set(q*9,q*7,0)}}
  bow.scale.setScalar(bow.userData.k*Math.max(.001,back(seg(t,BOW,BOW+.3),3)));
  // camera: in on the cat, a little out at the end
  const z1=ss(seg(t,1,2.2)),z2=ss(seg(t,SE-.1,SE+.6));const D=lerp(lerp(15.6,13.0,z1),14.6,z2);const ty=lerp(lerp(3.55,3.95,z1),3.75,z2);
  aim(st.cam,1.1*Math.sin(t*.35+.2),ty+2.1,D,0,ty,0);draw3(st);
  // bubbles in front
  for(let i=0;i<9;i++){const p=(t*.16+i*.137)%1,on=cl(t-1.5);bubble(120+((i*397)%860)+30*Math.sin(t*1.4+i),1650-1300*p,(16+i*5)*on,(1-p)*on)}
  // text
  const o1=1-ss(seg(t,T0+.2,T0+.45));if(o1>0)words(['Can we get','this cat *clean?'],W/2,300,112,t,0,{still:true,t:{a:o1}});
  if(t>T0+.3&&t<SE+.1){const k=back(seg(t,T0+.4,T0+.7))*(1-seg(t,SE-.1,SE+.1));if(k>0){g.save();g.translate(W/2,330);g.scale(k,k);const w=700,h=74;g.fillStyle='#4b2673';g.beginPath();g.roundRect(-w/2-12,-h/2-12,w+24,h+24,50);g.fill();g.fillStyle='#8a63b5';g.beginPath();g.roundRect(-w/2,-h/2,w,h,40);g.fill();
      let v=0;for(const[,tt]of order)v+=ss(seg(t,tt,tt+.2));v=.9*v/order.length+.1*seg(t,RIN,RE);g.save();g.beginPath();g.roundRect(-w/2,-h/2,w,h,40);g.clip();const gr=g.createLinearGradient(0,-h/2,0,h/2);gr.addColorStop(0,'#8ff0c0');gr.addColorStop(1,'#35c98a');g.fillStyle=gr;g.fillRect(-w/2,-h/2,w*v,h);g.restore();
      text(Math.round(v*100)+'% clean',0,0,60,{});g.restore()}}
  const e=SE+.1;if(t>e){for(let i=0;i<10;i++){const A=i*.63+.3,p=((t-e)*.55+i*.23)%1;star(W/2+Math.cos(A)*(330+80*p),930+Math.sin(A)*(330+90*p),44*Math.sin(p*Math.PI)*seg(t,e,e+.3),1,i%2?'#fff':'#fff2a8')}
    logo(W/2,235,122,back(seg(t,e+.75,e+1.1)),t);words(['How fluffy, *1 *to *10?'],W/2,410,92,t,e+1.2);pill('Play on Roblox',W/2,1560,66,back(seg(t,e+1.9,e+2.2)))}
}
