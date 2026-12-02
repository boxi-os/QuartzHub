const { chromium } = await import(new URL("../../../../QuartzControl/node_modules/playwright-core/index.mjs", import.meta.url));
import http from "node:http"; import fs from "node:fs"; import path from "node:path";
// props.mjs <page> <selector> <prop,prop> <build>…: one element's computed properties in several builds.
const [page, sel, props, ...roots] = process.argv.slice(2);
const browser = await chromium.launch({ channel: "chrome", headless: true });
for (const root of roots) {
  const server = http.createServer((req, res) => {
    let f = path.join(root, decodeURIComponent(req.url.split("?")[0]));
    if (fs.existsSync(f) && fs.statSync(f).isDirectory()) f = path.join(f, "index.html");
    if (!fs.existsSync(f) && fs.existsSync(f + ".html")) f += ".html";
    if (!fs.existsSync(f)) { res.writeHead(404); return res.end(); }
    res.writeHead(200, { "content-type": f.endsWith(".css") ? "text/css" : f.endsWith(".js") ? "text/javascript" : "text/html" }); fs.createReadStream(f).pipe(res);
  }).listen(0, "127.0.0.1");
  await new Promise(r => server.once("listening", r));
  const tab = await browser.newPage({ viewport: { width: 1400, height: 1000 } });
  await tab.goto(`http://127.0.0.1:${server.address().port}/${page}`, { waitUntil: "networkidle" });
  console.log(root, JSON.stringify(await tab.evaluate(([sel, props]) => { const el = document.querySelector(sel); const cs = getComputedStyle(el); return Object.fromEntries(props.split(",").map(p => [p, cs.getPropertyValue(p)])); }, [sel, props])));
  await tab.close(); server.close();
}
await browser.close();
