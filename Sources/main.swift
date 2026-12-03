// MiniNote: ⌥Spazio apre un campo, scrivi, Invio → la nota va in fondo al file Inbox (Markdown).
// File: defaults write local.mininote inbox "/percorso/Inbox.md"  (predefinito ~/Documents/Inbox.md)
// ⇧Invio = a capo, Esc = annulla. Se la scrittura fallisce la nota finisce in Application Support/MiniNote/pending.md.
import AppKit
import Carbon.HIToolbox

let INBOX = ProcessInfo.processInfo.environment["MININOTE_INBOX"]
    ?? NSString(string: UserDefaults.standard.string(forKey: "inbox") ?? "~/Documents/Inbox.md").expandingTildeInPath
let PENDING = NSString(string: "~/Library/Application Support/MiniNote/pending.md").expandingTildeInPath

// Aggiunge in fondo senza riscrivere il file; mette prima un a capo se manca.
func append(_ note: String, to path: String, create: Bool = false) throws {
    let fm = FileManager.default
    if !fm.fileExists(atPath: path) {
        guard create else { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: path]) }
        try fm.createDirectory(atPath: (path as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        fm.createFile(atPath: path, contents: nil)
    }
    let h = try FileHandle(forUpdating: URL(fileURLWithPath: path))
    defer { try? h.close() }
    let end = try h.seekToEnd()
    var prefix = ""
    if end > 0 {
        try h.seek(toOffset: end - 1)
        if h.readData(ofLength: 1) != Data("\n".utf8) { prefix = "\n" }
        try h.seekToEnd()
    }
    try h.write(contentsOf: Data((prefix + note + "\n").utf8))
}


final class Panel: NSPanel {
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { (NSApp.delegate as? App)?.close() }
}

final class App: NSObject, NSApplicationDelegate, NSTextViewDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    var panel: Panel!
    var text: NSTextView!
    var hotKeyRef: EventHotKeyRef?
    var shortcut = "⌥Spazio"

    func applicationDidFinishLaunching(_ n: Notification) {
        let icon = NSImage(systemSymbolName: "square.and.pencil", accessibilityDescription: "MiniNote")
        icon?.isTemplate = true   // si adatta al colore della barra
        item.button?.image = icon
        buildPanel()
        registerHotKey()
        let menu = NSMenu()
        menu.addItem(withTitle: "Nuova nota (\(shortcut))", action: #selector(open), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Apri Inbox", action: #selector(openInbox), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Esci", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        item.menu = menu
    }

    func buildPanel() {
        panel = Panel(contentRect: NSRect(x: 0, y: 0, width: 560, height: 96),
                      styleMask: [.titled, .fullSizeContentView, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.level = .floating
        panel.hidesOnDeactivate = true
        panel.isReleasedWhenClosed = false
        let scroll = NSTextView.scrollableTextView()
        scroll.frame = panel.contentView!.bounds.insetBy(dx: 12, dy: 12)
        scroll.autoresizingMask = [.width, .height]
        scroll.drawsBackground = false
        text = scroll.documentView as? NSTextView
        text.font = .systemFont(ofSize: 16)
        text.drawsBackground = false
        text.isRichText = false
        text.allowsUndo = true
        text.delegate = self
        panel.contentView?.addSubview(scroll)
    }

    // Prova ⌥Spazio; se è già occupata da un'altra app usa ⌃⌥Spazio.
    func registerHotKey() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, ud in
            guard let ud else { return noErr }
            let app = Unmanaged<App>.fromOpaque(ud).takeUnretainedValue()
            DispatchQueue.main.async { app.open() }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
        let id = EventHotKeyID(signature: OSType(0x4D4E4F54), id: 1) // 'MNOT'
        if RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey), id, GetApplicationEventTarget(), 0, &hotKeyRef) != noErr {
            shortcut = "⌃⌥Spazio"
            if RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey | controlKey), id, GetApplicationEventTarget(), 0, &hotKeyRef) != noErr {
                shortcut = "nessuna scorciatoia libera"
                NSLog("MiniNote: impossibile registrare la scorciatoia")
            }
        }
    }

    @objc func open() {
        if let screen = NSScreen.main {
            let f = screen.visibleFrame
            panel.setFrameOrigin(NSPoint(x: f.midX - panel.frame.width / 2, y: f.maxY - f.height * 0.25))
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        panel.makeFirstResponder(text)
    }

    func close() {
        text.string = ""
        panel.orderOut(nil)
        NSApp.hide(nil)   // ridà il controllo all'app di prima
    }

    func textView(_ tv: NSTextView, doCommandBy sel: Selector) -> Bool {
        if sel == #selector(NSResponder.insertNewline(_:)) {
            if NSApp.currentEvent?.modifierFlags.contains(.shift) == true { tv.insertNewlineIgnoringFieldEditor(nil); return true }
            save(); return true
        }
        if sel == #selector(NSResponder.cancelOperation(_:)) { close(); return true }
        return false
    }

    func save() {
        let note = text.string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !note.isEmpty else { close(); return }
        do {
            try append(note, to: INBOX, create: true)
            close()
        } catch {
            let saved = (try? append(note, to: PENDING, create: true)) != nil
            close()
            let a = NSAlert()
            a.messageText = "Non riesco a scrivere nell'Inbox"
            a.informativeText = "\(error.localizedDescription)\n\n" + (saved ? "La nota è salvata in \(PENDING)." : "Copia la nota: \(note)")
            NSApp.activate(ignoringOtherApps: true); a.runModal()
        }
    }

    @objc func openInbox() { NSWorkspace.shared.open(URL(fileURLWithPath: INBOX)) }
}

// Da terminale: MiniNote.app/Contents/MacOS/MiniNote --aggiungi "testo"
if let i = CommandLine.arguments.firstIndex(of: "--aggiungi") {
    let note = CommandLine.arguments.dropFirst(i + 1).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    guard !note.isEmpty else { exit(1) }
    do { try append(note, to: INBOX, create: true); exit(0) } catch { fputs("Errore: \(error.localizedDescription)\n", stderr); exit(1) }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
