import AppKit
import PDFKit
@main struct Files {
    @MainActor static func main() async throws {
        let dir = URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("Examples")
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        let size = NSSize(width:1120,height:660)
        let image = NSImage(size:size)
        image.lockFocus()
        NSColor.white.setFill()
        NSRect(origin:.zero,size:size).fill()
        let lines = ["Juniper Kitchen", "Lunch receipt", "Mushroom risotto       €14.00","Lemonade                €4.00","Total paid             €18.00","VISA • THANK YOU"]
        for (i,s) in lines.enumerated(){
            let font = i == 0 ? NSFont.boldSystemFont(ofSize:70) : NSFont.monospacedSystemFont(ofSize:45,weight:i == 4 ? .bold : .regular)
            (s as NSString).draw(at:CGPoint(x:105,y:510-i*83),withAttributes:[.font:font,.foregroundColor:NSColor.black])
        }
        image.unlockFocus()
        let file = dir.appendingPathComponent("Sample lunch receipt.png")
        let scan = dir.appendingPathComponent("Scanned receipt.pdf")
        try NSBitmapImageRep(data:image.tiffRepresentation!)!.representation(using:.png,properties:[:])!.write(to:file)
        let doc = PDFDocument()
        doc.insert(PDFPage(image:image)!,at:0)
        guard doc.write(to:scan) else { throw Problem("PDF failed") }
        for u in [file,scan] {
            let text = try Reader.read(u)
            let v = try await Matcher.classify(text,conditions:Cue.starters.map(\.condition))
            print(u.lastPathComponent,text,v)
            guard v.matches.first == Cue.starters.last?.condition else { throw Problem("Receipt test failed") }
        }
    }
}
