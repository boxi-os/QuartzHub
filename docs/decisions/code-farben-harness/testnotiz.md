---
title: Opal Messung
publish: true
---

```ts title="a.ts" {2}
// a comment
import { readFile } from "node:fs/promises"
export class Reader<T> extends Base implements Thing {
  private count: number = 42
  static readonly re = /ab+c/gi
  async read(path: string): Promise<T | null> {
    if (!path || this.count >= 10) return null
    const text = await readFile(`${path}/x.json`, "utf8")
    return JSON.parse(text) as T
  }
}
```

```js
/** doc @param x */
const f = (x) => ({ a: true, b: null, c: undefined, d: x ** 2 })
document.querySelector("#id").addEventListener("click", function () { throw new Error("no") })
```

```css
/* comment */
@media (min-width: 900px) and (prefers-color-scheme: dark) {
  .card > a:hover::before, #main[data-x="1"] { color: #ff0000 !important; margin: calc(1rem + 2px) auto; --x: var(--y, red); background: url("a.png"); }
}
```

```html
<!doctype html>
<!-- comment -->
<a href="x.html" class="btn" disabled>Text &amp; mehr</a>
<style>p { color: red }</style>
```

```python
# comment
from os import path
@decorator
def greet(name: str, n=3) -> None:
    """doc"""
    print(f"hi {name}", n * 2.5, True, None)
```

```json
{ "name": "x", "n": 1.5, "ok": true, "none": null, "list": [1, 2] }
```

```yaml
# comment
key: value
list:
  - "text"
  - 12
  - true
anchor: &a { b: *c }
```

```bash
# comment
for f in *.md; do echo "$f ${HOME}" | grep -q 'x' && exit 1; done
export A=1
```

```swift
// comment
struct Point: Codable { let x: Int = 1; func go() -> String? { return "a \(x)" } }
```

```sql
-- comment
SELECT name, COUNT(*) FROM users WHERE id = 3 AND name LIKE 'a%' GROUP BY name;
```

```diff
- old line
+ new line
@@ -1,2 +1,2 @@
```

```markdown
# Heading
**bold** *italic* [link](https://example.org) `code`
> quote
- item
```

Inline `const x = 1{:js}` und `plain`.
