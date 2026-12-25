#!/bin/bash
# comp.sh <outdir> [regex]: render world + UI for each shot -> <outdir>/pic/*.png
d=$1; re=${2:-.}; t=/tmp/comp-$$; mkdir -p $t/scenes $d/pic
sed -i -E "s/:-?(nan|inf)/:0/g" $d/scenes/*.json $d/*.world.json
for f in $d/scenes/*.json; do b=$(basename $f .json); b=${b#La06-}; echo $b | grep -Eq "$re" || continue; cp $f $t/scenes/Lphone-$b.json; W="$W $d/$b.world.json"; done
node --input-type=module -e "$(sed 's#<rect width="${W}" height="${H}" fill="\#6d8a6a"/>##' /mnt/project-files/work/4353-menus-every-device/tools/render.mjs)" x $t 2>&1 | tail -2
ls $t | head -3
(echo $W | tr ' ' '\n' | xargs -P3 -n 4 /tmp/bv/bin/python /tmp/w/r3d.py 844x390 2>&1 | grep -i "error\|Trace") 
cat > $t/s.js <<J
const { chromium } = require('playwright'); const fs=require('fs'),path=require('path');
(async()=>{const b=await chromium.launch();const p=await b.newPage({deviceScaleFactor:1,viewport:{width:844,height:390}});
const css=\`<style>@font-face{font-family:'Fredoka One';src:url(file:///tmp/fonts/fontsource-fredoka-one-5.3.1/package/files/fredoka-one-latin-400-normal.woff2)}@font-face{font-family:'Nunito';font-weight:400;src:url(file:///tmp/fonts/fontsource-nunito-5.3.1/package/files/nunito-latin-700-normal.woff2)}body{margin:0}svg,img{position:absolute;left:0;top:0}.b{position:absolute;font:9px sans-serif;background:#0008;color:#fff;padding:1px 3px}</style>\`;
for(const f of fs.readdirSync('$t').filter(f=>f.endsWith('.svg'))){const n=f.replace(/^Lphone-/,'').replace('.svg','');const w=JSON.parse(fs.readFileSync('$d/'+n+'.world.json'));
let bl='';for(const x of w.bills||[])if(x.d<60&&x.x>0&&x.x<844)bl+='<div class=b style="left:'+x.x+'px;top:'+x.y+'px">'+(x.t||x.n)+'</div>';
fs.writeFileSync('$t/h.html',css+'<img src="file://$(realpath $d)/'+n+'.3d.png">'+(process.env.BILLS?bl:'')+fs.readFileSync('$t/'+f,'utf8'));await p.goto('file://$t/h.html');await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:'$d/pic/'+n+'.png'});}await b.close()})();
J
node $t/s.js; ls $d/pic
