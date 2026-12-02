import AppKit
// crop <in.png> <out.png> <y> <h> [x] [w]: a band of a screenshot.
let a = CommandLine.arguments
let img = NSImage(contentsOfFile: a[1])!.cgImage(forProposedRect: nil, context: nil, hints: nil)!
let x = a.count > 5 ? Int(a[5])! : 0, w = a.count > 6 ? Int(a[6])! : img.width
let y = Int(a[3])!, h = min(Int(a[4])!, img.height - y)
let rep = NSBitmapImageRep(cgImage: img.cropping(to: CGRect(x: x, y: y, width: w, height: h))!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
