import AppKit
let dir = URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent(".build/Cue.iconset")
try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = size * scale
        let image = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:32)!
        let context = NSGraphicsContext(bitmapImageRep:image)!
        NSGraphicsContext.current = context
        let c = context.cgContext
        c.scaleBy(x:CGFloat(n)/1024,y:CGFloat(n)/1024)
        let rect=NSRect(x:100,y:100,width:824,height:824)
        let base=NSBezierPath(roundedRect:rect,xRadius:195,yRadius:195)
        c.saveGState()
        c.setShadow(offset:CGSize(width:0,height:-20),blur:32,color:NSColor.black.withAlphaComponent(0.25).cgColor)
        NSColor.systemYellow.setFill()
        base.fill()
        c.restoreGState()
        NSGradient(starting:NSColor(srgbRed:1,green:0.87,blue:0.35,alpha:1),ending:NSColor(srgbRed:1,green:0.73,blue:0.09,alpha:1))!.draw(in:base,angle:-90)
        NSColor(white:0.11,alpha:1).set()
        for radius:CGFloat in [264,146] {
            let p = NSBezierPath()
            p.appendArc(withCenter:NSPoint(x:505,y:512),radius:radius,startAngle:39,endAngle:321)
            p.lineWidth=72
            p.lineCapStyle = .round
            p.stroke()
        }
        NSBezierPath(ovalIn:CGRect(x:685,y:449,width:126,height:126)).fill()
        let path = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try image.representation(using:.png,properties:[:])!.write(to:dir.appendingPathComponent(path))
    }
}
