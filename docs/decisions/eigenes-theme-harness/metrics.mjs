const { chromium } = await import(new URL("../../../../QuartzControl/node_modules/playwright-core/index.mjs", import.meta.url));
import http from "node:http"; import fs from "node:fs"; import path from "node:path";
// metrics.mjs <build> <out.json> [shots-dir]: computed styles of the note's elements on a set of pages, light and dark.
const [root, out, shots] = process.argv.slice(2);
const pages = [
  "2-formatierung/02-struktur/ueberschriften", "2-formatierung/02-struktur/absaetze", "2-formatierung/02-struktur/trennlinien",
  "2-formatierung/01-text/betonung", "2-formatierung/03-listen/aufgaben", "2-formatierung/03-listen/verschachtelung",
  "2-formatierung/04-links/extern", "2-formatierung/04-links/wikilinks", "2-formatierung/04-links/einbettungen",
  "2-formatierung/05-callouts/alle-typen", "2-formatierung/05-callouts/verschachtelt", "2-formatierung/05-callouts/faltbar",
  "2-formatierung/06-code/bloecke", "2-formatierung/06-code/inline", "2-formatierung/07-tabellen/grundform",
  "2-formatierung/07-tabellen/breite-tabellen", "2-formatierung/10-fussnoten/grundform", "2-formatierung/12-medien/bilder",
  "2-formatierung/13-besonderes/html", "2-formatierung/08-mathematik/bloecke",
];
const selectors = [
  ".article-title", "article .el-p > p", "article h1", "article h2", "article h3", "article h4", "article h5", "article h6",
  "article a.internal", "article a.external", "article a.internal.broken", "article ul", "article ol", "article li",
  "article li > ul", "article li.task-list-item > input", "article li[data-task='x']", "article li.task-list-item",
  "article blockquote", "article .callout", "article .callout-title", "article .callout-content", "article .callout .callout",
  "article .callout[data-callout='warning']", "article .callout[data-callout='quote']",
  "article .table-container", "article table", "article th", "article td", "article hr", "article mark", "article strong", "article em",
  "article del", "article .footnotes", "article :not(pre) > code", "article pre", "article pre > code", "article img",
  "article .transclude", "article figcaption", "article .katex-display", "article dt", "article dd",
];
const props = ["color", "background-color", "font-family", "font-size", "font-weight", "font-style", "line-height", "letter-spacing",
  "text-transform", "text-decoration-line", "text-decoration-color", "text-decoration-style", "text-decoration-thickness",
  "text-underline-offset", "margin-top", "margin-bottom", "margin-left", "padding-top", "padding-bottom", "padding-left", "padding-right",
  "border-top", "border-bottom", "border-left", "border-right", "border-radius", "list-style-type", "width", "max-width", "opacity",
  "mask-image", "display", "white-space", "overflow-x", "vertical-align", "box-shadow"];
const server = http.createServer((req, res) => {
  let f = path.join(root, decodeURIComponent(req.url.split("?")[0]));
  if (fs.existsSync(f) && fs.statSync(f).isDirectory()) f = path.join(f, "index.html");
  if (!fs.existsSync(f) && fs.existsSync(f + ".html")) f += ".html";
  if (!fs.existsSync(f)) { res.writeHead(404); return res.end(); }
  const ext = path.extname(f);
  const type = { ".css": "text/css", ".js": "text/javascript", ".html": "text/html", ".svg": "image/svg+xml", ".png": "image/png", ".woff2": "font/woff2", ".webp": "image/webp", ".json": "application/json" }[ext] ?? "application/octet-stream";
  res.writeHead(200, { "content-type": type }); fs.createReadStream(f).pipe(res);
}).listen(0, "127.0.0.1");
await new Promise(r => server.once("listening", r));
const browser = await chromium.launch({ channel: "chrome", headless: true });
const result = {};
if (shots) fs.mkdirSync(shots, { recursive: true });
for (const mode of ["light", "dark"]) {
  const ctx = await browser.newContext({ colorScheme: mode, viewport: { width: 1400, height: 1000 } }); const tab = await ctx.newPage();
  await tab.addInitScript(m => localStorage.setItem("theme", m), mode);
  for (const page of pages) {
    await tab.goto(`http://127.0.0.1:${server.address().port}/${page}`, { waitUntil: "networkidle" });
    await tab.waitForTimeout(150);
    const data = await tab.evaluate(([selectors, props]) => {
      const out = {};
      const root = document.querySelector("article");
      out["@box"] = root ? (() => { const r = root.getBoundingClientRect(); const p = root.querySelector(".el-p > p"); const q = p?.getBoundingClientRect(); return { x: Math.round(r.x), w: Math.round(r.width), px: q && Math.round(q.x), pw: q && Math.round(q.width) }; })() : null;
      for (const sel of selectors) {
        const el = document.querySelector(sel); if (!el) continue;
        const cs = getComputedStyle(el); const o = {};
        for (const p of props) o[p] = cs.getPropertyValue(p);
        const r = el.getBoundingClientRect(); o["@x"] = Math.round(r.x); o["@w"] = Math.round(r.width); o["@h"] = Math.round(r.height);
        if (sel.endsWith(" li")) o["::marker color"] = getComputedStyle(el, "::marker").color;
        out[sel] = o;
      }
      return out;
    }, [selectors, props]);
    result[`${mode} ${page}`] = data;
    if (shots) await tab.screenshot({ path: path.join(shots, `${mode}-${page.replaceAll("/", "_")}.png`), fullPage: true });
  }
  await ctx.close();
}
fs.writeFileSync(out, JSON.stringify(result, null, 1));
await browser.close(); server.close();
console.log(Object.keys(result).length, "page/mode pairs →", out);
