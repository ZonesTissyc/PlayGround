#!/usr/bin/env bash
set -Eeuo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
OPENCODE_WEB_DIR="${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}"
DIST_DIR="${BUILD_DIR:-$PROJECT_DIR/dist}"
[[ "$DIST_DIR" = /* ]] || DIST_DIR="$PROJECT_DIR/$DIST_DIR"
case "$DIST_DIR/" in "$PROJECT_DIR/"*) ;; *) echo 'BUILD_DIR must be inside PROJECT_DIR.' >&2; exit 1 ;; esac

run_timed() { /usr/bin/time -p "$@"; }
run_timed mkdir -p "$OPENCODE_WEB_DIR" "$DIST_DIR"

if [[ -f "$PROJECT_DIR/package.json" ]]; then
  if [[ -f "$PROJECT_DIR/package-lock.json" ]]; then
    run_timed npm ci --no-audit --no-fund
  else
    run_timed npm install --no-audit --no-fund
  fi
  if run_timed node -e 'const p=require(process.argv[1]); process.exit(p.scripts?.build ? 0 : 1)' "$PROJECT_DIR/package.json"; then
    run_timed npm run build
  fi
  if [[ ! -f "$DIST_DIR/index.html" ]]; then
    echo "Build did not create $DIST_DIR/index.html" >&2
    exit 1
  fi
elif [[ -f "$PROJECT_DIR/index.html" ]]; then
  run_timed cp "$PROJECT_DIR/index.html" "$DIST_DIR/index.html"
elif [[ ! -f "$DIST_DIR/index.html" ]]; then
  # A self-contained starter build keeps an empty remix immediately playable.
  run_timed tee "$DIST_DIR/index.html" >/dev/null <<'HTML'
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no"><meta name="theme-color" content="#080d1d"><title>Last Light — Earth Defense</title>
<style>
:root{color-scheme:dark;font-family:Inter,ui-sans-serif,system-ui,-apple-system,Segoe UI,sans-serif}*{box-sizing:border-box}body{margin:0;min-height:100vh;background:radial-gradient(ellipse at 50% -20%,#263962 0,#10182c 44%,#070a14 100%);color:#eef5ff;display:grid;place-items:center;padding:18px}.shell{width:min(100%,1000px)}header{display:flex;justify-content:space-between;align-items:center;margin:0 2px 12px;gap:12px}.brand{font-size:12px;font-weight:800;letter-spacing:.2em;color:#9fb5d4}.brand b{color:#74f4d0}.status{font-size:11px;letter-spacing:.12em;color:#92a6c7}.status i{display:inline-block;width:7px;height:7px;border-radius:50%;background:#79f3d0;box-shadow:0 0 12px #79f3d0;margin-right:7px}.stage{position:relative;overflow:hidden;border:1px solid #334463;border-radius:16px;background:#0a1020;box-shadow:0 26px 90px #0009,0 0 48px #4767a01a;aspect-ratio:16/9}canvas{display:block;width:100%;height:100%;touch-action:none}.overlay{position:absolute;inset:0;display:grid;place-items:center;text-align:center;background:linear-gradient(90deg,#090f20e8,#10182ac4,#090f20e8);padding:18px}.overlay.hidden{display:none}.panel{max-width:470px}.eyebrow{color:#86f0d1;font-size:10px;font-weight:800;letter-spacing:.24em}.panel h1{font-size:clamp(28px,5vw,52px);line-height:.95;letter-spacing:-.055em;margin:12px 0}.panel p{color:#b6c5dc;line-height:1.6;font-size:clamp(12px,1.6vw,15px);margin:12px auto 20px}.play{border:0;border-radius:8px;padding:13px 25px;background:#77f0ce;color:#07131d;font-size:12px;font-weight:900;letter-spacing:.14em;cursor:pointer;box-shadow:0 5px 24px #69f2cb55}.play:active{transform:translateY(1px)}.tip{font-size:10px!important;color:#8294af!important;margin:12px 0 0!important}.footer{display:flex;justify-content:space-between;gap:10px;color:#788aa9;font-size:10px;letter-spacing:.07em;margin:10px 3px 0}.mobile-controls{position:absolute;inset:auto 12px 12px;display:none;justify-content:space-between;pointer-events:none}.mobile-controls button{pointer-events:auto;border:1px solid #b9d8ff66;background:#16263b99;color:#fff;border-radius:50%;width:58px;height:58px;font-weight:900;touch-action:none}.mobile-controls .fire{border-color:#8bf5da99;background:#164437aa;color:#aaffeb}@media(max-width:600px){body{padding:12px}.stage{aspect-ratio:4/5}.brand{font-size:10px}.status{font-size:9px}.mobile-controls{display:flex}.footer{font-size:9px}.overlay{background:#091122d9}}
</style></head>
<body><main class="shell"><header><div class="brand"><b>●</b> ORBITAL DEFENSE / 07</div><div class="status"><i></i>THREAT DETECTED</div></header><section class="stage" aria-label="Arcade game"><canvas id="game" aria-label="Shoot the alien UFO"></canvas><div class="overlay" id="overlay"><div class="panel"><div class="eyebrow">A ONE-PERSON DEFENSE INITIATIVE</div><h1>LAST LIGHT</h1><p>A strange craft has crossed the atmosphere. Hold the line, protect the outpost, and send the visitor back into orbit.</p><button class="play" id="play">START GAME</button><p class="tip">A / D or ← / → to move · SPACE to fire · touch to aim and fire</p></div></div><div class="mobile-controls"><button id="left" aria-label="Move left">◀</button><button class="fire" id="fire" aria-label="Fire">FIRE</button><button id="right" aria-label="Move right">▶</button></div></section><div class="footer"><span>FIELD REPORT: <span id="message">AWAITING ORDERS</span></span><span>SHOTS <b id="score">00</b> &nbsp;·&nbsp; HULL <b id="health">03</b></span></div></main>
<script>
(()=>{const c=document.querySelector('#game'),ctx=c.getContext('2d'),overlay=document.querySelector('#overlay'),scoreEl=document.querySelector('#score'),healthEl=document.querySelector('#health'),msg=document.querySelector('#message');let w=0,h=0,player={x:0,y:0},shots=[],enemy={x:0,y:0,vx:1.3},stars=[],score=0,health=3,playing=false,held={},last=0,fireWait=0,enemyFire=0,enemyShots=[];const resize=()=>{const r=c.getBoundingClientRect(),d=Math.min(devicePixelRatio||1,2);w=r.width;h=r.height;c.width=w*d;c.height=h*d;ctx.setTransform(d,0,0,d,0,0);player.y=h*.83;player.x=Math.min(player.x||w*.5,w-22);enemy.x=w*.5;enemy.y=h*.16;stars=Array.from({length:65},()=>({x:Math.random()*w,y:Math.random()*h,z:Math.random()*1.7+.3}))};new ResizeObserver(resize).observe(c);resize();const start=()=>{playing=true;overlay.classList.add('hidden');msg.textContent='DEFEND THE OUTPOST';c.focus()};document.querySelector('#play').onclick=start;const key=(e,on)=>{if(['ArrowLeft','ArrowRight',' ','a','d','A','D'].includes(e.key))e.preventDefault();held[e.key.toLowerCase()]=on;if(e.key===' '&&on)held.fire=true};window.addEventListener('keydown',e=>key(e,true));window.addEventListener('keyup',e=>key(e,false));const touchMove=(dir,on)=>{held[dir]=on};for(const [id,dir] of [['left','left'],['right','right']]){let b=document.getElementById(id);b.addEventListener('pointerdown',e=>{e.preventDefault();b.setPointerCapture(e.pointerId);touchMove(dir,true)});for(const ev of ['pointerup','pointercancel','lostpointercapture'])b.addEventListener(ev,()=>touchMove(dir,false))}let fire=document.querySelector('#fire');fire.addEventListener('pointerdown',e=>{e.preventDefault();held.fire=true});for(const ev of ['pointerup','pointercancel','pointerleave'])fire.addEventListener(ev,()=>held.fire=false);c.addEventListener('pointerdown',e=>{if(!playing)start();const r=c.getBoundingClientRect();player.x=e.clientX-r.left;if(e.pointerType==='touch')held.fire=true});c.addEventListener('pointermove',e=>{if(e.buttons||e.pointerType==='touch'){const r=c.getBoundingClientRect();player.x=e.clientX-r.left}});c.addEventListener('pointerup',()=>held.fire=false);function roundRect(x,y,w,h,r){ctx.beginPath();ctx.roundRect(x,y,w,h,r);ctx.fill()}function draw(t){const dt=Math.min((t-last)/16.67||1,2);last=t;ctx.clearRect(0,0,w,h);let sky=ctx.createLinearGradient(0,0,0,h);sky.addColorStop(0,'#0b1429');sky.addColorStop(1,'#111629');ctx.fillStyle=sky;ctx.fillRect(0,0,w,h);for(const s of stars){s.y+=s.z*dt;if(s.y>h)s.y=0;ctx.globalAlpha=.25+s.z*.3;ctx.fillStyle='#c8dcff';ctx.fillRect(s.x,s.y,s.z*1.2,s.z*1.2)}ctx.globalAlpha=1;const earth=ctx.createLinearGradient(0,h*.88,0,h);earth.addColorStop(0,'#16344a');earth.addColorStop(1,'#0b1826');ctx.fillStyle=earth;ctx.fillRect(0,h*.91,w,h*.09);ctx.fillStyle='#3de0bd';ctx.globalAlpha=.25;ctx.fillRect(0,h*.91,w,2);ctx.globalAlpha=1;
if(playing){if(held.left||held.a)player.x-=4.6*dt;if(held.right||held.d)player.x+=4.6*dt;player.x=Math.max(22,Math.min(w-22,player.x));fireWait-=dt;if((held[' ']||held.fire)&&fireWait<=0){shots.push({x:player.x,y:player.y-20});fireWait=13}enemy.x+=enemy.vx*dt;if(enemy.x>w-57||enemy.x<57){enemy.vx*=-1;enemy.y+=11}if(enemy.y>h*.39){enemy.y=h*.16;health--;healthEl.textContent=String(health).padStart(2,'0');if(health<=0){playing=false;msg.textContent='OUTPOST OVERRUN';overlay.classList.remove('hidden');document.querySelector('.panel h1').textContent='MISSION LOST';document.querySelector('.panel p').textContent='The outpost is quiet for now. Rally the defense and try again.';document.querySelector('#play').textContent='REDEPLOY';health=3;healthEl.textContent='03'}}enemyFire+=dt;if(enemyFire>100){enemyShots.push({x:enemy.x,y:enemy.y+20});enemyFire=0}for(const s of shots)s.y-=8*dt;shots=shots.filter(s=>s.y>-10);for(const s of enemyShots)s.y+=3.2*dt;enemyShots=enemyShots.filter(s=>s.y<h);if(shots.some(s=>Math.abs(s.x-enemy.x)<34&&Math.abs(s.y-enemy.y)<19)){shots=[];score++;scoreEl.textContent=String(score).padStart(2,'0');enemy.y=Math.max(60,enemy.y-15);enemy.vx*=1.11;msg.textContent='DIRECT HIT — KEEP FIRING'}if(enemyShots.some(s=>Math.abs(s.x-player.x)<15&&Math.abs(s.y-player.y)<15)){enemyShots=[];health--;healthEl.textContent=String(health).padStart(2,'0');msg.textContent='HULL BREACH — EVADE'}if(health<=0){health=3;healthEl.textContent='03';playing=false;msg.textContent='OUTPOST OVERRUN';overlay.classList.remove('hidden')}}
// alien saucer with a luminous tractor beam
ctx.save();ctx.globalAlpha=.14;ctx.fillStyle='#77f3db';ctx.beginPath();ctx.moveTo(enemy.x-15,enemy.y+8);ctx.lineTo(enemy.x+15,enemy.y+8);ctx.lineTo(enemy.x+42,enemy.y+65);ctx.lineTo(enemy.x-42,enemy.y+65);ctx.fill();ctx.restore();ctx.fillStyle='#c2ffee';ctx.beginPath();ctx.ellipse(enemy.x,enemy.y-5,25,10,0,Math.PI,0);ctx.fill();ctx.fillStyle='#61ddc0';ctx.beginPath();ctx.ellipse(enemy.x,enemy.y,43,8,0,0,Math.PI*2);ctx.fill();ctx.fillStyle='#f1bd70';for(let i=-1;i<=1;i++)roundRect(enemy.x+i*22-2,enemy.y-1,4,3,2);ctx.fillStyle='#fff5d5';ctx.beginPath();ctx.ellipse(enemy.x,enemy.y-7,14,5,0,Math.PI,0);ctx.fill();
// tiny ground defender
ctx.fillStyle='#d9e9ff';roundRect(player.x-7,player.y-15,14,20,4);ctx.fillStyle='#79efcf';ctx.beginPath();ctx.arc(player.x,player.y-18,6,0,Math.PI*2);ctx.fill();ctx.fillStyle='#eef7ff';roundRect(player.x-2,player.y-31,4,16,2);ctx.fillStyle='#8df7d7';for(const s of shots)roundRect(s.x-2,s.y-8,4,12,2);ctx.fillStyle='#ff8e73';for(const s of enemyShots)roundRect(s.x-2,s.y-5,4,10,2);requestAnimationFrame(draw)}requestAnimationFrame(draw)})();
</script></body></html>
HTML
fi

run_timed node - "$PROJECT_DIR" "$DIST_DIR" "$OPENCODE_WEB_DIR" "$PORT" <<'NODE'
const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');
const [project, dist, metadata, portText] = process.argv.slice(2);
const port = Number(portText);
if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('PORT must be a valid TCP port.');
const output = path.join(metadata, 'deployment-output.json');
fs.writeFileSync(output, JSON.stringify({ project, directory: dist }));
const mime = { '.html':'text/html; charset=utf-8', '.js':'text/javascript; charset=utf-8', '.css':'text/css; charset=utf-8', '.json':'application/json', '.svg':'image/svg+xml', '.png':'image/png', '.jpg':'image/jpeg', '.webp':'image/webp', '.ico':'image/x-icon' };
const server = http.createServer((req, res) => {
  let pathname;
  try { pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname); }
  catch { res.writeHead(400); return res.end('Bad request'); }
  const file = path.resolve(dist, '.' + pathname);
  if (file !== dist && !file.startsWith(dist + path.sep)) { res.writeHead(403); return res.end('Forbidden'); }
  let target = file;
  try { if (fs.statSync(target).isDirectory()) target = path.join(target, 'index.html'); }
  catch { target = path.join(dist, 'index.html'); }
  fs.readFile(target, (error, data) => {
    if (error) { res.writeHead(404); return res.end('Not found'); }
    res.writeHead(200, { 'Content-Type': mime[path.extname(target)] || 'application/octet-stream', 'Cache-Control': 'no-store' });
    res.end(data);
  });
});
server.listen(port, '0.0.0.0', () => console.log(`Serving ${dist} on port ${port}`));
for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => server.close(() => process.exit(0)));
NODE
