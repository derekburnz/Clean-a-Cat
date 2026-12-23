import * as THREE from 'three';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
export {THREE};
export const W=1080,H=1920;
export const cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x));
export const seg=(t,a,b)=>cl((t-a)/(b-a));
export const ss=x=>x*x*(3-2*x);
export const eo=x=>1-Math.pow(1-x,3);
export const back=(x,s=1.9)=>x<=0?0:x>=1?1:1+(s+1)*Math.pow(x-1,3)+s*Math.pow(x-1,2);
export const lerp=(a,b,x)=>a+(b-a)*x;
export const wob=(t,t0,f=3,d=5)=>t<t0?0:Math.sin((t-t0)*f*6.283)*Math.exp(-(t-t0)*d);
export function rng(s){return()=>{s=(s*1664525+1013904223)>>>0;return s/4294967296}}
const L=new GLTFLoader();const cache={};
export async function load(n){ if(!cache[n])cache[n]=(await L.loadAsync((n.startsWith('2/')?'glb4/'+n.slice(2):'glb/'+n)+'.glb')).scene;
  const s=cache[n].clone(true); s.traverse(o=>{if(o.isMesh){if(/_Barrier/.test(o.name)||/_Barrier/.test(o.parent?.name||"")){o.visible=false;return}const m=o.material;o.material=new THREE.MeshLambertMaterial({map:m.map});o.castShadow=o.receiveShadow=true}}); return s}
export const cv=document.createElement('canvas');cv.width=W;cv.height=H;document.body.append(cv);export const g=cv.getContext('2d');
export const R=new THREE.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});
R.setSize(W,H);R.setClearColor(0,0);R.shadowMap.enabled=true;R.shadowMap.type=THREE.PCFShadowMap;
export function stage(o={}){const s=new THREE.Scene();s.add(new THREE.HemisphereLight(o.sky??0xffffff,o.gr??0xbfd8ee,o.hi??2.15));
  const d=new THREE.DirectionalLight(o.sun??0xfff4e0,o.di??2.0);d.position.set(-3.2,7,10);d.castShadow=true;d.shadow.mapSize.set(2048,2048);
  const c=d.shadow.camera;c.left=c.bottom=-6;c.right=c.top=6;c.far=30;d.shadow.bias=-.0006;d.shadow.normalBias=.02;d.shadow.radius=5;s.add(d);
  if(!o.nofloor){const f=new THREE.Mesh(new THREE.PlaneGeometry(60,60),new THREE.ShadowMaterial({opacity:.16,color:0x123}));f.rotation.x=-Math.PI/2;f.receiveShadow=true;s.add(f)}
  const cam=new THREE.PerspectiveCamera(26,W/H,.1,100);return{s,cam}}
// a sitting cat with a head that turns about its neck, eyes that blink
export async function cat(name,k=1){const m=await load(name.includes('/')?name:'cat_'+name);const root=new THREE.Group(),body=new THREE.Group(),head=new THREE.Group();
  root.add(body);const ns=[...m.children];const hn=ns.find(o=>/_Head$/.test(o.name));const hp=hn.position.clone();head.position.copy(hp);body.add(head);
  const p={fluff:[],legs:[],eyes:[],ears:[],mud:{},lather:[],head,body,root,tail:null};
  for(const o of ns){const n=o.name;const c=new THREE.Box3().setFromObject(o).getCenter(new THREE.Vector3());
    const onHead=/_(Head|Eye|Ear)/.test(n)||(!/_(Body|Tail|Leg|Collar|Lather|XX)/.test(n)&&c.y>hp.y+.02);
    if(onHead){o.position.sub(hp);head.add(o)}else body.add(o);
    o.userData.c=c;o.userData.h=onHead;
    if(/_Eye/.test(n))p.eyes.push(o); if(/_Ear/.test(n))p.ears.push(o);if(/_Leg[FB]\d$/.test(n))p.legs.push(o);if(/_(Prop|Glow)$/.test(n))(p.hat??=[]).push(o);if(/_Prop2/.test(n))p.fan=o; if(/_Tail$/.test(n))p.tail=o;
    let q=n.match(/_Mud(\d+)/);if(q)(p.mud[+q[1]]??=[]).push(o); if(/_Lather/.test(n))p.lather.push(o);if(/_Fluff/.test(n))p.fluff.push(o)}
  root.scale.setScalar(k);p.k=k;
  p.squash=(v)=>body.scale.set(1-v*.5,1+v,1-v*.5);
  p.blink=(t,times,hold)=>{let e=1;for(const b of times)e=Math.min(e,1-.92*cl(1-Math.abs(t-b)/.09));if(hold)e=Math.min(e,lerp(1,.1,hold));p.eyes.forEach(o=>o.scale.y=e)};
  p.idle=(t,a=1)=>{head.rotation.z=.05*a*Math.sin(t*1.9);head.rotation.y=.12*a*Math.sin(t*1.1+1);if(p.tail)p.tail.rotation.y=.22*Math.sin(t*2.6);
    p.ears.forEach((e,i)=>e.rotation.z=(i?-1:1)*.13*Math.max(0,Math.sin(t*2.3+i*2)-.8)*5)};
  p.bow=async(col,K)=>{const b=await load('bow_'+col);const h=new THREE.Group();h.add(b);h.position.set(.33,.6,.36);h.rotation.z=-Math.PI/6;head.add(h);h.userData.k=K*1.15;h.scale.setScalar(0);return h};
  return p}
// --- 2D
export function rr(x,y,w,h,r){g.beginPath();g.roundRect(x,y,w,h,r)}
export function text(s,x,y,size,{fill='#fff',stroke='#4b2673',sw=.2,k=1,rot=0,a=1,font='Fredoka',drop=true}={}){if(k<=0||a<=0)return;g.save();g.globalAlpha=a;g.translate(x,y);g.rotate(rot);g.scale(k,k);
  g.font=`700 ${size}px ${font}`;g.textAlign='center';g.textBaseline='middle';g.lineJoin='round';g.lineWidth=size*sw*1.6;g.strokeStyle=stroke;
  if(drop){g.save();g.translate(0,size*.09);g.strokeText(s,0,0);g.restore()}g.strokeText(s,0,0);g.fillStyle=fill;g.fillText(s,0,0);g.restore()}
export function words(lines,cx,y,size,t,t0,o={}){let n=0;lines.forEach((ln,i)=>{g.font=`700 ${size}px Fredoka`;const ws=ln.split(' ');const sp=size*.27;const wd=ws.map(w=>g.measureText(w.replace(/\*/g,'')).width);
  let x=cx-(wd.reduce((a,b)=>a+b,0)+sp*(ws.length-1))/2;ws.forEach((w,j)=>{const hot=w.includes('*');const k=o.still?1:back(seg(t,t0+n*.09,t0+n*.09+.26));text(w.replace(/\*/g,''),x+wd[j]/2,y+i*size*1.16,size,{fill:hot?(o.hot??'#ffd84d'):'#fff',k,...o.t});x+=wd[j]+sp;n++})})}
export function logo(cx,y,size,k,t=0){if(k<=0)return;g.save();g.translate(cx,y);g.scale(k,k);const s='CLEAN A CAT';g.font=`700 ${size}px Fredoka`;let w=[...s].map(c=>g.measureText(c).width*(c==' '?.75:1.03));let x=-w.reduce((a,b)=>a+b,0)/2;
  const pos=[...s].map((c,i)=>{const p=x+w[i]/2;x+=w[i];return p});g.textAlign='center';g.textBaseline='middle';g.lineJoin='round';
  for(const[dy,col,lw]of[[size*.05,'#ffffff',.56],[size*.09,'#3b1c5e',.34],[0,'#5b2f8f',.34]]){g.strokeStyle=col;g.lineWidth=size*lw;[...s].forEach((c,i)=>g.strokeText(c,pos[i],dy+Math.sin(t*3+i*.6)*size*.02))}
  const gr=g.createLinearGradient(0,-size*.4,0,size*.4);gr.addColorStop(0,'#ffe9f4');gr.addColorStop(1,'#ff8dbd');g.fillStyle=gr;[...s].forEach((c,i)=>g.fillText(c,pos[i],Math.sin(t*3+i*.6)*size*.02));g.restore()}
export function pill(s,cx,y,size,k,col='#35c26b',dk='#1f8a49'){if(k<=0)return;g.save();g.translate(cx,y);g.scale(k,k);g.font=`700 ${size}px Fredoka`;const w=g.measureText(s).width+size*1.5,h=size*1.75;
  g.fillStyle=dk;rr(-w/2,-h/2+size*.16,w,h,h/2);g.fill();g.fillStyle=col;rr(-w/2,-h/2,w,h,h/2);g.fill();g.lineWidth=size*.12;g.strokeStyle='#fff';g.stroke();g.fillStyle='#fff';g.textAlign='center';g.textBaseline='middle';g.fillText(s,0,size*.04);g.restore()}
export function star(x,y,r,a=1,c='#fff'){if(r<=0||a<=0)return;g.save();g.globalAlpha=a;g.translate(x,y);g.fillStyle=c;g.beginPath();for(let i=0;i<8;i++){const q=i*Math.PI/4,d=i%2?r*.28:r;g.lineTo(Math.sin(q)*d,-Math.cos(q)*d)}g.closePath();g.fill();g.restore()}
export function bubble(x,y,r,a=1){g.save();g.globalAlpha=a;g.fillStyle='rgba(255,255,255,.22)';g.beginPath();g.arc(x,y,r,0,7);g.fill();g.strokeStyle='rgba(255,255,255,.75)';g.lineWidth=Math.max(2,r*.07);g.stroke();g.fillStyle='rgba(255,255,255,.95)';g.beginPath();g.arc(x-r*.38,y-r*.4,r*.16,0,7);g.fill();g.restore()}
const bk=(()=>{const r=rng(7);return Array.from({length:26},()=>({x:r()*W,y:r()*2200,r:30+r()*110,v:18+r()*34,p:r()*6}))})();
export function bokeh(t,top,bot,o={}){const gr=g.createLinearGradient(0,0,0,H);gr.addColorStop(0,top);gr.addColorStop(1,bot);g.fillStyle=gr;g.fillRect(0,0,W,H);
  const c=g.createRadialGradient(W/2,H*.52,50,W/2,H*.52,900);c.addColorStop(0,'rgba(255,255,255,.42)');c.addColorStop(1,'rgba(255,255,255,0)');g.fillStyle=c;g.fillRect(0,0,W,H);
  for(const b of bk){const y=((b.y-b.v*t)%2200+2200)%2200-140;g.fillStyle='rgba(255,255,255,.13)';g.beginPath();g.arc(b.x+14*Math.sin(t+b.p),y,b.r,0,7);g.fill()}}
export const proj=(v,cam)=>{const q=v.clone().project(cam);return[(q.x+1)/2*W,(1-q.y)/2*H]};
export function draw3(st){R.render(st.s,st.cam);g.drawImage(R.domElement,0,0)}
export function aim(cam,x,y,z,tx,ty,tz){cam.position.set(x,y,z);cam.lookAt(tx,ty,tz);cam.updateMatrixWorld()}
