import * as K from './kit.js';
const{THREE,W,H,g,R,seg,ss,eo,back,lerp,cl,wob,rng,text,star,load,kitty}=K;
const D=await(await fetch('w1b.json')).json(),T=D.S.map(s=>s[0]),E=D.S.map(s=>s[1]);
const w=(s,n)=>D.W.find(q=>q[3]==s&&q[0].toLowerCase().replace(/[^\w']/g,'').startsWith(n))[1];
const END=D.end;export const DUR=END+2.3;
const INK='#2a1540',LX=70,RX=850; // words stay in x 70..850, y 230..1440
// ---- flat type
const F=s=>`700 ${s}px Fredoka`;const mw=(s,z)=>{g.font=F(z);return g.measureText(s).width};
const fit=(s,wd)=>100*wd/mw(s,100);
function ink(s,x,y,z,{fill='#fff',k=1,rot=0,a=1,sx=1,sy=1,sw=.13,drop=.07,al='center'}={}){if(k<=0||a<=0)return;g.save();g.globalAlpha=a;g.translate(x,y);g.rotate(rot);g.scale(k*sx,k*sy);g.font=F(z);g.textAlign=al;g.textBaseline='middle';g.lineJoin='round';g.strokeStyle=INK;g.lineWidth=z*sw;g.save();g.translate(0,z*drop);g.strokeText(s,0,0);g.fillStyle=INK;g.fillText(s,0,0);g.restore();g.strokeText(s,0,0);g.fillStyle=fill;g.fillText(s,0,0);g.restore()}
// a left aligned line, each word pops at its own time
function line(ws,y,z,t,o={}){let x=o.x??LX;const sp=z*.26;ws.forEach(([s,t0,c])=>{const wd=mw(s,z);const k=t0==null?1:back(seg(t,t0-.04,t0+.18),2.4);const hit=t0==null?0:0;ink(s,x+wd/2,y,z,{fill:c??'#fff',k,a:o.a??1,rot:(o.rot??0)+(t0==null?0:.10*(1-eo(seg(t,t0-.04,t0+.22))))});x+=wd+sp})}
// ---- the letters under the mud
const COL={R:'#ff5470',A:'#ff9a3d',I:'#ffd84d',N:'#4fd37a',B:'#3fa9ff',O:'#7a6bff',W2:'#d06bff'};
function row(s,y,wd,x0=LX){const z=fit(s,wd);let x=x0;return[...s].map(c=>{const q=mw(c,z),r={c,x:x+q/2,y,z,w:q};x+=q;return r})}
let L1,L2;const cols=['#ff5470','#ff9a3d','#ffd84d','#4fd37a','#3fa9ff','#7a6bff','#d06bff'];
// ---- mud: a full screen layer that the sponge and the water take off
const mk=()=>{const c=document.createElement('canvas');c.width=W;c.height=H;return c};
const mudTex=mk(),mudA=mk(),mudB=mk();
const M1='#7b5a3c',M0='#573d28',M2='#8c6a49';
function paintMud(){const c=mudTex.getContext('2d'),r=rng(4);c.fillStyle=M1;c.fillRect(0,0,W,H);
  for(let i=0;i<46;i++){c.fillStyle=i%2?M2:'#6d4e33';const x=r()*W,y=r()*H,s=30+r()*90;c.beginPath();for(let j=0;j<9;j++){const a=j/9*6.283,d=s*(.75+.4*r());c.lineTo(x+Math.cos(a)*d*1.5,y+Math.sin(a)*d*.7)}c.closePath();c.fill()}
  [[190,1700],[330,1560],[300,1370],[470,1240],[520,1050],[690,1000],[800,1180],[930,1080]].forEach(([x,y],i)=>{c.save();c.translate(x,y);c.rotate(.55+(i%2?.12:-.1));c.fillStyle='#5a4029';c.beginPath();c.ellipse(0,18,40,33,0,0,7);c.fill();for(const[a,b]of[[-44,-20],[-16,-44],[18,-44],[46,-18]]){c.beginPath();c.ellipse(a,b,14,18,0,0,7);c.fill()}c.restore()});
  for(let i=0;i<13;i++){const x=60+r()*960,y=r()*H,a=r()*6.28;c.save();c.translate(x,y);c.rotate(a);c.fillStyle=i%3?'#7fae4c':'#d98a3a';c.beginPath();c.moveTo(-24,0);c.quadraticCurveTo(0,-19,24,0);c.quadraticCurveTo(0,19,-24,0);c.fill();c.strokeStyle=M0;c.lineWidth=4;c.beginPath();c.moveTo(-24,0);c.lineTo(16,0);c.stroke();c.restore()}}
// zigzag path of the sponge over a box, u 0..1
function zig(x0,x1,y0,y1,n){return u=>{const p=u*n,i=Math.min(n-1,Math.floor(p)),f=p-i,e=ss(f);return[i%2?lerp(x1,x0,e):lerp(x0,x1,e),lerp(y0,y1,u)]}}
const S=[]; // strokes {a,b,p,r}
function path(c,s,t,rad){const u=seg(t,s.a,s.b);if(u<=0)return;const N=Math.ceil(110*u);c.lineWidth=rad*2;c.lineCap=c.lineJoin='round';c.beginPath();for(let i=0;i<=N;i++){const[x,y]=s.p(u*i/N);i?c.lineTo(x,y):c.moveTo(x,y)}c.stroke();
  for(let i=0;i<=N;i+=3){const[x,y]=s.p(u*i/N),q=((i*37)%17)/17;c.beginPath();c.arc(x+(q-.5)*rad*1.1,y+(((i*53)%19)/19-.5)*rad*1.25,rad*(.7+.32*q),0,7);c.fill()}}
function mud(t,holes){const a=mudA.getContext('2d'),b=mudB.getContext('2d');a.globalCompositeOperation='source-over';a.drawImage(mudTex,0,0);a.globalCompositeOperation='destination-out';a.fillStyle=a.strokeStyle='#000';holes(a);
  b.globalCompositeOperation='source-over';b.clearRect(0,0,W,H);b.drawImage(mudA,0,0);b.globalCompositeOperation='source-in';b.fillStyle=M0;b.fillRect(0,0,W,H);
  g.drawImage(mudB,0,20);g.drawImage(mudA,0,0)}
function eyes(x,y,s,o,lx=0,ly=0){if(o<=.02)return;for(const d of[-1,1]){g.save();g.translate(x+d*s*1.25,y);g.scale(1,o);g.fillStyle=INK;g.beginPath();g.ellipse(0,0,s*1.03,s*1.13,0,0,7);g.fill();g.fillStyle='#fff';g.beginPath();g.ellipse(0,0,s*.9,s,0,0,7);g.fill();g.fillStyle=INK;g.beginPath();g.ellipse(lx*s*.3,ly*s*.3,s*.55,s*.68,0,0,7);g.fill();g.fillStyle='#fff';g.beginPath();g.arc(lx*s*.3-s*.18,ly*s*.3-s*.28,s*.2,0,7);g.fill();g.restore()}}
function flat(c){g.fillStyle=c;g.fillRect(0,0,W,H)}
function rays(x,y,t,c,n=14){g.save();g.translate(x,y);g.rotate(t*.25);g.fillStyle=c;for(let i=0;i<n;i++){g.rotate(6.2832/n);g.beginPath();g.moveTo(0,0);g.lineTo(-170,-2200);g.lineTo(170,-2200);g.fill()}g.restore()}
// a wipe made of flat bands, covers at .5
function bands(q,c){if(q<=0||q>=1)return;c.forEach((k,i)=>{const p=cl(q*1.5-i*.12),x=p<.5?lerp(-W*1.3,0,eo(p*2)):lerp(0,W*1.3,ss(p*2-1));g.save();g.transform(1,0,-.18,1,170,0);g.fillStyle=k;g.fillRect(x-220,0,W+440,H);g.restore()})}
function splat(x,y,r,c,sd){const q=rng(sd);g.fillStyle=c;g.beginPath();for(let i=0;i<18;i++){const a=i/18*6.283,d=r*(i%2?1:.72)*(.85+.3*q());const b=(i+.5)/18*6.283;g.lineTo(x+Math.cos(a)*d,y+Math.sin(a)*d)}g.closePath();g.lineJoin='round';g.lineWidth=r*.3;g.strokeStyle=c;g.stroke();g.fill()}
// ---- real game props, drawn in pixel units
const st=new THREE.Scene(),cam=new THREE.OrthographicCamera(0,W,0,-H,-3000,3000);let sp,sh,cat;
export async function init(){st.add(new THREE.HemisphereLight(0xffffff,0xd8e2ea,2.3));const d=new THREE.DirectionalLight(0xfff1dc,1.9);d.position.set(-300,700,900);st.add(d);
  const wrap=async(n,k,f)=>{const m=await load(n);f?.(m);const b=new THREE.Box3().setFromObject(m),c=b.getCenter(new THREE.Vector3());m.position.sub(c);const G=new THREE.Group();G.add(m);G.scale.setScalar(k/Math.max(...b.getSize(new THREE.Vector3()).toArray()));st.add(G);console.log(n,JSON.stringify(b.getSize(new THREE.Vector3())));return G};
  sp=await wrap('2/sponge',300);sh=await wrap('2/shower',430,m=>m.rotation.y=-Math.PI/2);
  cat=await kitty('cat_Rainbow',1);st.add(cat.root);const b=new THREE.Box3().setFromObject(cat.root);cat.b=b;console.log('cat',JSON.stringify(b));
  st.traverse(o=>{if(o.isMesh)o.castShadow=o.receiveShadow=false});R.shadowMap.enabled=false;
  paintMud();L1=row('RAIN',745,780);L2=row('BOW',1060,780);
  // first stroke has begun before frame 0
  S.push({a:-.5,b:T[2]-.05,p:zig(150,430,690,840,9),r:92},{a:w(4,'keep')-.05,b:T[5]-.05,p:zig(860,560,680,840,8),r:96})}
const show=o=>{R.render(st,cam);g.drawImage(R.domElement,0,0)};
const hide=()=>{sp.visible=sh.visible=cat.root.visible=false};
function sponge(x,y,t){hide();sp.visible=true;sp.position.set(x,-y,0);sp.rotation.set(.75,.25*Math.sin(t*9),.18*Math.sin(t*17));show()}
const NO=[T[4]-.1,w(4,'keep')-.12],HR=[T[6]-.12,T[7]-.18],PO=T[11]-.05,NX=T[13]-.12;
export const shots=[0,T[1],T[2],T[3],NO[0],NO[1],T[5],HR[0],HR[1],w(7,'the'),T[8],T[9],T[10],PO,T[12],NX,T[14],END];
const rs=T[8]+.12,re=T[9]-.08; // rinse
function board(t){
  // colour under the mud
  flat('#8fe0f7');rays(460,820,t,'rgba(255,255,255,.28)');
  const jump=(i,t0)=>-46*Math.sin(Math.PI*seg(t,t0+i*.055,t0+i*.055+.24));
  const pops=[w(2,'r'),w(2,'a')];
  L1.forEach((l,i)=>{let k=1,dy=jump(i,T[9]),r=0;if(i<2)k+=.22*Math.sin(Math.PI*seg(t,pops[i]-.04,pops[i]+.22));if(t>T[5]-.1&&t<T[6]){k+=.12*Math.sin(Math.PI*seg(t,T[5],T[5]+.25));r=.05*Math.sin(t*22+i)*(1-seg(t,T[5]+.3,T[5]+.7))}ink(l.c,l.x,l.y+dy,l.z,{fill:cols[i],k,rot:r})});
  const u=seg(t,rs,re),wx=lerp(-80,W+120,u);L2.forEach((l,i)=>ink(l.c,l.x,l.y+jump(i+4,T[9]),l.z,{fill:cols[4+i],k:u<=0?0:back(cl((wx-l.x+40)/190),1.6)}));
  mud(t,a=>{S.forEach(s=>path(a,s,t,s.r));
    if(t>T[7]-.3){a.fillRect(0,585,W,330)} // the row is fully clean after the cut
    if(u>0){const x=lerp(-80,W+120,u);a.beginPath();a.moveTo(-50,600);for(let y=600;y<=1215;y+=22)a.lineTo(x+38*Math.sin(y*.031+t*14)+24*Math.sin(y*.07-t*9),y);for(let q=x;q>-60;q-=20)a.lineTo(q,1210+20*Math.sin(q*.03)+14*Math.sin(q*.071));a.fill();for(let q=0;q<x-30;q+=46){const h=30+((q*7)%60);a.beginPath();a.arc(q,1206+h*.35,30,0,7);a.fill()}}
    if(u>=1||t>re)a.fillRect(0,580,W,632)});
}
function headline(t){
  if(t<T[1]-.08){const z=fit('WORD UNDER',780);line([['GUESS',null,'#ffd84d'],['THE',null]],290,z,t);line([['WORD',null,'#ffd84d'],['UNDER',null]],422,z,t);line([['THIS',null],['MUD',null]],554,z,t)}
  else if(t<T[2]-.05){const d=Math.sin((t-T[1])*17)*36;line([['SCRUB',T[1]],['SCRUB',w(1,'scrub')+(E[1]-T[1])*.5]].map(q=>q),440,fit('SCRUB SCRUB',740),t,{x:LX+20+d,rot:d*.0008})}
  else if(t>=T[3]-.05&&t<NO[1]){line([['A',T[3]],['RAT?',w(3,'rat'),'#ffd84d']],430,210,t);ink('T',650,745,L1[0].z,{fill:'#c9b6a2',k:back(seg(t,w(3,'rat')-.02,w(3,'rat')+.2),2.2),rot:.09})}
  else if(t>=NO[1]&&t<T[5]-.06)line([['KEEP',w(4,'keep')],['SCRUBBING',w(4,'scrubbing'),'#ffd84d']],450,fit('KEEP SCRUBBING',780),t);
  else if(t>=T[5]-.06&&t<HR[1]-.1)line([['RAIN?',T[5],'#8fe0f7']],430,240,t);
  else if(t>=T[7]-.1&&t<T[8]-.06){if(t<w(7,'the')-.05)line([['WAIT.',T[7],'#ffd84d']],430,250,t);else{const z=fit('BLINKED!',560);line([['THE',w(7,'the')],['MUD',w(7,'mud')],['JUST',w(7,'just')]],340,125,t);line([['BLINKED!',w(7,'blinked'),'#ffd84d']],490,z,t)}}
  else if(t>=T[8]-.06&&t<T[9]-.05)line([['QUICK,',T[8]],['RINSE',w(8,'rinse'),'#8fe0f7'],['IT!',w(8,'it')]],450,fit('QUICK, RINSE IT!',780),t);
  else if(t>=T[10]-.05&&t<PO)line([['WHAT?',w(10,'what'),'#ffd84d']],1300,210,t);
}
function drops2(t,x,y,n,len,sp_,c='#d9f5ff'){const r=rng(6);g.strokeStyle=c;g.lineCap='round';for(let i=0;i<n;i++){const u=(r()+t*(1.6+r()))%1,a=(r()-.5)*.9;g.lineWidth=9+r()*8;const px=x+Math.sin(a)*u*len*1.0+(r()-.5)*sp_,py=y+u*len;g.globalAlpha=1-u*.4;g.beginPath();g.moveTo(px,py);g.lineTo(px+Math.sin(a)*34,py+46);g.stroke()}g.globalAlpha=1}
function pose(t,x,y,k,o={}){hide();cat.root.visible=true;cat.root.scale.set(k,k,k);cat.root.position.set(x,-y,0);cat.root.rotation.set(.1,o.ry??0,o.rz??0);cat.squash(o.sq??0);cat.idle(t,.8);cat.head.rotation.x=o.hx??0;cat.blink(t,o.bl??[]);show()}
export function frame(t){
  g.save();
  if(t<PO){ // the mud board
    let z=1,cx=460,cy=700,sx=0,sy=0;
    if(t>T[7]-.2&&t<T[8]){z=1+.16*ss(seg(t,w(7,'the')-.1,w(7,'blinked')+.1))*(1-ss(seg(t,T[8]-.3,T[8]-.02)));cx=250;cy=800}
    if(t>T[10]-.1){z=1+.07*seg(t,T[10],PO);cy=1000;const q=seg(t,PO-.45,PO);sx=16*q*Math.sin(t*70);sy=12*q*Math.cos(t*61)}
    g.translate(cx+sx,cy+sy);g.scale(z,z);g.translate(-cx,-cy);
    board(t);
    // something in the mud
    const by=1355+145*eo(seg(t,w(10,'what')-.15,w(10,'what')+.12)),bl=w(7,'blinked');let o=t<bl-.06?0:eo(seg(t,bl-.06,bl+.08));for(const b of[bl+.42,T[9]+.5,T[10]+.35])o*=1-.95*cl(1-Math.abs(t-b)/.09);if(t>T[8]-.05&&t<T[9]-.05)o*=.8+.2*Math.sin(t*3);
    const lx=t<T[8]?0:t<T[9]?lerp(-1,1,seg(t,rs,re)):t>T[10]?Math.sin((t-T[10])*7):0;eyes(460,by,74,o,lx,t>T[8]?-.35:0);
    if(t<S[0].b)sponge(...S[0].p(seg(t,S[0].a,S[0].b)),t);else if(t<S[0].b+.3){const q=ss(seg(t,S[0].b,S[0].b+.3)),p=S[0].p(1);sponge(lerp(p[0],-260,q),lerp(p[1],1100,q),t)}
    if(t>S[1].a-.2&&t<S[1].b+.3){const q=ss(seg(t,S[1].a-.2,S[1].a)),q2=ss(seg(t,S[1].b,S[1].b+.3)),p=S[1].p(seg(t,S[1].a,S[1].b));sponge(lerp(1300,p[0],q)+q2*600,p[1]+q2*200,t)}
    if(t>rs-.3&&t<re+.35){const x=lerp(-80,W+120,seg(t,rs,re))-lerp(340,0,seg(t,rs-.3,rs))+450*ss(seg(t,re,re+.35));if(t>rs)drops2(t,x,700,46,520,150);hide();sh.visible=true;sh.position.set(x-10,-560,0);sh.rotation.set(0,0,Math.PI-.35+.1*Math.sin(t*10));show()}
    if(t>T[5]&&t<HR[0]+.2)drops2(t*.7,W/2,-200,Math.floor(26*seg(t,T[5],T[5]+.4)),2000,1500,'rgba(217,245,255,.85)');
    if(t>T[9])for(let i=0;i<7;i++){const q=seg(t,T[9]+i*.05,T[9]+.6+i*.05);star(110+i*125,i%2?600:1190,70*Math.sin(Math.PI*q),1,'#fff')}
    headline(t);
  }else if(t<NX+.42){ // the cat
    const pk=t<T[12]?0:1;flat(pk?'#ffd84d':'#ff9cc6');if(pk&&t<T[12]+.3){g.save();g.beginPath();g.arc(460,1150,2000*eo(seg(t,T[12]-.02,T[12]+.3)),0,7);g.rect(W,0,-W,H);g.clip('evenodd');flat('#ff9cc6');g.restore()}
    rays(540,1130,t,'rgba(255,255,255,.3)');
    // flat rainbow behind the cat
    const rk=eo(seg(t,PO+.05,PO+.5));cols.forEach((c,i)=>{g.strokeStyle=c;g.lineWidth=48;g.beginPath();g.arc(540,1440,(690-i*47)*rk+1,Math.PI,2*Math.PI);g.stroke()});g.fillStyle=pk?'#ffb93d':'#ff7fb3';g.fillRect(0,1440,W,H);
    const p=seg(t,PO,PO+.34),y=1580-250*Math.sin(Math.PI*seg(t,PO,PO+.5))+(1-eo(p))*600,b=wob(t,PO+.48,3,5),h=[w(12,'under'),w(12,'whole')].reduce((a,q)=>a+Math.sin(Math.PI*seg(t,q-.03,q+.2)),0);
    pose(t,540,y-60*h,440,{sq:-.16*b+.05*h,ry:.35*Math.sin((t-PO)*1.6),bl:[PO+.75,T[12]+.9,T[12]+1.6]});
    if(t<PO+.6){const q=(t-PO)/.6,r=rng(9);for(let i=0;i<26;i++){const a=r()*6.283,v=700+r()*900;splat(460+Math.cos(a)*v*q,1270+Math.sin(a)*v*q+700*q*q,(26+r()*46)*(1-.3*q),i%2?M1:M0,i+3)}}
    K.confetti(t,PO+.1,90,540,900);
    if(!pk){const z=fit('RAINBOW',780);let x=LX;[...'RAINBOW'].forEach((c,i)=>{const q=mw(c,z);ink(c,x+q/2,305-26*Math.sin(Math.PI*seg(t,PO+.05+i*.03,PO+.3+i*.03)),z,{fill:cols[i]});x+=q});const c0=w(11,'cat');ink('CAT!',460,545,300,{fill:'#fff',k:t<c0-.03?0:lerp(2.3,1,eo(seg(t,c0-.03,c0+.13)))*(1+.05*wob(t,c0+.13,5,6)),rot:-.05})}
    else{const a=w(12,'under'),b=w(12,'the');line([['HE',T[12]],['WAS',w(12,'was')]],290,120,t);line([['UNDER',a],['THERE',w(12,'there')]],425,fit('UNDER THERE',780),t);line([['THE',w(12,'the')>w(12,'there')?w(12,'the'):w(12,'whole')-.12],['WHOLE',w(12,'whole'),'#ff5470'],['TIME',w(12,'time'),'#ff5470']],560,fit('THE WHOLE TIME',780),t)}
  }
  if(t>=NX){ // mud lands on the screen: who is next
    const q=t-NX,r=rng(12);if(q<.4)for(let i=0;i<24;i++){const x=(i%4)*330+r()*120-20,y=Math.floor(i/4)*350+r()*120,k=back(seg(q,i%7*.03,i%7*.03+.14),1.4);if(k>0)splat(x,y,330*k,i%3?M1:'#6d4e33',i+20)}
    if(q>=.33){g.drawImage(mudTex,0,0,W,H,0,0,W,H)}
    if(q>.3){let o=eo(seg(q,.5,.65));for(const b of[NX+1.15,T[14]+.35,T[14]+1.3])o*=1-.95*cl(1-Math.abs(t-b)/.09);const e=t>T[14]-.1;
      eyes(460,1000+8*Math.sin(t*3),118,o,Math.sin(t*2.1)*.8,e?-.2:-.5);
      if(!e){line([['NOW',T[13]],['GUESS',w(13,'guess'),'#ffd84d']],310,fit('NOW GUESS',780),t);line([['WHO',w(13,'who')],['IS',w(13,'is')],['UNDER',w(13,'under')]],470,fit('WHO IS UNDER',780),t);line([['THIS',w(13,'this')],['MUD?',w(13,'mud')]],630,fit('WHO IS UNDER',780),t)}
      else{line([['CLUE:',T[14]]],290,130,t);line([['PINK',w(14,'pink'),'#ff9cc6']],455,220,t);line([['VERY',w(14,'very')],['SWEET',w(14,'sweet'),'#ff9cc6']],640,fit('VERY SWEET',780),t)}}
  }
  g.restore();
  // full screen word cards
  if(t>=NO[0]&&t<NO[1]){const q=t-NO[0];flat('#ff5470');rays(460,850,t*2,'rgba(255,255,255,.14)');ink('NOPE!',460,850,fit('NOPE!',760),{k:lerp(2.2,1,eo(seg(q,.02,.16)))*(1+.05*wob(t,NO[0]+.16,6,6)),rot:-.08+.05*wob(t,NO[0]+.16,7,5)})}
  if(t>=HR[0]&&t<HR[1]){flat('#2c4d8f');for(let i=0;i<7;i++){g.fillStyle='rgba(20,34,74,.55)';g.beginPath();g.arc(i*180,70+30*Math.sin(i*2+t),150,0,7);g.fill()}drops2(t*.8,W/2,-150,70,2200,1700,'#8fd0f5');
    const f=(s,t0,x,y,z,c,sh_=0)=>{const q=seg(t,t0-.06,t0+.14);if(q<=0)return;const b=wob(t,t0+.14,4,7);ink(s,x+sh_*Math.sin(t*75),lerp(y-900,y,q*q),z,{fill:c,sy:1-.18*b,sx:1+.12*b})};
    f('BUT CATS',w(6,'but'),460,480,fit('BUT CATS',780),'#fff');f('HATE',w(6,'hate'),460,800,fit('HATE',780),'#ff5470',7);f('RAIN.',w(6,'rain'),460,1140,fit('RAIN.',780),'#8fe0f7')}
  // quick band wipes at the two cuts back to the mud
  bands(seg(t,HR[1]-.16,HR[1]+.2),['#ffd84d','#ff9cc6','#8c6a49']);
  if(t>PO-.02&&t<PO+.12)K.flash(1-seg(t,PO,PO+.12));
  K.endcard(t,END);
}
export const cues=[['music/WashA',0,.8],['sfx/SpongeLoop',0,.8,Math.max(.5,S0())],['sfx/BubblePop_1',w(2,'r'),.9],['sfx/BubblePop_2',w(2,'a'),.9],['sfx/BoxThud',NO[0],1],['sfx/SpongeLoop',w(4,'keep')-.05,.8,T[5]-w(4,'keep')],['sfx/StepChime',T[5]-.02,.5],['sfx/MudPlop',w(6,'hate'),.8],['sfx/BrushSwish_1',HR[1]-.14,.8],['sfx/BubblePop_3',w(7,'blinked'),1],['sfx/RinseLoop',rs,1,re-rs+.1],['sfx/RevealChime',T[9]-.02,.7],['sfx/FurShake',PO-.45,.9,.5],['sfx/PetReveal',PO,.9],['sfx/Meow_1',E[11]+.05,.9],['sfx/MudPlop',NX,1],['sfx/MudPlop',NX+.12,.9],['sfx/BubblePop_1',NX+.5,.8],['sfx/BubblePop_2',w(14,'pink'),.8],['sfx/StarUp',END,.7]];
function S0(){return T[2]-.05}
