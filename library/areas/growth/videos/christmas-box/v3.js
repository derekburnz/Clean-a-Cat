import {THREE,W,H,cl,seg,ss,eo,back,lerp,wob,rng,load,g,stage,cat,text,words,logo,pill,star,proj,draw3,aim} from './lib.js';
export const DUR=11.5;
const PK=2.0,DN=3.75,POP=4.75;const K=1.45;
export const cues=[['music/XmasBells',0,.55],['sfx/BoxRustle',.25,.8],['sfx/BoxRustle',1.0,.9],['sfx/Meow_3',1.45,.45],['sfx/BubblePop_2',PK,.6],['ui/Ui_Click',PK+.65,.4],['ui/Ui_Click',PK+1.0,.4],['sfx/BoxThud',DN+.12,.7],['sfx/BoxRustle',DN+.42,1],['sfx/CrateOpen',POP-.05,.8],['sfx/Meow_1',POP+.35,.6],['sfx/PetReveal',POP+.2,.5],['sfx/CollarJingle',POP+1.4,.5],['sfx/Purr_2',POP+2.6,.7]];
let st,c,gift,box,lid,conf=[];const r=rng(9);const flakes=Array.from({length:90},()=>({x:r()*W,y:r()*2000,r:3+r()*9,v:90+r()*170,p:r()*7}));
export async function init(){st=stage({nofloor:true,sky:0xeaf4ff,gr:0xc9d6f2,hi:2.0});
  const snow=new THREE.Mesh(new THREE.SphereGeometry(60,96,48),new THREE.MeshLambertMaterial({color:0xf4f9ff}));snow.position.y=-60;snow.receiveShadow=true;st.s.add(snow);
  const gm=new THREE.MeshLambertMaterial({color:0x3f9a70,flatShading:true}),wm=new THREE.MeshLambertMaterial({color:0xfafdff,flatShading:true}),tm=new THREE.MeshLambertMaterial({color:0x8a5a3a});
  [[-3.1,-4,1.25],[3.0,-4.6,1.4],[-1.7,-7.5,1.2],[1.9,-8.5,1.3],[-4.6,-8,1.6],[4.9,-9,1.7]].forEach(([x,z,s])=>{const T=new THREE.Group();const k=new THREE.Mesh(new THREE.CylinderGeometry(.2,.24,.7,8),tm);k.position.y=.3;T.add(k);
    [[1.15,1.3,1.1],[.9,1.15,1.9],[.62,1,2.65]].forEach(([R,h,y])=>{const a=new THREE.Mesh(new THREE.ConeGeometry(R,h,8),gm);a.position.y=y;const b=new THREE.Mesh(new THREE.ConeGeometry(R*.62,h*.6,8),wm);b.position.y=y+h*.235;T.add(a,b)});
    T.traverse(o=>{o.castShadow=o.receiveShadow=true});T.position.set(x,-(x*x+z*z)/120,z);T.scale.setScalar(s);st.s.add(T)});
  gift=await load('gift');box=gift.children.find(o=>/Box/.test(o.name));lid=gift.children.find(o=>/Lid/.test(o.name));const G=new THREE.Group();G.add(gift);G.scale.setScalar(K);st.s.add(G);gift.userData.G=G;
  c=await cat('Frosty',1);gift.add(c.root);const b=await c.bow('pink',.95);c.bw=b;
  const cols=[0xff6fae,0xffffff,0x7fd4ff,0xffd84d,0x7be0b0];for(let i=0;i<70;i++){const m=new THREE.Mesh(new THREE.BoxGeometry(.12,.12,.02),new THREE.MeshLambertMaterial({color:cols[i%5]}));st.s.add(m);m.userData={a:r()*6.28,s:1.2+r()*2.6,u:5+r()*4.5,p:r()*7,z:(r()-.2)*2.5};conf.push(m)}}
export function frame(t){
  const gr=g.createLinearGradient(0,0,0,H);gr.addColorStop(0,'#3f6fc4');gr.addColorStop(.55,'#a9cdf5');gr.addColorStop(1,'#e8f2ff');g.fillStyle=gr;g.fillRect(0,0,W,H);
  const back2=(near)=>{for(const f of flakes){if((f.r>8)!=near)continue;const y=(f.y+f.v*t)%2000-40;g.fillStyle='rgba(255,255,255,.9)';g.beginPath();g.arc(f.x+22*Math.sin(t*1.3+f.p),y,f.r*(near?1.4:1),0,7);g.fill()}};back2(false);
  const win=(a,b)=>t>a&&t<b?Math.sin(seg(t,a,b)*Math.PI):0;
  const sh=win(.2,.75)+1.2*win(.95,1.5)+1.7*win(DN+.35,POP-.02);
  gift.rotation.z=sh*.05*Math.sin(t*44);gift.position.y=sh*.05*Math.abs(Math.sin(t*22));gift.scale.set(1+.03*sh,1-.05*win(DN+.35,POP)-.12*wob(t,POP,3,5),1+.03*sh);
  // the lid: lifts for the peek, then flies off
  const pk=ss(seg(t,PK,PK+.3))*(1-seg(t,DN,DN+.13));const f=t-POP;
  lid.visible=f<1.6;if(f<0){lid.position.set(0,1.42+pk*.7,-.0);lid.rotation.set(-.1*pk,0,.05*pk*Math.sin(t*3))}else{lid.position.set(3.6*f,1.42+7.5*f-3.2*f*f,-2.6*f);lid.rotation.set(-3*f,1.5*f,-5*f)}
  // the cat
  const HID=-.55,PKY=.5,UP=.82;let y;if(f<0)y=lerp(HID,PKY,pk);else{const a=seg(f,0,.34),b=seg(f,.34,.68);y=f<.34?lerp(HID,1.75,eo(a)):lerp(1.75,UP,b*b)}
  c.root.position.set(0,y,-.02);c.root.visible=t>PK-.05;c.idle(t,f<0?0:1);
  c.bw.scale.setScalar(f<0?.001:c.bw.userData.k);
  if(f<0){c.head.rotation.y=.42*Math.sin(cl((t-PK-.45)*4.2,0,6.28))*pk;c.head.rotation.z=0}
  c.blink(t,[PK+.36,DN-.2,POP+1.5,POP+3.2,POP+5]);if(f>0){c.squash(.2*seg(f,0,.1)*(1-seg(f,.2,.5))-.26*wob(f,.68,2.6,5));c.root.rotation.y=.18*Math.sin(f*1.3)*seg(f,.8,1.2);const h=Math.max(0,Math.sin((f-1.7)*3.6))*(f>1.7&&f<3.4?1:0);c.root.position.y+=.2*h}else c.squash(0);
  for(const m of conf){const u=m.userData,q=f;m.visible=q>0&&q<3.2;if(m.visible){const d=1-Math.exp(-2.2*q);m.position.set(Math.cos(u.a)*u.s*d*1.15,2+u.u*.62*d*1.3-.55*q*q-.4*q,u.z*d+.8);m.rotation.set(q*5+u.p,q*4,u.p);m.scale.setScalar(1-seg(q,2.4,3.2))}}
  const z=ss(seg(t,.2,PK+.3)),o=ss(seg(t,POP-.05,POP+.5));aim(st.cam,.5*Math.sin(t*.4),lerp(5.6,6.0,o),lerp(lerp(19.5,16.5,z),17.4,o),0,lerp(lerp(3.3,2.95,z),2.95,o),0);draw3(st);back2(true);
  if(t<POP){words(['Who is hiding','in the *box?'],W/2,265,122,t,0,{still:true,t:{a:1-seg(t,POP-.15,POP),stroke:'#24407f'}})}
  if(t>.95&&t<1.95)text('mew?',850,680,92,{k:back(seg(t,1.4,1.6))*(1-seg(t,1.85,1.95)),rot:.12,stroke:'#c23b7c'});
  if(f>.2){const x=1-ss(seg(f,1.95,2.15));words(["It's *Frosty!"],W/2,370,160,t,POP+.3,{t:{stroke:'#24407f',a:x}});
    words(['Merry Christmas'],W/2,270,126,t,POP+2.2,{t:{stroke:'#c22f5e'}});logo(W/2,450,140,back(seg(f,2.75,3.1)),t);pill('Play on Roblox',W/2,1640,66,back(seg(f,3.5,3.8)));
    for(let i=0;i<9;i++){const A=i*.7,p=((f-.4)*.5+i*.21)%1;if(f>.4)star(W/2+Math.cos(A)*(340+70*p),960+Math.sin(A)*(260+80*p),40*Math.sin(p*Math.PI),1,i%2?'#fff':'#fff2a8')}}
}
