// Contrast of every piece of code text on a built site, in headless Chrome (docs/decisions/code-farben-harness/README.md).
// usage: node measure.mjs <label>=<site dir> ...    env: MODE=light|dark, SKIP=<page>.html, OUT=<json>
import { spawn } from "node:child_process"; import http from "node:http"; import fs from "node:fs"; import path from "node:path"; import os from "node:os"
const out = {}
const chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
let c, port
// A Chrome that broke away is started again: without this every page after it was "fetch failed" (Example, 2026-12-22).
const launch = async () => { c?.kill("SIGKILL"); s = undefined; const profile = fs.mkdtempSync(path.join(os.tmpdir(), "opal-chrome-"))
  c = spawn(chrome, ["--headless=new", "--remote-debugging-port=0", `--user-data-dir=${profile}`, "--window-size=1440,1200", "--no-first-run", "about:blank"], { stdio: ["ignore", "ignore", "pipe"] })
  const ws = await new Promise((r) => { let b = ""; c.stderr.on("data", (d) => { b += d; const m = b.match(/ws:\/\/\S+/); if (m) r(m[0]) }) }); port = new URL(ws).port }
let s, tab, id = 0; const wait = new Map(); const ev = []; let media
const onmessage = (m) => { const d = JSON.parse(m.data); if (d.id) { wait.get(d.id)(d); wait.delete(d.id) } else ev.push(d.method) }
const send = (method, params = {}) => new Promise((r, x) => { const t = setTimeout(() => x(new Error("timeout " + method)), 10000); wait.set(++id, (d) => { clearTimeout(t); r(d) }); s.send(JSON.stringify({ id, method, params })) })
const open = async () => { if (s) { s.close(); await fetch(`http://127.0.0.1:${port}/json/close/${tab.id}`).catch(() => {}) }
  tab = await (await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, { method: "PUT" })).json(); s = new WebSocket(tab.webSocketDebuggerUrl); s.onmessage = onmessage; await new Promise((r) => (s.onopen = r))
  await send("Page.enable"); await send("Network.enable"); await send("Network.setBlockedURLs", { urls: ["https://*"] }); await send("Emulation.setEmulatedMedia", { features: media }) }
await launch()
const MEASURE = `(() => {
 const cv=document.createElement('canvas');cv.width=cv.height=1;const g=cv.getContext('2d',{willReadFrequently:true});
 const rgba=(c)=>{g.clearRect(0,0,1,1);g.fillStyle='#000';g.fillStyle=c;g.fillRect(0,0,1,1);const d=g.getImageData(0,0,1,1).data;return[d[0],d[1],d[2],d[3]/255]};
 const over=(a,b)=>[0,1,2].map(i=>a[i]*a[3]+b[i]*(1-a[3])).concat(1);
 const lum=(c)=>{const f=c.slice(0,3).map(v=>{v/=255;return v<=.03928?v/12.92:((v+.055)/1.055)**2.4});return .2126*f[0]+.7152*f[1]+.0722*f[2]};
 const bg=(e)=>{const l=[];for(let n=e;n;n=n.parentElement){const c=rgba(getComputedStyle(n).backgroundColor);if(c[3]>0){l.push(c);if(c[3]>=.999)break}}let r=[255,255,255,1];for(const c of l.reverse())r=over(c,r);return r};
 const hex=(c)=>'#'+c.slice(0,3).map(v=>Math.round(v).toString(16).padStart(2,'0')).join('');
 const rows={};
 for(const code of document.querySelectorAll('pre > code, :not(pre) > code')){ if(code.classList.contains('mermaid'))continue;
  const inline=code.parentElement.tagName!=='PRE';
  const w=document.createTreeWalker(code,NodeFilter.SHOW_TEXT);let t;
  while(t=w.nextNode()){const x=t.data.trim();if(!x)continue;const e=t.parentElement;if(!e.getClientRects().length)continue;
   const b=bg(e);const cs=getComputedStyle(e);let op=1;for(let n=e;n&&n!==code;n=n.parentElement)op*=+getComputedStyle(n).opacity;const fc=rgba(cs.color);fc[3]*=op;const f=over(fc,b);const L=[lum(f),lum(b)].sort((p,q)=>q-p);const r=(L[0]+.05)/(L[1]+.05);
   const tok=e.closest('[data-token-type]');const hl=!!e.closest('[data-highlighted-line]');
   const k=[inline?'inline':'block',hl?'hl':'',tok&&code.contains(tok)?tok.dataset.tokenType:'(plain)',hex(f),hex(b)].join('|');
   const o=rows[k]??={ratio:+r.toFixed(2),n:0,sample:x.slice(0,24),lang:code.dataset.language||''};o.n++}}
 return JSON.stringify({rows,theme:document.documentElement.getAttribute('saved-theme'),blocks:document.querySelectorAll('pre > code').length})})()`
for (const arg of process.argv.slice(2)) {
  const [label, dir] = arg.split("=")
  const srv = http.createServer((q, r) => { let p = path.join(dir, decodeURIComponent(new URL(q.url, "http://x").pathname)); if (fs.existsSync(p) && fs.statSync(p).isDirectory()) p = path.join(p, "index.html"); else if (!fs.existsSync(p)) p += ".html"
    if (!fs.existsSync(p)) { r.writeHead(404); return r.end() }
    r.writeHead(200, { "content-type": { ".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript", ".json": "application/json", ".svg": "image/svg+xml" }[path.extname(p)] ?? "application/octet-stream" }); r.end(fs.readFileSync(p)) })
  await new Promise((r) => srv.listen(0, "127.0.0.1", r))
  const pages = fs.readdirSync(dir, { recursive: true }).filter((f) => f !== process.env.SKIP && f.endsWith(".html") && /<pre[^>]*data-language/.test(fs.readFileSync(path.join(dir, f), "utf8")))
  for (const mode of process.env.MODE ? [process.env.MODE] : ["light", "dark"]) {
    const acc = {}; let blocks = 0, wrong = 0
    media = [{ name: "prefers-color-scheme", value: mode }, { name: "prefers-reduced-motion", value: "reduce" }]
    for (const p of pages) { for (let tries = 1; ; tries++) { try { await open()
      ev.length = 0; await send("Page.navigate", { url: `http://127.0.0.1:${srv.address().port}/${encodeURI(p)}` })
      for (let i = 0; i < 200 && !ev.includes("Page.loadEventFired"); i++) await new Promise((r) => setTimeout(r, 25))
      await send("Runtime.evaluate", { expression: `document.documentElement.setAttribute('saved-theme','${mode}');document.body?.classList.toggle('theme-dark','${mode}'==='dark');document.body?.classList.toggle('theme-light','${mode}'==='light')` })
      await new Promise((r) => setTimeout(r, 200))
      const res = await send("Runtime.evaluate", { expression: MEASURE, returnByValue: true })
      const v = JSON.parse(res.result.result.value); blocks += v.blocks; if (v.theme !== mode) wrong++
      for (const [k, o] of Object.entries(v.rows)) { const a = (acc[k] ??= { ...o, n: 0, pages: 0 }); a.n += o.n; a.pages++ }
      if (p === "opal-messung.html") { const shot = await send("Page.captureScreenshot", { format: "png", captureBeyondViewport: true, clip: { x: 300, y: 0, width: 850, height: 2600, scale: 1 } }); fs.writeFileSync(path.join(path.dirname(dir), `shot-${label}-${mode}.png`), Buffer.from(shot.result.data, "base64")) }
      break } catch (e) { await launch(); if (tries === 3) { console.log("NOT MEASURED", label, mode, p, e.message); break } } } }
    out[`${label} ${mode}`] = { pages: pages.length, blocks, wrong, rows: acc }
    const list = Object.entries(acc).sort((a, b) => a[1].ratio - b[1].ratio), total = list.reduce((s, [, o]) => s + o.n, 0), bad = list.filter(([, o]) => o.ratio < 4.5)
    console.log(`\n== ${label} ${mode}: ${pages.length} pages, ${blocks} blocks, ${total} text runs, below 4.5: ${bad.reduce((s, [, o]) => s + o.n, 0)}${wrong ? ", THEME WRONG " + wrong : ""}`)
    for (const [k, o] of list.slice(0, Math.max(bad.length, 4))) console.log(o.ratio.toFixed(2).padStart(6), k.padEnd(48), `n=${o.n}`.padEnd(8), o.lang.padEnd(6), o.sample)
  }
  srv.close()
}
fs.writeFileSync(process.env.OUT ?? "/dev/null", JSON.stringify(out)); c.kill(); process.exit(0)
