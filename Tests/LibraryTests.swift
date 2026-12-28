import Foundation

@main struct LibraryTests {
    static func main() throws {
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:temp) }
        let file = temp.appendingPathComponent("library.json")
        var db = Library()
        db.record(Check(name:"Ticket",origin:"Text",cue:db.cues[0]))
        db.record(Check(name:"Parcel",origin:"Text",cue:db.cues[1],snoozedUntil:300))
        for i in 0..<205 { db.record(Check(name:"Unmatched-\(i)",origin:"Text")) }
        try db.save(to:file)
        db = try JSONDecoder().decode(Library.self,from:Data(contentsOf:file))
        precondition(db.checks.count == 202)
        precondition(db.checks.filter(\.isOpen).count == 1)
        precondition(db.wakeDue(at:299).isEmpty)
        precondition(db.wakeDue(at:300).first?.name == "Parcel")
        precondition(db.wakeDue(at:301).isEmpty)
        precondition(db.checks.filter(\.isOpen).count == 2)
        db.checks[200].toggleDone()
        precondition(db.checks.filter(\.isOpen).count == 1)
        print("Passed retention, persistence, snooze, wake and completion")
    }
}
