// Renders the Privacy Vault app icon (calculator disguise, matching the
// CalcSafe mobile logo) with CoreGraphics.
//   swift tool/icon/make_icon.swift <out_dir>
// Produces icon_mac_1024.png (Apple grid: 824 px body, shadow) and
// icon_full_1024.png (full-bleed, for Windows / Linux / stores).
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
  CGColor(red: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
          blue: CGFloat(hex & 0xff) / 255, alpha: a)
}

func render(size: Int, inset: CGFloat, radiusRatio: CGFloat, shadow: Bool) -> CGImage {
  let s = CGFloat(size)
  let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.translateBy(x: 0, y: s); ctx.scaleBy(x: 1, y: -1) // top-left origin
  let body = CGRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
  let r = body.width * radiusRatio
  let path = CGPath(roundedRect: body, cornerWidth: r, cornerHeight: r, transform: nil)

  if shadow {
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: s * 0.012), blur: s * 0.03, color: rgb(0x000000, 0.45))
    ctx.addPath(path); ctx.setFillColor(rgb(0x1E3238)); ctx.fillPath()
    ctx.restoreGState()
  }
  // Background gradient (slate teal, like the mobile logo).
  ctx.saveGState()
  ctx.addPath(path); ctx.clip()
  let bg = CGGradient(colorsSpace: nil, colors: [rgb(0x34535B), rgb(0x22383E), rgb(0x16262B)] as CFArray,
                      locations: [0, 0.55, 1])!
  ctx.drawLinearGradient(bg, start: CGPoint(x: body.minX, y: body.minY),
                         end: CGPoint(x: body.maxX, y: body.maxY), options: [])
  // Soft highlight blob top-left.
  let glow = CGGradient(colorsSpace: nil, colors: [rgb(0x5FA8A0, 0.35), rgb(0x5FA8A0, 0)] as CFArray,
                        locations: [0, 1])!
  ctx.drawRadialGradient(glow, startCenter: CGPoint(x: body.minX + body.width * 0.28, y: body.minY + body.height * 0.18),
                         startRadius: 0, endCenter: CGPoint(x: body.minX + body.width * 0.28, y: body.minY + body.height * 0.18),
                         endRadius: body.width * 0.55, options: [])
  ctx.restoreGState()

  // 2×2 key tiles.
  let pad = body.width * 0.17, gap = body.width * 0.075
  let tile = (body.width - 2 * pad - gap) / 2
  let tr = tile * 0.24
  let teal = rgb(0x44DDC1)
  for row in 0..<2 {
    for col in 0..<2 {
      let rect = CGRect(x: body.minX + pad + CGFloat(col) * (tile + gap),
                        y: body.minY + pad + CGFloat(row) * (tile + gap), width: tile, height: tile)
      let tp = CGPath(roundedRect: rect, cornerWidth: tr, cornerHeight: tr, transform: nil)
      ctx.addPath(tp); ctx.setFillColor(rgb(0xFFFFFF, 0.075)); ctx.fillPath()
      ctx.addPath(tp); ctx.setStrokeColor(rgb(0xFFFFFF, 0.10)); ctx.setLineWidth(max(1, s * 0.003)); ctx.strokePath()

      let c = CGPoint(x: rect.midX, y: rect.midY), h = tile * 0.19
      ctx.setStrokeColor(teal); ctx.setLineWidth(tile * 0.075); ctx.setLineCap(.round)
      switch (row, col) {
      case (0, 0): // +
        ctx.move(to: CGPoint(x: c.x - h, y: c.y)); ctx.addLine(to: CGPoint(x: c.x + h, y: c.y))
        ctx.move(to: CGPoint(x: c.x, y: c.y - h)); ctx.addLine(to: CGPoint(x: c.x, y: c.y + h))
      case (0, 1): // −
        ctx.move(to: CGPoint(x: c.x - h, y: c.y)); ctx.addLine(to: CGPoint(x: c.x + h, y: c.y))
      case (1, 0): // ×
        let d = h * 0.78
        ctx.move(to: CGPoint(x: c.x - d, y: c.y - d)); ctx.addLine(to: CGPoint(x: c.x + d, y: c.y + d))
        ctx.move(to: CGPoint(x: c.x + d, y: c.y - d)); ctx.addLine(to: CGPoint(x: c.x - d, y: c.y + d))
      default: // /
        ctx.move(to: CGPoint(x: c.x + h * 0.55, y: c.y - h)); ctx.addLine(to: CGPoint(x: c.x - h * 0.55, y: c.y + h))
      }
      ctx.strokePath()
    }
  }
  return ctx.makeImage()!
}

func save(_ img: CGImage, _ path: String) {
  let url = URL(fileURLWithPath: path)
  let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, img, nil)
  CGImageDestinationFinalize(dest)
}

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
// Apple macOS icon grid: 1024 canvas, 824 body (100 px inset), ~22.5% radius.
save(render(size: 1024, inset: 100, radiusRatio: 0.225, shadow: true), "\(out)/icon_mac_1024.png")
save(render(size: 1024, inset: 16, radiusRatio: 0.2, shadow: false), "\(out)/icon_full_1024.png")
print("ok")
