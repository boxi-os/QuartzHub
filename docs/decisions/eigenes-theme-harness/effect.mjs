// Which of a theme's variables change anything on the built site: sets each one to an odd value in Chrome and compares the
// computed styles of the note. Serve the build first (python3 -m http.server <port> --bind 127.0.0.1 in public/).
//   node effect.mjs <public> <theme.css> <port>
// Not seen this way: :hover, the page title (outside .center), types and headings no page uses.
import { createRequire } from 'node:module'
import fs from 'node:fs'
const [site, themeFile, port] = process.argv.slice(2)
const require = createRequire(new URL('../../../../QuartzControl/package.json', import.meta.url))
const { chromium } = require('playwright-core')
const css = fs.readFileSync(themeFile, 'utf8').replace(/\/\*[\s\S]*?\*\//g, '')
const names = new Map()
for (const [, sel, body] of css.matchAll(/([^{}]+)\{([^{}]*)\}/g)) if (/^\s*(body|\.theme-(light|dark))\s*$/.test(sel)) for (const m of body.matchAll(/--([\w-]+)\s*:\s*([^;]+);/g)) if (!names.has(m[1])) names.set(m[1], m[2].trim())
const re = /^(inline-title-|h[1-6]-|heading-|p-spacing|line-height-|file-line-width|bold-|link-|list-|checklist-|blockquote-|hr-|footnote-|callout-|qh-callout-|code-|table|embed)/
const pick = (n, v) => /color$|^callout-(default|summary|info|todo|important|tip|success|question|warning|fail|error|bug|example|quote)$|^code-(comment|function|important|keyword|operator|property|punctuation|string|tag|value|background)$|^embed-background/.test(n) ? 'rgb(1, 2, 3)'
  : /weight/.test(n) ? '200' : /font-style/.test(n) ? 'italic' : /font$/.test(n) ? 'Courier' : /decoration-style/.test(n) ? 'wavy' : /decoration(-hover)?$/.test(n) ? 'line-through' : /opacity/.test(n) ? '0.13'
  : /blend/.test(n) ? 'multiply' : /alignment/.test(n) ? 'bottom' : /white-space/.test(n) ? (v === 'pre' ? 'pre-wrap' : 'nowrap') : /line-height/.test(n) ? '3.3' : /border-start/.test(n) ? '9px solid rgb(1, 2, 3)' : /tint/.test(n) ? '77%' : '37px'
const b = await chromium.launch({ channel: 'chrome' })
const pages = ['index.html', '2-formatierung/05-callouts/alle-typen.html', ...fs.readdirSync(`${site}/2-formatierung`, { recursive: true }).filter(f => f.endsWith('.html')).map(f => '2-formatierung/' + f), '5-gestaltung/03-im-inhalt/code.html']
const hit = new Map([...names.keys()].filter(n => re.test(n)).map(n => [n, new Set()]))
for (const url of [...new Set(pages)].slice(0, 60)) {
  const p = await (await b.newContext({ colorScheme: 'light', viewport: { width: 1300, height: 900 } })).newPage()
  await p.goto(`http://127.0.0.1:${port}/${url}`); await p.waitForTimeout(300)
  const list = [...hit.keys()].map(n => [n, pick(n, names.get(n))])
  const r = await p.evaluate(list => {
    document.head.append(Object.assign(document.createElement('style'), { textContent: '*,*::before,*::after{transition:none!important;animation:none!important}' }))
    const els = [...document.querySelectorAll('.center, .center *, article, article *')].filter(e => !e.closest('svg') && !e.closest('.graph')).slice(0, 1500)
    const props = ['color', 'background-color', 'font-size', 'font-weight', 'font-style', 'font-family', 'line-height', 'letter-spacing', 'margin-top', 'margin-bottom', 'margin-left', 'padding-top', 'padding-left', 'border-top-width', 'border-top-color', 'border-left-width', 'border-left-color', 'border-left-style', 'border-bottom-color', 'border-bottom-width', 'border-top-left-radius', 'text-decoration-line', 'text-decoration-style', 'text-decoration-color', 'text-decoration-thickness', 'opacity', 'mix-blend-mode', 'vertical-align', 'white-space', 'max-width', 'width', 'mask-image', 'gap']
    const snap = () => els.map(e => [null, '::before', '::after', '::marker'].map(ps => { const c = getComputedStyle(e, ps); return props.slice(0, ps ? 20 : 99).map(k => c.getPropertyValue(k)).join('|') }).join('#'))
    const base = snap(); const st = document.createElement('style'); document.head.append(st); const out = {}
    for (const [n, v] of list) { st.textContent = `html, body, .theme-light, .theme-dark, :root[saved-theme] body { --${n}: ${v} !important }`
      const s = snap(); const i = s.findIndex((x, i) => x !== base[i]); if (i >= 0) out[n] = els[i].tagName.toLowerCase() + '.' + (els[i].className || '') }
    return out
  }, list)
  for (const [n, e] of Object.entries(r)) hit.get(n).add(e)
  await p.close()
}
console.log('OHNE WIRKUNG:', [...hit].filter(([, s]) => !s.size).map(([n]) => n).join(' '))
console.log('mit:', [...hit].filter(([, s]) => s.size).map(([n, s]) => n + ' (' + [...s][0].slice(0, 30) + ')').join(', '))
await b.close()
