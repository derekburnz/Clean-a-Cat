// node shots.js <gateout> <pngdir> <size,size> [scenes...] : one png a scene
const { chromium } = require('playwright'); const fs=require('fs'),path=require('path');
(async()=>{const [,,src,out,...rest]=process.argv; fs.mkdirSync(out,{recursive:true});
const files=fs.readdirSync(src).filter(f=>f.endsWith('.svg')&&(!rest.length||rest.some(r=>new RegExp(r).test(f))));
const b=await chromium.launch(); 
const css=`<style>@font-face{font-family:'Fredoka One';src:url(file:///tmp/fonts/fontsource-fredoka-one-5.3.1/package/files/fredoka-one-latin-400-normal.woff2)}@font-face{font-family:'Nunito';font-weight:400;src:url(file:///tmp/fonts/fontsource-nunito-5.3.1/package/files/nunito-latin-700-normal.woff2)}body{margin:0}</style>`;
fs.writeFileSync('/tmp/shotpage.html',css);
let i=0; async function w(){const p=await b.newPage({deviceScaleFactor:1});while(i<files.length){const f=files[i++];const s=fs.readFileSync(path.join(src,f),'utf8');const m=/width="(\d+)" height="(\d+)"/.exec(s);await p.setViewportSize({width:+m[1],height:+m[2]});const h=`/tmp/shot-${process.pid}-${f}.html`;fs.writeFileSync(h,css+s);await p.goto('file://'+h);await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:path.join(out,f.replace('.svg','.png'))});fs.unlinkSync(h);}await p.close()}
await Promise.all([w(),w(),w(),w()]);await b.close();})();
