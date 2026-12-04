import AppKit
import SwiftUI
import Combine
import QuartzCore

extension Notification.Name {
    static let tokiOpenSettings = Notification.Name("tokiOpenSettings")
    static let tokiOpenAbout = Notification.Name("tokiOpenAbout")
    static let tokiResetPosition = Notification.Name("tokiResetPosition")
    static let tokiResetSize = Notification.Name("tokiResetSize")
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private let model = TokiModel()
    private var panel: TokiPanel!
    private var statusItem: NSStatusItem!
    private var cancellables = Set<AnyCancellable>()
    private var settingsWindow: NSWindow?
    private var aboutWindow: NSWindow?
    private var isAnimatingWindow = false
    private var suppressFrameSaving = false

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        setupPanel()
        setupStatusItem()
        bindModel()
        observeNotifications()

        showPanel(animated: true)
        updateStatusItem()
    }

    func applicationWillTerminate(_ notification: Notification) {
        savePosition()
        saveSize()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Panel

    private func setupPanel() {
        let initialSize = sizeForPresentation(model.presentation)
        let panel = TokiPanel(
            contentRect: NSRect(origin: .zero, size: initialSize),
            styleMask: [.borderless, .nonactivatingPanel, .resizable],
            backing: .buffered,
            defer: false
        )

        panel.isFloatingPanel = true
        panel.level = .floating
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.animationBehavior = .none
        panel.delegate = self
        panel.title = "toki"
        panel.isMovable = true
        panel.acceptsMouseMovedEvents = true
        panel.becomesKeyOnlyIfNeeded = true

        let host = TokiHostingView(rootView: WidgetView(model: model))
        host.frame = NSRect(origin: .zero, size: initialSize)
        host.autoresizingMask = [.width, .height]
        host.wantsLayer = true
        host.layer?.backgroundColor = NSColor.clear.cgColor
        panel.contentView = host

        self.panel = panel
        updateAspectLimits()
        restoreFrame()
    }

    private func sizeForPresentation(_ presentation: WidgetPresentation) -> CGSize {
        let key = presentation == .full ? "fullWidth" : "miniWidth"
        let fallback = WidgetMetrics.defaultWidth(for: presentation)
        let raw = UserDefaults.standard.object(forKey: key) as? Double ?? Double(fallback)
        let range = WidgetMetrics.widthRange(for: presentation)
        let width = min(max(CGFloat(raw), range.lowerBound), range.upperBound)
        return WidgetMetrics.size(width: width, for: presentation)
    }

    private func updateAspectLimits() {
        guard let panel else { return }

        let base = WidgetMetrics.base(for: model.presentation)
        let range = WidgetMetrics.widthRange(for: model.presentation)
        panel.styleMask.insert(.resizable)
        panel.contentAspectRatio = base
        panel.minSize = WidgetMetrics.size(width: range.lowerBound, for: model.presentation)
        panel.maxSize = WidgetMetrics.size(width: range.upperBound, for: model.presentation)
    }

    private func relaxWindowConstraints() {
        guard let panel else { return }
        panel.contentAspectRatio = .zero
        panel.minSize = NSSize(width: 1, height: 1)
        panel.maxSize = NSSize(width: 5000, height: 5000)
    }

    private func showPanel(animated: Bool) {
        guard let panel else { return }

        if animated {
            panel.alphaValue = 0
            panel.orderFrontRegardless()

            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.35
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 1
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
                self?.updateDimming(animated: true)
            }
        } else {
            panel.orderFrontRegardless()
            updateDimming(animated: false)
        }
    }

    private func updateDimming(animated: Bool) {
        guard let panel, !isAnimatingWindow else { return }

        let target = targetAlpha()
        guard abs(panel.alphaValue - target) > 0.001 else { return }

        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = target
            }
        } else {
            panel.alphaValue = target
        }
    }

    private func targetAlpha() -> CGFloat {
        guard let panel else { return 1 }

        let idleAlpha = CGFloat(model.idleOpacity)
        let compactAlpha = CGFloat(model.compactIdleOpacity)
        let compact = model.presentation == .mini || panel.frame.width <= 260

        if compact {
            if model.isHovered || model.isSettingsOpen || model.celebration != nil {
                return 1.0
            }
            return compactAlpha
        }

        return model.shouldDim ? idleAlpha : 1.0
    }

    private func animatePanel(to frame: NSRect, completion: (() -> Void)? = nil) {
        guard let panel else { return }

        relaxWindowConstraints()
        isAnimatingWindow = true
        suppressFrameSaving = true

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.26
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(frame, display: true)
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.isAnimatingWindow = false
                self.suppressFrameSaving = false
                self.updateAspectLimits()
                completion?()
                self.updateDimming(animated: true)
            }
        }
    }

    // MARK: - Bindings

    private func bindModel() {
        model.$shouldDim
            .removeDuplicates()
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateDimming(animated: true)
            }
            .store(in: &cancellables)

        model.$isHovered
            .removeDuplicates()
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateDimming(animated: true)
            }
            .store(in: &cancellables)

        model.$isSettingsOpen
            .removeDuplicates()
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateDimming(animated: true)
            }
            .store(in: &cancellables)

        model.$idleOpacity
            .removeDuplicates()
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateDimming(animated: true)
            }
            .store(in: &cancellables)

        model.$compactIdleOpacity
            .removeDuplicates()
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateDimming(animated: true)
            }
            .store(in: &cancellables)

        model.$remaining
            .map { Int(ceil($0)) }
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateStatusItem()
            }
            .store(in: &cancellables)

        model.$isRunning
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateStatusItem()
            }
            .store(in: &cancellables)

        model.$mode
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.updateStatusItem()
            }
            .store(in: &cancellables)

        model.$presentation
            .removeDuplicates()
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.applyPresentation(animated: true)
            }
            .store(in: &cancellables)
    }

    private func applyPresentation(animated: Bool) {
        guard let panel else { return }

        let newSize = sizeForPresentation(model.presentation)
        let center = NSPoint(x: panel.frame.midX, y: panel.frame.midY)
        var frame = NSRect(
            x: center.x - newSize.width / 2,
            y: center.y - newSize.height / 2,
            width: newSize.width,
            height: newSize.height
        )
        frame = clampedFrame(frame, on: panel.screen ?? NSScreen.main)

        if animated {
            animatePanel(to: frame) { [weak self] in
                self?.saveSize()
                self?.savePosition()
            }
        } else {
            panel.setFrame(frame, display: true)
            updateAspectLimits()
            saveSize()
            savePosition()
        }
    }

    // MARK: - Notifications

    private func observeNotifications() {
        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(handleOpenSettingsNotification(_:)),
            name: .tokiOpenSettings,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleOpenAboutNotification(_:)),
            name: .tokiOpenAbout,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleResetPositionNotification(_:)),
            name: .tokiResetPosition,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleResetSizeNotification(_:)),
            name: .tokiResetSize,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(screenParametersChanged(_:)),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    @objc private func handleOpenSettingsNotification(_ notification: Notification) {
        openSettings()
    }

    @objc private func handleOpenAboutNotification(_ notification: Notification) {
        openAbout()
    }

    @objc private func handleResetPositionNotification(_ notification: Notification) {
        resetPosition()
    }

    @objc private func handleResetSizeNotification(_ notification: Notification) {
        resetSize()
    }

    // MARK: - Settings window

    private func openSettings() {
        if settingsWindow == nil {
            let hosting = NSHostingController(rootView: SettingsView(model: model))
            let window = NSWindow(contentViewController: hosting)
            window.title = "toki settings"
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isMovableByWindowBackground = true
            window.isReleasedWhenClosed = false
            window.backgroundColor = .windowBackgroundColor
            window.level = .normal
            window.delegate = self
            window.standardWindowButton(.miniaturizeButton)?.isHidden = true
            window.standardWindowButton(.zoomButton)?.isHidden = true
            window.setContentSize(NSSize(width: 420, height: 700))
            window.center()
            settingsWindow = window
        }

        NSApp.activate(ignoringOtherApps: true)
        model.setSettingsOpen(true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    private func openAbout() {
        if aboutWindow == nil {
            let hosting = NSHostingController(rootView: AboutView())
            let window = NSWindow(contentViewController: hosting)
            window.title = "About toki"
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isMovableByWindowBackground = true
            window.isReleasedWhenClosed = false
            window.backgroundColor = .windowBackgroundColor
            window.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
            window.delegate = self
            window.standardWindowButton(.miniaturizeButton)?.isHidden = true
            window.standardWindowButton(.zoomButton)?.isHidden = true
            window.setContentSize(NSSize(width: 380, height: 440))
            window.center()
            aboutWindow = window
        }

        NSApp.activate(ignoringOtherApps: true)
        aboutWindow?.makeKeyAndOrderFront(nil)
    }

    // MARK: - Actions

    private func resetPosition() {
        guard let panel else { return }

        let frame = defaultFrame(size: panel.frame.size, on: panel.screen ?? NSScreen.main)
        animatePanel(to: frame) { [weak self] in
            self?.savePosition()
        }
    }

    private func resetSize() {
        guard let panel else { return }
        let defaultWidth = WidgetMetrics.defaultWidth(for: model.presentation)
        let newSize = WidgetMetrics.size(width: defaultWidth, for: model.presentation)

        var frame = NSRect(
            x: panel.frame.midX - newSize.width / 2,
            y: panel.frame.midY - newSize.height / 2,
            width: newSize.width,
            height: newSize.height
        )
        frame = clampedFrame(frame, on: panel.screen ?? NSScreen.main)

        animatePanel(to: frame) { [weak self] in
            self?.saveSize()
            self?.savePosition()
        }
    }

    private func toggleWidgetVisibility() {
        guard let panel else { return }

        if panel.isVisible {
            model.isHovered = false
            panel.orderOut(nil)
        } else {
            panel.orderFrontRegardless()
            updateDimming(animated: false)
        }
    }

    // MARK: - Screen / position

    @objc private func screenParametersChanged(_ notification: Notification) {
        guard let panel else { return }

        if !isMostlyOnScreen(panel.frame) {
            moveToDefaultPosition()
        }
    }

    private func restoreFrame() {
        guard let panel else { return }

        let defaults = UserDefaults.standard
        let initialSize = panel.frame.size

        if let x = defaults.object(forKey: "widgetX") as? Double,
           let y = defaults.object(forKey: "widgetY") as? Double {
            var frame = NSRect(x: x, y: y, width: initialSize.width, height: initialSize.height)
            if isMostlyOnScreen(frame) {
                frame = clampedFrame(frame, on: screenContaining(frame) ?? NSScreen.main)
                panel.setFrameOrigin(frame.origin)
                return
            }
        }

        let frame = defaultFrame(size: initialSize, on: NSScreen.main)
        panel.setFrameOrigin(frame.origin)
        savePosition()
    }

    private func moveToDefaultPosition() {
        guard let panel else { return }
        let frame = defaultFrame(size: panel.frame.size, on: panel.screen ?? NSScreen.main)
        panel.setFrameOrigin(frame.origin)
        savePosition()
    }

    private func defaultFrame(size: CGSize, on screen: NSScreen?) -> NSRect {
        let visible = (screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let margin: CGFloat = 24
        return NSRect(
            x: visible.maxX - size.width - margin,
            y: visible.maxY - size.height - margin,
            width: size.width,
            height: size.height
        )
    }

    private func clampedFrame(_ frame: NSRect, on screen: NSScreen?) -> NSRect {
        guard let visible = (screen ?? NSScreen.main)?.visibleFrame else { return frame }
        var result = frame
        let maxX = max(visible.minX, visible.maxX - result.width)
        let maxY = max(visible.minY, visible.maxY - result.height)
        result.origin.x = min(max(result.minX, visible.minX), maxX)
        result.origin.y = min(max(result.minY, visible.minY), maxY)
        return result
    }

    private func isMostlyOnScreen(_ frame: NSRect) -> Bool {
        NSScreen.screens.contains { screen in
            let intersection = screen.visibleFrame.intersection(frame)
            return !intersection.isNull && intersection.width > 40 && intersection.height > 40
        }
    }

    private func screenContaining(_ frame: NSRect) -> NSScreen? {
        NSScreen.screens.first { $0.visibleFrame.intersects(frame) }
    }

    private func savePosition() {
        guard let panel else { return }
        let defaults = UserDefaults.standard
        defaults.set(panel.frame.origin.x, forKey: "widgetX")
        defaults.set(panel.frame.origin.y, forKey: "widgetY")
    }

    private func saveSize() {
        guard let panel else { return }
        let key = model.presentation == .full ? "fullWidth" : "miniWidth"
        UserDefaults.standard.set(panel.frame.width, forKey: key)
    }

    func windowDidMove(_ notification: Notification) {
        guard (notification.object as? NSWindow) === panel else { return }
        guard !isAnimatingWindow, !suppressFrameSaving else { return }
        savePosition()
    }

    func windowDidResize(_ notification: Notification) {
        guard (notification.object as? NSWindow) === panel else { return }
        guard !isAnimatingWindow, !suppressFrameSaving else { return }
        saveSize()
        savePosition()
        updateDimming(animated: true)
    }

    func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
        guard sender === panel, !isAnimatingWindow else { return frameSize }

        let base = WidgetMetrics.base(for: model.presentation)
        let range = WidgetMetrics.widthRange(for: model.presentation)
        let width = min(max(frameSize.width, range.lowerBound), range.upperBound)
        return NSSize(width: width, height: width * base.height / base.width)
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }

        if window === settingsWindow {
            model.setSettingsOpen(false)
            settingsWindow = nil
        }
        if window === aboutWindow {
            aboutWindow = nil
        }
    }

    // MARK: - Status item

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = item.button {
            let image = NSImage(systemSymbolName: "timer", accessibilityDescription: "toki timer")
            image?.isTemplate = true
            button.image = image
            button.imagePosition = .imageLeading

            let baseFont = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
            let roundedDescriptor = baseFont.fontDescriptor.withDesign(.rounded) ?? baseFont.fontDescriptor
            button.font = NSFont(descriptor: roundedDescriptor, size: 12) ?? baseFont
            button.toolTip = "toki"
        }

        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        item.menu = menu
        statusItem = item
    }

    private func updateStatusItem() {
        guard let button = statusItem?.button else { return }
        button.title = model.isRunning ? " \(model.displayTime)" : ""
        button.toolTip = "toki · \(model.mode.menuTitle) · \(model.displayTime)"
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let header = NSMenuItem(title: "toki", action: nil, keyEquivalent: "")
        if let source = (NSImage(named: "Frog") ?? NSApp.applicationIconImage)?.copy() as? NSImage {
            source.size = NSSize(width: 16, height: 14)
            header.image = source
        }
        header.isEnabled = false
        menu.addItem(header)

        let status = NSMenuItem(
            title: "\(model.mode.menuTitle) · \(model.displayTime)",
            action: nil,
            keyEquivalent: ""
        )
        status.isEnabled = false
        menu.addItem(status)

        menu.addItem(.separator())

        let toggleItem = NSMenuItem(
            title: model.isRunning ? "Pause Timer" : "Start Timer",
            action: #selector(toggleTimerMenu(_:)),
            keyEquivalent: ""
        )
        toggleItem.target = self
        toggleItem.isEnabled = model.celebration == nil
        menu.addItem(toggleItem)

        let resetItem = NSMenuItem(title: "Reset Timer", action: #selector(resetTimerMenu(_:)), keyEquivalent: "")
        resetItem.target = self
        menu.addItem(resetItem)

        menu.addItem(.separator())

        let modeItem = NSMenuItem(title: "Mode", action: nil, keyEquivalent: "")
        let modeMenu = NSMenu()
        modeMenu.autoenablesItems = false
        for mode in SessionMode.allCases {
            let item = NSMenuItem(title: mode.menuTitle, action: #selector(selectModeMenu(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = mode.rawValue
            item.state = mode == model.mode ? .on : .off
            item.image = NSImage(systemSymbolName: mode.symbol, accessibilityDescription: nil)
            modeMenu.addItem(item)
        }
        modeItem.submenu = modeMenu
        menu.addItem(modeItem)

        let layoutItem = NSMenuItem(title: "Layout", action: nil, keyEquivalent: "")
        let layoutMenu = NSMenu()
        layoutMenu.autoenablesItems = false
        for presentation in WidgetPresentation.allCases {
            let item = NSMenuItem(
                title: presentation.title,
                action: #selector(selectPresentationMenu(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = presentation.rawValue
            item.state = presentation == model.presentation ? .on : .off
            layoutMenu.addItem(item)
        }
        layoutItem.submenu = layoutMenu
        menu.addItem(layoutItem)

        let companionItem = NSMenuItem(title: "Companion", action: nil, keyEquivalent: "")
        let companionMenu = NSMenu()
        companionMenu.autoenablesItems = false

        let roamingItem = NSMenuItem(
            title: "Roaming Pet",
            action: #selector(togglePetMenu(_:)),
            keyEquivalent: ""
        )
        roamingItem.target = self
        roamingItem.state = model.petEnabled ? .on : .off
        companionMenu.addItem(roamingItem)
        companionMenu.addItem(.separator())

        for species in PetSpecies.allCases {
            let item = NSMenuItem(
                title: species.title,
                action: #selector(selectPetMenu(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = species.rawValue
            item.state = species == model.petSpecies ? .on : .off
            companionMenu.addItem(item)
        }

        companionMenu.addItem(.separator())
        let petSettingsItem = NSMenuItem(
            title: "Pet Settings…",
            action: #selector(openPetSettingsMenu(_:)),
            keyEquivalent: ""
        )
        petSettingsItem.target = self
        companionMenu.addItem(petSettingsItem)

        companionItem.submenu = companionMenu
        menu.addItem(companionItem)

        menu.addItem(.separator())

        let soundItem = NSMenuItem(title: "Completion Chime", action: #selector(toggleSoundMenu(_:)), keyEquivalent: "")
        soundItem.target = self
        soundItem.state = model.soundEnabled ? .on : .off
        menu.addItem(soundItem)

        let ambienceItem = NSMenuItem(title: "Focus Sound", action: nil, keyEquivalent: "")
        let ambienceMenu = NSMenu()
        ambienceMenu.autoenablesItems = false
        for sound in FocusSound.allCases {
            let item = NSMenuItem(
                title: sound.menuTitle,
                action: #selector(selectFocusSoundMenu(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = sound.rawValue
            item.state = sound == model.focusSound ? .on : .off
            ambienceMenu.addItem(item)
        }
        ambienceItem.submenu = ambienceMenu
        menu.addItem(ambienceItem)

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettingsMenu(_:)), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let visibilityItem = NSMenuItem(
            title: panel.isVisible ? "Hide Widget" : "Show Widget",
            action: #selector(toggleVisibilityMenu(_:)),
            keyEquivalent: ""
        )
        visibilityItem.target = self
        menu.addItem(visibilityItem)

        let positionItem = NSMenuItem(title: "Reset Position", action: #selector(resetPositionMenu(_:)), keyEquivalent: "")
        positionItem.target = self
        menu.addItem(positionItem)

        let sizeItem = NSMenuItem(title: "Reset Size", action: #selector(resetSizeMenu(_:)), keyEquivalent: "")
        sizeItem.target = self
        menu.addItem(sizeItem)

        menu.addItem(.separator())

        let aboutItem = NSMenuItem(title: "About toki", action: #selector(openAboutMenu(_:)), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        let quitItem = NSMenuItem(title: "Quit toki", action: #selector(quitMenu(_:)), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }

    // MARK: - Menu actions

    @objc private func toggleTimerMenu(_ sender: Any?) {
        model.toggle()
    }

    @objc private func resetTimerMenu(_ sender: Any?) {
        model.reset()
    }

    @objc private func selectModeMenu(_ sender: NSMenuItem) {
        guard
            let raw = sender.representedObject as? String,
            let mode = SessionMode(rawValue: raw)
        else { return }
        model.select(mode)
    }

    @objc private func selectPresentationMenu(_ sender: NSMenuItem) {
        guard
            let raw = sender.representedObject as? String,
            let presentation = WidgetPresentation(rawValue: raw)
        else { return }
        model.setPresentation(presentation)
    }

    @objc private func selectFocusSoundMenu(_ sender: NSMenuItem) {
        guard
            let raw = sender.representedObject as? String,
            let sound = FocusSound(rawValue: raw)
        else { return }
        model.focusSound = sound
    }

    @objc private func toggleSoundMenu(_ sender: Any?) {
        model.soundEnabled.toggle()
    }

    @objc private func togglePetMenu(_ sender: Any?) {
        model.petEnabled.toggle()
    }

    @objc private func selectPetMenu(_ sender: NSMenuItem) {
        guard
            let raw = sender.representedObject as? String,
            let species = PetSpecies(rawValue: raw)
        else { return }
        model.petSpecies = species
        model.performClickHaptic()
    }

    @objc private func openPetSettingsMenu(_ sender: Any?) {
        SettingsTabState.shared.selected = .pets
        openSettings()
    }

    @objc private func openSettingsMenu(_ sender: Any?) {
        openSettings()
    }

    @objc private func openAboutMenu(_ sender: Any?) {
        openAbout()
    }

    @objc private func toggleVisibilityMenu(_ sender: Any?) {
        toggleWidgetVisibility()
    }

    @objc private func resetPositionMenu(_ sender: Any?) {
        resetPosition()
    }

    @objc private func resetSizeMenu(_ sender: Any?) {
        resetSize()
    }

    @objc private func quitMenu(_ sender: Any?) {
        NSApp.terminate(nil)
    }
}

// MARK: - Window classes

final class TokiPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class TokiHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }
}
