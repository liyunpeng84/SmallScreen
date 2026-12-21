import AppKit

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for n in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = n * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(px)/512, y: CGFloat(px)/512)
        let tile = NSBezierPath(roundedRect: NSRect(x: 32,y: 32,width: 448,height: 448), xRadius: 102,yRadius: 102)
        // Use a deterministic gradient without per-pixel dithering so PNG compresses well.
        NSColor.white.setFill()
        tile.fill()
        NSGraphicsContext.current!.flushGraphics()
        for y in 0..<px {
            let row = rep.bitmapData! + y * rep.bytesPerRow
            for x in 0..<px {
                let pixel = row + 4 * x
                let alpha = Int(pixel[3])
                if alpha == 0 { continue }
                let step = max(0, min(256, ((px-y)*512/px - 32)*256/448))
                pixel[0] = UInt8((26 - step*10/256)*alpha/255)
                pixel[1] = UInt8((46 + step*127/256)*alpha/255)
                pixel[2] = UInt8((153 + step*69/256)*alpha/255)
            }
        }
        NSColor.white.set()
        let frame = NSBezierPath(roundedRect: NSRect(x: 98,y: 173,width: 316,height: 206), xRadius: 24,yRadius: 24)
        frame.lineWidth = 24
        frame.stroke()
        NSBezierPath(roundedRect: NSRect(x: 184,y: 109,width: 144,height: 24), xRadius: 12,yRadius: 12).fill()
        let marks = NSBezierPath()
        for (x,y,d) in [(213,246,-1),(299,306,1)] {
            marks.move(to: NSPoint(x:x+52*d,y:y))
            marks.line(to: NSPoint(x:x,y:y))
            marks.line(to: NSPoint(x:x,y:y+38*d))
        }
        marks.lineWidth = 22
        marks.lineCapStyle = .round
        marks.lineJoinStyle = .round
        marks.stroke()
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"
        try rep.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}
