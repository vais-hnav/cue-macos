import Foundation

struct Cue: Codable, Equatable {
    var id = UUID().uuidString
    var condition: String
    var reminder: String
    var icon: String
    var enabled = true
    static let starters = [
        Cue(condition:"A confirmed flight booking",reminder:"Arrange a ride to the airport",icon:"plane"),
        Cue(condition:"A package is ready for pickup",reminder:"Bring my ID and pickup code",icon:"box"),
        Cue(condition:"An invitation to a job interview",reminder:"Prepare three questions for the team",icon:"case"),
        Cue(condition:"A receipt for a meal",reminder:"Submit the receipt for reimbursement",icon:"receipt")
    ]
}

struct Check: Codable {
    var id = UUID().uuidString
    var time = Date().timeIntervalSince1970
    var name: String
    var path: String?
    var origin: String
    var cue: Cue?
    var excerpt: String?
    var error: String?
    var done = false
    // Older libraries omit this field. A snoozed check stays protected from history cleanup.
    var snoozedUntil: TimeInterval?
    var isOpen: Bool { cue != nil && !done && snoozedUntil == nil }

    mutating func toggleDone() {
        done.toggle()
        snoozedUntil = nil
    }
}

struct Library: Codable {
    var cues = Cue.starters
    var checks: [Check] = []
    var folder: String?
    var alerts = false
    var seen: [String:String] = [:]
    mutating func wakeDue(at now: TimeInterval) -> [Check] {
        var due: [Check] = []
        for i in checks.indices {
            guard let deadline = checks[i].snoozedUntil, deadline <= now else { continue }
            checks[i].snoozedUntil = nil
            if checks[i].isOpen { due.append(checks[i]) }
        }
        return due
    }
    mutating func record(_ item: Check) {
        checks.insert(item, at:0)
        var inactive = 0
        checks = checks.filter { c in
            if c.cue != nil && !c.done { return true }
            inactive += 1
            return inactive <= 200
        }
    }
    func save(to file:URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at:file.deletingLastPathComponent(),withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        try JSONEncoder().encode(self).write(to:file,options:.atomic)
        try fm.setAttributes([.posixPermissions:0o600],ofItemAtPath:file.path)
    }
}
