import fs from "node:fs";
// diff.mjs <a.json> <b.json> [filter]: per selector and property, how many page/mode pairs differ, with one example.
const [a, b, filter] = process.argv.slice(2).map((x, i) => i < 2 ? JSON.parse(fs.readFileSync(x, "utf8")) : x);
const agg = {};
for (const key of Object.keys(a)) {
  const A = a[key], B = b[key] ?? {};
  for (const sel of new Set([...Object.keys(A), ...Object.keys(B)])) {
    if (filter && !sel.includes(filter)) continue;
    const x = A[sel], y = B[sel];
    if (!x || !y) { const k = `${sel} | presence`; (agg[k] ??= { n: 0, ex: `${key}: ${!!x} → ${!!y}` }).n++; continue; }
    if (sel === "@box") { for (const p of Object.keys(x)) if (x[p] !== y[p]) { const k = `@box | ${p}`; (agg[k] ??= { n: 0, ex: `${key}: ${x[p]} → ${y[p]}` }).n++; } continue; }
    for (const p of Object.keys(x)) {
      if (["@h"].includes(p)) continue;
      if (x[p] !== y[p]) { const k = `${sel} | ${p}`; (agg[k] ??= { n: 0, ex: `${key}: ${String(x[p]).slice(0, 90)} → ${String(y[p]).slice(0, 90)}` }).n++; }
    }
  }
}
for (const [k, v] of Object.entries(agg)) console.log(`${String(v.n).padStart(3)}  ${k}\n       ${v.ex}`);
