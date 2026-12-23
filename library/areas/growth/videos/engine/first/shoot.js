const {chromium}=require('playwright'),fs=require('fs'),http=require('http'),path=require('path');
const [,,v,mode,...a]=process.argv; // still t1 t2.. | clip from to outdir
(async()=>{const T={'.js':'text/javascript','.html':'text/html','.glb':'model/gltf-binary','.woff2':'font/woff2'};
const s=http.createServer((q,r)=>{const f=path.join('/tmp/w/web',decodeURIComponent(q.url.split('?')[0]));fs.readFile(f,(e,d)=>{if(e){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream'});r.end(d)})}).listen(0);
await new Promise(r=>s.on('listening',r));
const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage();p.on('console',m=>{if(!/GPU stall|GL Driver/.test(m.text()))console.log(m.text().slice(0,300))});p.on('pageerror',e=>console.log('ERR',e.message));
await p.goto(`http://localhost:${s.address().port}/index.html?${v}`);await p.waitForFunction('window.ready',null,{timeout:40000});
const get=async(t,f)=>fs.writeFileSync(f,Buffer.from((await p.evaluate(t=>F(t),t)).split(',')[1],'base64'));
const t0=Date.now();
if(mode=='still'){for(const t of a)await get(+t,`/tmp/w/st/${v}_${String(t).padStart(5,'0')}.jpg`);console.log(v,(Date.now()-t0)/a.length,'ms/frame')}
else if(mode=='cues'){fs.writeFileSync(`/tmp/w/${v}.json`,JSON.stringify(await p.evaluate(()=>({d:M.DUR,c:M.cues}))))}
else{const[x,y,o]=a;fs.mkdirSync(o,{recursive:true});for(let i=+x;i<+y;i++)await get(i/30,`${o}/${String(i).padStart(5,'0')}.jpg`);console.log(v,x,y,'done',(Date.now()-t0)/1000)}
await b.close();s.close()})();
