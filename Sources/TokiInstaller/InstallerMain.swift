import AppKit
import SwiftUI

@main
struct TokiInstallerMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = InstallerAppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
    }
}

final class InstallerAppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        installMainMenu()

        let model = InstallerModel()
        let hosting = NSHostingView(rootView: InstallerView(model: model))
        hosting.frame = NSRect(x: 0, y: 0, width: 520, height: 520)
        hosting.autoresizingMask = [.width, .height]

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 520),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Install toki"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.backgroundColor = NSColor(calibratedRed: 0.10, green: 0.18, blue: 0.13, alpha: 1)
        window.contentView = hosting
        window.contentMinSize = NSSize(width: 520, height: 520)
        window.contentMaxSize = NSSize(width: 520, height: 520)
        window.delegate = self
        window.collectionBehavior.remove(.fullScreenPrimary)

        // No resize, no zoom, no minimize — the installer is a fixed panel.
        window.standardWindowButton(.zoomButton)?.isEnabled = false
        window.standardWindowButton(.zoomButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true

        window.setContentSize(NSSize(width: 520, height: 520))
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.window = window
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationWillTerminate(_ notification: Notification) {
        // The model lives for the lifetime of the window; its temp drag copy is
        // cleaned up by deinit. Give the app one last chance to tidy up.
    }

    func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
        NSSize(width: 520, height: 520)
    }

    private func installMainMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)

        let appMenu = NSMenu()
        let quitItem = NSMenuItem(
            title: "Quit Install toki",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenu.addItem(quitItem)
        appMenuItem.submenu = appMenu
        NSApp.mainMenu = mainMenu
    }
}
