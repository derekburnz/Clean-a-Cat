import {THREE,W,H,cl,seg,ss,eo,back,lerp,wob,load,g,stage,cat,text,words,logo,pill,star,bokeh,draw3,aim} from './lib.js';
export const DUR=11.5;
const NM=['Glacier','Rainbow','Ember'],COL=[['#6fb4f2','#bfe4ff'],['#ff9ccb','#ffd9ea'],['#ff9a62','#ffd9a8']],TAG=['Legendary','Legendary','Legendary'],TC=['#2f6fd0','#d43f8d','#d8531c'];
const A=1.75,S=1.75,B=A+S*3;
export const cues=[['music/SpaB',0,.5]];
[0,1,2].forEach(i=>{cues.push([`sfx/BubblePop_${i+1}`,.12+i*.14,.9],['sfx/BrushSwish_'+(i+1),A+i*S-.05,.5],['sfx/BoxThud',A+i*S+.36,.45],['sfx/StepChime',A+i*S+.42,.45],[`sfx/Meow_${i+1}`,A+i*S+.8,.5],[`sfx/BubblePop_${i+1}`,B+.12+i*.12,.8]);});
cues.push(['sfx/VisitorChime',B+.35,.45],['sfx/BowPop',B+2,.6]);
let st,cs=[],pods=[];const PX=[-1.08,0,1.08],PH=[.55,.95,.55];
export async function init(){st=stage({hi:2.1});for(let i=0;i<3;i++){const c=await cat(NM[i],1);st.s.add(c.root);cs.push(c);
  const G=new THREE.Group(),m=new THREE.MeshLambertMaterial({color:[0x7cc0ff,0xff8fc4,0xff9a5c][i]}),w=new THREE.MeshLambertMaterial({color:0xfffaf2});
  const a=new THREE.Mesh(new THREE.CylinderGeometry(.55,.58,1,40),m);a.position.y=.5;const b=new THREE.Mesh(new THREE.CylinderGeometry(.6,.6,.1,40),w);b.position.y=1;G.add(a,b);G.traverse(o=>{o.castShadow=o.receiveShadow=true});G.userData.b=b;st.s.add(G);pods.push(G)}}
export function frame(t){
  const solo=t>=A&&t<B,i=solo?Math.floor((t-A)/S):-1,u=solo?(t-A)-i*S:0;
  if(solo)bokeh(t,...COL[i]);else bokeh(t,'#8f7be8','#ffc4e1');
  cs.forEach((c,j)=>{const lt=t<A?t:t-B,d=.1+j*.13;c.idle(t+j*1.7);c.blink((t+j*.7)%2.6,[1.3]);
    if(solo){c.root.visible=pods[j].visible=j==i;c.root.scale.setScalar(1.75);const p=seg(u,0,.38);c.root.position.set(0,1.0+3.6*(1-p*p),0);const out=ss(seg(u,S-.16,S));c.root.position.x=-5*out;
      c.root.rotation.y=.42*Math.sin((u-.4)*2.6)*seg(u,.4,.6);c.squash(-.22*wob(u,.38,2.6,5)*1-.0);
      const hop=seg(u,.8,1.12);c.root.position.y+=.45*Math.sin(hop*Math.PI);pods[j].position.set(-5*out,0,0);pods[j].scale.set(1.9,1,1.9)}
    else{c.root.visible=pods[j].visible=true;c.root.scale.setScalar(1.0);const p=t<A?1:seg(lt,d,d+.34);const y0=PH[j]+.05;const y=t<A?y0:y0+4*(1-p*p);const h=Math.max(0,Math.sin(((lt-1)*2.2-j*.7)))*(lt>1||t<A?1:0);
      c.root.position.set(PX[j],y+.28*Math.pow(h,1.5),0);c.root.rotation.y=-PX[j]*.12;c.squash(t<A?.06*wob(t,.02+j*.14,2.5,3):-.2*wob(lt,d+.34,2.6,5));pods[j].position.set(PX[j],0,0);pods[j].scale.set(.86,PH[j],.86)}});
  if(solo)aim(st.cam,0,4.1,16,0,3.05,0);else aim(st.cam,.05,3.0,lerp(14.9,14.6,ss(seg(t<A?t:t-B,0,1.5))),.05,2.05,0);
  draw3(st);
  if(!solo){for(let j=0;j<3;j++){const k=t<A?1:back(seg(t-B,.3+j*.13,.6+j*.13));const v=new THREE.Vector3(PX[j],PH[j]*.45,.5).project(st.cam);text(String(j+1),(v.x+1)/2*W,(1-v.y)/2*H,120,{k:k*(1+.06*Math.sin(t*5-j)),stroke:TC[j]})}}
  if(t<A)words(['Which cat do *you','wash first?'],W/2,350,112,t,0,{still:true});
  if(solo){words([NM[i]],W/2,300,170,t,A+i*S+.3,{t:{stroke:TC[i]}});text(TAG[i],W/2,1625,104,{k:back(seg(u,.55,.85)),stroke:TC[i],fill:'#ffe06b'});for(let q=0;q<8;q++){const a=q*.785+.3,p=seg(u,.42,1.1);star(W/2+Math.cos(a)*(260+260*eo(p)),1010+Math.sin(a)*(260+280*eo(p)),50*Math.sin(p*Math.PI),1,'#fff')}}
  if(t>=B){words(['Which cat do *you','wash first?'],W/2,430,104,t,B+.55);logo(W/2,230,108,back(seg(t,B+1.9,B+2.25)),t);pill('Play on Roblox',W/2,1700,66,back(seg(t,B+2.3,B+2.6)))}
}
