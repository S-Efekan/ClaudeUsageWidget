import AppKit
import WidgetKit

/// Background helper with no window: the widget is sandboxed and cannot read ~/.claude,
/// so this app reads the transcripts, saves a summary for the widget and asks it to redraw.
/// Run with --once to scan a single time and quit.
final class Updater: NSObject, NSApplicationDelegate {
    private let scanner = UsageScanner()
    private let queue = DispatchQueue(label: "usage.scan", qos: .utility)
    private var timer: Timer?
    private var running = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        if CommandLine.arguments.contains("--once") {
            update { NSApp.terminate(nil) }
            return
        }
        update()
        // WidgetKit limits how often a widget may be reloaded, so every 15 minutes is enough.
        timer = Timer.scheduledTimer(withTimeInterval: 15 * 60, repeats: true) { [weak self] _ in self?.update() }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in self?.update() }
    }

    private func update(then done: (() -> Void)? = nil) {
        guard !running else { return }
        running = true
        queue.async { [scanner] in
            let stats = UsageStats.make(from: scanner.scan())
            do {
                try SnapshotStore.save(stats)
                WidgetCenter.shared.reloadAllTimelines()
            } catch {
                NSLog("ClaudeUsage: could not save snapshot: \(error)")
            }
            DispatchQueue.main.async {
                self.running = false
                done?()
            }
        }
    }
}

let app = NSApplication.shared
let updater = Updater()
app.delegate = updater
app.setActivationPolicy(.prohibited)
app.run()
