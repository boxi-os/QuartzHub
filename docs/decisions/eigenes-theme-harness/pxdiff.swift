import AppKit
// pxdiff <dirA> <dirB>: per screenshot, share of differing pixels in the content column (x 370–1030).
let fm = FileManager.default; let a = CommandLine.arguments
func px(_ p: String) -> (Int, Int, [UInt8])? {
  guard let img = NSImage(contentsOfFile: p)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
  let w = img.width, h = img.height; var buf = [UInt8](repeating: 0, count: w * h * 4)
  let ctx = CGContext(data: &buf, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h)); return (w, h, buf)
}
for f in try! fm.contentsOfDirectory(atPath: a[1]).sorted() where f.hasSuffix(".png") {
  guard let (w1, h1, b1) = px("\(a[1])/\(f)"), let (w2, h2, b2) = px("\(a[2])/\(f)") else { continue }
  let w = min(w1, w2), h = min(h1, h2); var diff = 0, total = 0
  for y in 0..<h { for x in 370..<min(1030, w) { let i = (y * w1 + x) * 4, j = (y * w2 + x) * 4; total += 1
    if abs(Int(b1[i]) - Int(b2[j])) + abs(Int(b1[i+1]) - Int(b2[j+1])) + abs(Int(b1[i+2]) - Int(b2[j+2])) > 30 { diff += 1 } } }
  print(String(format: "%5.1f%%  h %5d → %5d  %@", 100 * Double(diff) / Double(total), h1, h2, f))
}
