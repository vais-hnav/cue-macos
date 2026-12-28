import AppKit
import WebKit
import FoundationModels
import UniformTypeIdentifiers
import UserNotifications

struct Job {
    var name:String
    var url:URL?
    var text:String?
    var version:String?
    var origin:String
}

@main
@MainActor final class App: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate, UNUserNotificationCenterDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = App()
        app.setActivationPolicy(.regular)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    var window:NSWindow!
    var web:WKWebView!
    var db = Library()
    var watcher = Watcher()
    var queue:[Job] = []
    var current:Job?
    var watchError = ""
    #if UITEST
    let testing = CommandLine.arguments.contains("--ui-test")
    #else
    let testing = false
    #endif
    lazy var file:URL = (testing ? FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString) :
        URL.applicationSupportDirectory.appendingPathComponent("Cue")).appendingPathComponent("library.json")
    var ready:Bool { SystemLanguageModel.default.isAvailable }


    func applicationDidFinishLaunching(_ notification: Notification) {
        if FileManager.default.fileExists(atPath:file.path) {
            do { db = try JSONDecoder().decode(Library.self,from:Data(contentsOf:file)) }
            catch {
                let alert = NSAlert()
                alert.messageText = "Cue couldn’t read its library."
                alert.informativeText = "Your data was left untouched at \(file.path)."
                alert.runModal()
                NSApp.terminate(nil)
                return
            }
        }
        UNUserNotificationCenter.current().delegate = self
        let menu = NSMenu()
        func submenu(_ title:String, _ commands:[(String,String,Selector)]) {
            let item = menu.addItem(withTitle:title,action:nil,keyEquivalent:"")
            let sub = NSMenu(title:title)
            item.submenu = sub
            for (name,key,sel) in commands { sub.addItem(withTitle:name,action:sel,keyEquivalent:key) }
        }
        submenu("Cue",[("Hide Cue","h",#selector(NSApplication.hide(_:))),("Quit Cue","q",#selector(NSApplication.terminate(_:)))])
        submenu("File",[("New Cue","n",#selector(addCue)),("Check File…","o",#selector(chooseFile)),("Close","w",#selector(NSWindow.performClose(_:)))])
        submenu("Edit",[("Undo","z",Selector(("undo:"))),("Redo","Z",Selector(("redo:"))),("Cut","x",#selector(NSText.cut(_:))),("Copy","c",#selector(NSText.copy(_:))),("Paste","v",#selector(NSText.paste(_:))),("Select All","a",#selector(NSText.selectAll(_:)))])
        menu.item(withTitle:"Edit")?.submenu?.addItem(withTitle:"Find in Checks…",action:#selector(findChecks),keyEquivalent:"f")
        NSApp.mainMenu = menu
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.userContentController.add(self,name:"cue")
        web = WKWebView(frame:.zero,configuration:config)
        web.navigationDelegate = self
        let size = NSScreen.main?.visibleFrame.size ?? CGSize(width:1280,height:850)
        window = NSWindow(contentRect:NSRect(x:0,y:0,width:min(1110,size.width-32),height:min(773,size.height-32)),styleMask:[.titled,.resizable,.closable,.miniaturizable,.fullSizeContentView],backing:.buffered,defer:false)
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.title = "Cue"
        window.minSize = NSSize(width:860,height:580)
        window.contentView = web
        window.isReleasedWhenClosed = false
        window.center()
        let url = Bundle.main.url(forResource:"index",withExtension:"html",subdirectory:"Web")!
        web.loadFileURL(url,allowingReadAccessTo:url.deletingLastPathComponent())
        show()
        Timer.scheduledTimer(withTimeInterval:4,repeats:true) { [weak self] _ in
            Task { @MainActor in
                self?.wakeReminders()
                self?.poll()
            }
        }
    }
    func webView(_ webView:WKWebView, decidePolicyFor action:WKNavigationAction,
                 decisionHandler:@escaping (WKNavigationActionPolicy)->Void) {
        let home = Bundle.main.url(forResource:"index",withExtension:"html",subdirectory:"Web")
        decisionHandler(action.request.url == home && action.targetFrame?.isMainFrame == true ? .allow : .cancel)
    }
    func show() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
    }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool { show(); return true }
    @objc func addCue() { show(); send("edit") }
    @objc func findChecks() { show(); send("find") }
    @objc func chooseFile() {
        show()
        let panel = NSOpenPanel()
        panel.allowedContentTypes = Reader.types.compactMap { UTType(filenameExtension:$0) }
        panel.allowsMultipleSelection = true
        panel.beginSheetModal(for:window) { [weak self] answer in
            guard let self,answer == .OK else { return }
            for url in panel.urls { self.enqueue(Job(name:url.lastPathComponent,url:url,origin:"File")) }
        }
    }
    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.prompt = "Watch folder"
        panel.message = "Only new or changed files are checked. Subfolders are excluded."
        panel.beginSheetModal(for:window) { [weak self] answer in
            guard let self, answer == .OK, let url = panel.url else { return }
            do {
                let baseline = try Watcher.snapshot(url.path)
                self.stop()
                self.db.folder = url.path
                self.db.seen = baseline
                self.save()
                self.send("toast","Watching \(url.lastPathComponent) for new files")
            } catch { self.send("toast","Can’t read that folder. Try another location.") }
        }
    }
    func stop() {
        db.folder = nil
        db.seen = [:]
        watchError = ""
        watcher = Watcher()
        queue.removeAll { $0.version != nil }
    }
    func poll() {
        guard let folder = db.folder,ready,db.cues.contains(where:{$0.enabled}) else { return }
        let previous = watchError
        do {
            let count = db.seen.count
            let jobs = try watcher.poll(folder,seen:&db.seen)
            watchError = ""
            if count != db.seen.count { save() }
            for (name,version) in jobs {
                let url = URL(fileURLWithPath:folder).appendingPathComponent(name)
                enqueue(Job(name:name,url:url,version:version,origin:"Folder"))
            }
        } catch { watchError = "Folder unavailable" }
        if previous != watchError { sync() }
    }
    func save() {
        do { try db.save(to:file) } catch { send("toast","Couldn’t save changes. Check disk space and permissions.") }
        sync()
    }
    func send(_ event:String, _ value:Any = "") {
        web.callAsyncJavaScript("window.receive(event, value)",arguments:["event":event,"value":value],in:nil,in:.page,completionHandler:nil)
    }
    func sync() {
        var data = db
        data.seen = [:]
        let payload = try! JSONSerialization.jsonObject(with:JSONEncoder().encode(data))
        let count = db.checks.filter(\.isOpen).count
        NSApp.dockTile.badgeLabel = count == 0 ? nil : String(count)
        send("state",["db":payload,"ready":ready,"watchError":watchError,"working":current?.name ?? "","queued":queue.count] as [String:Any])
    }
    func enqueue(_ job:Job) {
        guard ready, db.cues.contains(where:{$0.enabled}) else {
            send("toast",ready ? "Turn on a cue before checking a document." : "Apple Intelligence isn’t available. Check System Settings.")
            return
        }
        if job.version != nil { queue.append(job) } else { queue.insert(job,at:0) }
        advance()
    }
    func advance() {
        guard current == nil,!queue.isEmpty else { sync(); return }
        let job = queue.removeFirst()
        current = job
        sync()
        Task {
            let result = await check(job)
            current = nil
            let watched = job.version != nil
            if let version = job.version {
                guard watcher.pending.remove(version) != nil, db.folder == job.url?.deletingLastPathComponent().path else { advance(); return }
                db.seen[job.name] = version
            }
            db.record(result)
            save()
            if !watched { send("result",result.id) }
            else if result.cue != nil {
                send("toast","New reminder in your inbox")
                if db.alerts { notify(result) }
            }
            advance()
        }
    }
    func check(_ job:Job) async -> Check {
        var record = Check(name:job.name,origin:job.origin)
        let cues = db.cues.filter(\.enabled)
        do {
            guard !cues.isEmpty else { throw Problem("No active cues.") }
            let raw = try await Task.detached(priority:.userInitiated) {
                if let url = job.url { return try Reader.read(url) }
                return job.text ?? ""
            }.value
            let text = String(raw.trimmingCharacters(in:.whitespacesAndNewlines).prefix(4500))
            guard !text.isEmpty else { throw Problem("No readable text found.") }
            let verdict = try await Matcher.classify(text,conditions:cues.map(\.condition))
            if let cue = cues.first(where:{verdict.matches.contains($0.condition)}),db.cues.contains(cue) {
                record.cue = cue
                record.path = job.url?.path
                record.excerpt = String(text.prefix(650)) + (text.count > 650 ? "…" : "")
            }
        } catch let e as Problem { record.error = e.localizedDescription }
        catch LanguageModelSession.GenerationError.unsupportedLanguageOrLocale {
            record.error = "Apple Intelligence couldn’t identify a supported language. Try a longer English excerpt."
        }
        catch { record.error = "Unable to check this document. Try a shorter excerpt or check Apple Intelligence in System Settings." }
        return record
    }

    func wakeReminders() {
        let due = db.wakeDue(at:Date().timeIntervalSince1970)
        guard let first = due.first else { return }
        save()
        send("toast",due.count == 1 ? "A reminder is back in your inbox" : "\(due.count) reminders are back in your inbox")
        if db.alerts { notify(first, returning:true) }
    }
    func notify(_ item:Check, returning:Bool = false) {
        let content = UNMutableNotificationContent()
        content.title = returning ? "Snooze ended" : "Cue found a match"
        content.body = "Open your inbox to review the reminder."
        content.sound = .default
        UNUserNotificationCenter.current().add(.init(identifier:item.id,content:content,trigger:nil))
    }
    nonisolated func userNotificationCenter(_ center:UNUserNotificationCenter, didReceive response:UNNotificationResponse) async {
        await MainActor.run { self.show(); self.send("inbox") }
    }
    nonisolated func userNotificationCenter(_ center:UNUserNotificationCenter,willPresent notification:UNNotification) async -> UNNotificationPresentationOptions { [.banner,.sound] }

    func userContentController(_ userContentController:WKUserContentController,didReceive message:WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let args = message.body as? [String:String],let action = args["action"] else { return }
        let id = args["id"] ?? ""
        let index = db.cues.firstIndex { $0.id == id }
        let check = db.checks.firstIndex { $0.id == id }
        switch action {
        case "init":
            wakeReminders()
            sync()
            if testing { runUITest() }
        case "refresh": sync()
        case "file": chooseFile()
        case "folder": chooseFolder()
        case "stop": stop();save()
        case "text":
            guard let text = args["text"] else { return }
            let sample = args["sample"] == "yes"
            enqueue(Job(name:sample ? "Sample boarding pass" : "Pasted text",text:text,origin:sample ? "Sample" : "Text"))
        case "toggle":
            if let index { db.cues[index].enabled.toggle();save() }
        case "delete":
            db.cues.removeAll { $0.id == id }; save()
        case "save":
            guard let condition = args["condition"]?.trimmingCharacters(in:.whitespacesAndNewlines),
                  let reminder = args["reminder"]?.trimmingCharacters(in:.whitespacesAndNewlines),
                  let icon = args["icon"], !condition.isEmpty,!reminder.isEmpty,condition.count <= 120, reminder.count <= 180 else { return }
            if condition.lowercased() == "other" || db.cues.contains(where:{ $0.id != id && $0.condition.lowercased() == condition.lowercased() }) {
                send("toast","Choose a distinct event for this cue.");return
            }
            var cue = Cue(condition:condition,reminder:reminder,icon:icon)
            if let index {
                cue.id = id
                cue.enabled = db.cues[index].enabled
                db.cues[index] = cue
            } else if db.cues.count < 12 { db.cues.insert(cue,at:0) }
            else { send("toast","Cue supports up to 12 events. Remove one to add another.");return }
            save();send("saved")
        case "done":
            if let check, db.checks[check].cue != nil { db.checks[check].toggleDone();save() }
        case "snooze":
            guard let check, db.checks[check].cue != nil, !db.checks[check].done else { return }
            let now = Date()
            let until: Date?
            switch args["until"] {
            case "hour": until = now.addingTimeInterval(3600)
            case "tomorrow":
                let calendar = Calendar.current
                guard let tomorrow = calendar.date(byAdding:.day,value:1,to:now),
                      let morning = calendar.date(bySettingHour:9,minute:0,second:0,of:tomorrow) else { return }
                until = morning
            case "now": until = nil
            default: return
            }
            db.checks[check].snoozedUntil = until?.timeIntervalSince1970
            save()
            send("toast",until.map { "Snoozed until \($0.formatted(date:.abbreviated,time:.shortened))" } ?? "Moved back to Open")
        case "forget":
            db.checks.removeAll { $0.id == id }; save()
        case "clear":
            db.checks.removeAll { $0.done || $0.cue == nil };save()
        case "reveal":
            if let check,let path = db.checks[check].path, FileManager.default.fileExists(atPath:path) {
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath:path)])
            } else { send("toast","The original file has moved or was removed.") }
        case "alerts":
            if db.alerts { db.alerts = false;save() }
            else {
                Task {
                    db.alerts = (try? await UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound])) == true
                    if !db.alerts { send("toast","Allow Cue in System Settings → Notifications.") }
                    save()
                }
            }
        default:break
        }
    }
    #if !UITEST
    func runUITest() {}
    #endif
}
