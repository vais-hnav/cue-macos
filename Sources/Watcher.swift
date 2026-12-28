import Foundation
import CryptoKit

// Two matching snapshots keep partially written files out of the queue.
struct Watcher {
    var last: [String:String] = [:]
    var pending: Set<String> = []
    static func snapshot(_ path:String) throws -> [String:String] {
        let keys: Set<URLResourceKey> = [.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey,.contentModificationDateKey,.creationDateKey]
        let urls = try FileManager.default.contentsOfDirectory(at:URL(fileURLWithPath:path),includingPropertiesForKeys:Array(keys),options:.skipsHiddenFiles)
        var files = [String:String]()
        for url in urls where Reader.types.contains(url.pathExtension.lowercased()) {
            guard let m = try? url.resourceValues(forKeys:keys), m.isRegularFile == true, m.isSymbolicLink != true else { continue }
            let fingerprint = "\(url.lastPathComponent)|\(m.fileSize ?? 0)|\(m.contentModificationDate?.timeIntervalSince1970 ?? 0)|\(m.creationDate?.timeIntervalSince1970 ?? 0)"
            files[url.lastPathComponent] = Data(SHA256.hash(data:Data(fingerprint.utf8))).base64EncodedString()
        }
        return files
    }
    mutating func poll(_ path:String, seen: inout [String:String]) throws -> [(String,String)] {
        let now = try Self.snapshot(path)
        seen = seen.filter { now[$0.key] != nil }
        var fresh = [(String,String)]()
        for (name,version) in now.sorted(by:{$0.key < $1.key}) where last[name] == version && seen[name] != version {
            if pending.count >= 20 { break }
            if pending.insert(version).inserted { fresh.append((name,version)) }
        }
        last = now
        return fresh
    }
}
