import AppKit
import WebKit

extension App {
    func runUITest() {
        Task {
            do {
                func sleep(_ ms:Int) async throws {try await Task.sleep(for:.milliseconds(ms))}
                @MainActor func js(_ script:String) async throws {
                    _ = try await web.evaluateJavaScript(script+";void 0")
                }
                @MainActor func shot(_ name:String) async throws {
                    try await sleep(450)
                    let config = WKSnapshotConfiguration()
                    config.snapshotWidth = NSNumber(value:web.frame.width / (window.backingScaleFactor))
                    let img = try await web.takeSnapshot(configuration:config)
                    let png = NSBitmapImageRep(data:img.tiffRepresentation!)!.representation(using:.png,properties:[:])!
                    try png.write(to:URL(fileURLWithPath:CommandLine.arguments[2]).appendingPathComponent(name+".png"))
                }
                if CommandLine.arguments.contains("--reminders") {
                    window.setContentSize(NSSize(width:860,height:580))
                    db.record(Check(name:"Document.pdf",origin:"File",error:"No text"))
                    db.record(Check(name:"Flight.pdf",origin:"File",cue:db.cues[0],excerpt:"Booking in Lisbon"))
                    sync()
                    try await sleep(250)
                    findChecks()
                    try await sleep(200)
                    try await js("""
                    if(document.activeElement.id!=='search') throw Error('Find did not focus Activity')
                    $('#search').value='lisBON airport'
                    $('#search').dispatchEvent(new Event('input'))
                    if(document.querySelectorAll('.row').length!==1) throw Error('Search failed')
                    $('.item').click()
                    """)
                    try await shot("Detail")
                    try await js("$('#modal [data-a=tomorrow]').click()")
                    try await sleep(250)
                    db = try JSONDecoder().decode(Library.self,from:Data(contentsOf:file))
                    guard let end = db.checks.first?.snoozedUntil,
                          Calendar.current.isDateInTomorrow(Date(timeIntervalSince1970:end)),
                          Calendar.current.component(.hour,from:Date(timeIntervalSince1970:end)) == 9,
                          NSApp.dockTile.badgeLabel == nil else { throw Problem("Snooze failed") }
                    try await js("""
                    $('[data-id=Errors]').click()
                    if($('.row')) throw Error('Filter ignored query')
                    $('[data-a=resetSearch]').click()
                    if(!$('.row').textContent.includes('Document.pdf')) throw Error('Error filter failed')
                    go('inbox')
                    if($('.row')) throw Error('Snoozed reminder visible in Open')
                    $('[data-id=Snoozed]').click()
                    """)
                    try await shot("Snoozed")
                    try await js("$('.item').click();$('#modal [data-a=now]').click()")
                    try await sleep(250)
                    guard db.checks.first?.isOpen == true, NSApp.dockTile.badgeLabel == "1" else { throw Problem("Early return failed") }
                    try await js("go('inbox');$('.item').click();$('#modal [data-a=hour]').click();post('clear')")
                    try await sleep(250)
                    guard db.checks.count == 1, db.checks[0].snoozedUntil != nil else { throw Problem("Clear removed snoozed item") }
                    db.checks[0].snoozedUntil = 1
                    wakeReminders()
                    guard db.checks[0].isOpen, db.wakeDue(at:end).isEmpty else { throw Problem("Wake failed") }
                    print("Find, filters, snooze, persistence, badge, cleanup, early return and wake passed")
                    exit(0)
                }
                try await shot("Home")
                try await js("document.querySelector('[data-a=sample]').click()")
                try await sleep(300)
                for _ in 0..<80 where db.checks.isEmpty { try await sleep(250) }
                try await shot("Result")
                guard db.checks.first?.cue?.icon == "plane" else {throw Problem("Sample did not match.")}
                try await js("document.querySelector('#modal [data-a=done]').click()")
                try await sleep(300)
                guard db.checks.first?.done == true else {throw Problem("Mark done failed.")}
                try await js("edit();document.querySelector('#condition').value='A hotel reservation is confirmed';document.querySelector('#reminder').value='Request a quiet room';document.querySelector('#edit').requestSubmit()")
                try await sleep(350)
                guard db.cues.count == 5 else {throw Problem("Creation failed")}
                try await js("document.querySelector('[data-a=toggle]').click()")
                try await sleep(300)
                guard !db.cues[0].enabled else {throw Problem("Toggle failed")}
                window.setContentSize(NSSize(width:866,height:620))
                try await shot("Small")
                let temp = file.deletingLastPathComponent().appendingPathComponent("watch")
                try FileManager.default.createDirectory(at:temp,withIntermediateDirectories:true)
                db.folder = temp.path
                try "Your parcel can now be collected from the parcel shop. Please bring the pickup code.".write(to:temp.appendingPathComponent("collection.txt"),atomically:true,encoding:.utf8)
                poll();poll()
                for _ in 0..<80 where db.checks.count < 2 { try await sleep(250) }
                poll()
                guard db.checks.first?.cue?.icon == "box",current == nil,db.checks.count == 2 else {throw Problem("Folder test failed")}
                try await js("go('inbox')")
                try await shot("Inbox")
                let saved = try JSONDecoder().decode(Library.self,from:Data(contentsOf:file))
                guard saved.checks.count == 2, saved.cues.count == 5 else { throw Problem("Storage failed") }
                print("UI, sample inference, mark done, create, toggle, folder watch, deduplication and persistence passed")
                exit(0)
            } catch { print(error); exit(1) }
        }
    }
}
