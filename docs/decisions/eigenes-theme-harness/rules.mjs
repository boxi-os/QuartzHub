const { chromium } = await import(new URL("../../../../QuartzControl/node_modules/playwright-core/index.mjs", import.meta.url));
import http from "node:http"; import fs from "node:fs"; import path from "node:path";
// rules.mjs <build> <page> <selector> <property>: the matching rules that set the property, in cascade order.
const [root, page, sel, prop] = process.argv.slice(2);
const server = http.createServer((req, res) => {
  let f = path.join(root, decodeURIComponent(req.url.split("?")[0]));
  if (fs.existsSync(f) && fs.statSync(f).isDirectory()) f = path.join(f, "index.html");
  if (!fs.existsSync(f) && fs.existsSync(f + ".html")) f += ".html";
  if (!fs.existsSync(f)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { "content-type": f.endsWith(".css") ? "text/css" : f.endsWith(".js") ? "text/javascript" : "text/html" }); fs.createReadStream(f).pipe(res);
}).listen(0, "127.0.0.1");
await new Promise(r => server.once("listening", r));
const browser = await chromium.launch({ channel: "chrome", headless: true });
const tab = await browser.newPage();
await tab.goto(`http://127.0.0.1:${server.address().port}/${page}`, { waitUntil: "networkidle" });
const client = await tab.context().newCDPSession(tab);
await client.send("DOM.enable"); await client.send("CSS.enable");
const { root: doc } = await client.send("DOM.getDocument", { depth: -1 });
const { nodeId } = await client.send("DOM.querySelector", { nodeId: doc.nodeId, selector: sel });
const m = await client.send("CSS.getMatchedStylesForNode", { nodeId });
for (const r of m.matchedCSSRules) {
  const d = r.rule.style.cssProperties.filter(p => p.name === prop || p.name.startsWith(prop.split("-")[0] + "-block") || p.name === prop.split("-")[0]);
  if (d.length) console.log((r.rule.layers ?? []).map(l => l.text).join(".") || "-", "|", r.rule.selectorList.text.slice(0, 160), "|", d.map(p => `${p.name}: ${p.value}`).join("; "));
}
await browser.close(); server.close();
