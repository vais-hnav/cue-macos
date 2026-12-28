import Foundation
import PDFKit
import Vision
import ImageIO

struct Problem: LocalizedError {
    var errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

enum Reader {
    static let types = ["png","jpeg","jpg","heic","webp","tiff","pdf","txt","md"]
    static func read(_ url: URL) throws -> String {
        let facts = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey, .isSymbolicLinkKey])
        guard facts.isSymbolicLink != true, facts.isRegularFile == true, types.contains(url.pathExtension.lowercased()) else {
            throw Problem("Choose a supported image, PDF or text file.")
        }
        guard let n = facts.fileSize, n <= 24 * 1024 * 1024 else { throw Problem("File exceeds 24 MB.") }
        switch url.pathExtension.lowercased() {
        case "txt","md": return try String(contentsOf: url, encoding: .utf8)
        case "pdf":
            guard let doc = PDFDocument(url: url), !doc.isLocked else { throw Problem("Unreadable or locked PDF.") }
            var parts = [String]()
            for i in 0..<min(doc.pageCount, 5) {
                guard let page = doc.page(at: i) else { continue }
                var text = page.string?.trimmingCharacters(in:.whitespacesAndNewlines) ?? ""
                if text.count < 20 {
                    let picture = page.thumbnail(of: CGSize(width:1500,height:1800),for:.mediaBox)
                    if let image = picture.cgImage(forProposedRect: nil,context:nil,hints:nil) {
                        text += "\n" + (try ocr(image))
                    }
                }
                parts.append(text)
                if parts.joined().count > 5500 { break }
            }
            return parts.joined(separator:"\n")
        default:
            let opts: [CFString:Any] = [kCGImageSourceCreateThumbnailFromImageAlways:true,
                kCGImageSourceThumbnailMaxPixelSize:3000,kCGImageSourceCreateThumbnailWithTransform:true]
            guard let source = CGImageSourceCreateWithURL(url as CFURL,nil),
                  let image = CGImageSourceCreateThumbnailAtIndex(source,0,opts as CFDictionary) else {
                throw Problem("Couldn’t open this image.")
            }
            return try ocr(image)
        }
    }

    static func ocr(_ image: CGImage) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["en-US", "de-DE"]
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator:"\n")
    }
}
