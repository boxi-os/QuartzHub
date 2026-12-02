import AppKit
// sbs <a.png> <b.png> <out.png> [maxHeight]: a and b side by side, cropped to maxHeight, scaled to half.
let a = CommandLine.arguments
func load(_ p: String) -> CGImage { NSImage(contentsOfFile: p)!.cgImage(forProposedRect: nil, context: nil, hints: nil)! }
let l = load(a[1]), r = load(a[2]); let maxH = a.count > 4 ? Int(a[4])! : 2400
let h = min(max(l.height, r.height), maxH), w = l.width + r.width + 20
let ctx = CGContext(data: nil, width: w / 2, height: h / 2, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.scaleBy(x: 0.5, y: 0.5); ctx.setFillColor(NSColor.red.cgColor); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
ctx.draw(l, in: CGRect(x: 0, y: h - l.height, width: l.width, height: l.height))
ctx.draw(r, in: CGRect(x: l.width + 20, y: h - r.height, width: r.width, height: r.height))
let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!); try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[3]))
