import Foundation
import AppKit
import SwiftUI

// MARK: - Core types

enum SessionMode: String, CaseIterable, Identifiable {
    case focus
    case shortBreak
    case longBreak

    var id: String { rawValue }
}

enum Celebration: Equatable {
    case focusComplete
    case breakComplete

    var title: String {
        switch self {
        case .focusComplete: return "done."
        case .breakComplete: return "back."
        }
    }

    var subtitle: String {
        switch self {
        case .focusComplete: return "focus complete"
        case .breakComplete: return "break finished"
        }
    }
}

enum WidgetPresentation: String, CaseIterable, Identifiable {
    case full
    case mini

    var id: String { rawValue }

    var title: String {
        switch self {
        case .full: return "Full Widget"
        case .mini: return "Mini Widget"
        }
    }
}

enum WidgetBackgroundStyle: String, CaseIterable, Identifiable {
    case matcha
    case color
    case photo
    case video

    var id: String { rawValue }

    var title: String {
        switch self {
        case .matcha: return "Matcha"
        case .color: return "Color"
        case .photo: return "Photo"
        case .video: return "Video"
        }
    }
}

enum SoundSource: String, CaseIterable, Identifiable {
    case system
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .custom: return "My audio"
        }
    }
}

// MARK: - Model

@MainActor
final class TokiModel: ObservableObject {
    static let focusRange = 1...180
    static let shortBreakRange = 1...60
    static let longBreakRange = 1...120
    static let fullClockScaleRange = 0.75...1.35
    static let miniClockScaleRange = 0.75...1.15

    // MARK: Settings

    @Published var focusMinutes: Int {
        didSet {
            let clamped = min(max(focusMinutes, Self.focusRange.lowerBound), Self.focusRange.upperBound)
            if clamped != focusMinutes {
                focusMinutes = clamped
                return
            }
            persistSettings()
            syncIdleDurationIfNeeded(for: .focus)
        }
    }

    @Published var shortBreakMinutes: Int {
        didSet {
            let clamped = min(max(shortBreakMinutes, Self.shortBreakRange.lowerBound), Self.shortBreakRange.upperBound)
            if clamped != shortBreakMinutes {
                shortBreakMinutes = clamped
                return
            }
            persistSettings()
            syncIdleDurationIfNeeded(for: .shortBreak)
        }
    }

    @Published var longBreakMinutes: Int {
        didSet {
            let clamped = min(max(longBreakMinutes, Self.longBreakRange.lowerBound), Self.longBreakRange.upperBound)
            if clamped != longBreakMinutes {
                longBreakMinutes = clamped
                return
            }
            persistSettings()
            syncIdleDurationIfNeeded(for: .longBreak)
        }
    }

    @Published var soundEnabled: Bool {
        didSet { persistSettings() }
    }

    @Published var autoStartBreaks: Bool {
        didSet { persistSettings() }
    }

    @Published var soundSource: SoundSource {
        didSet { persistSettings() }
    }

    @Published var customSoundPath: String? {
        didSet { persistSettings() }
    }

    @Published var backgroundStyle: WidgetBackgroundStyle {
        didSet { persistSettings() }
    }

    @Published var backgroundColor: Color {
        didSet { persistSettings() }
    }

    @Published var photoPath: String? {
        didSet { persistSettings() }
    }

    @Published var videoPath: String? {
        didSet { persistSettings() }
    }

    @Published var presentation: WidgetPresentation {
        didSet { persistSettings() }
    }

    @Published var petEnabled: Bool {
        didSet { persistSettings() }
    }

    @Published var petSpecies: PetSpecies {
        didSet { persistSettings() }
    }

    @Published var petTemperament: PetTemperament {
        didSet { persistSettings() }
    }

    @Published var petFullSize: PetWidgetSize {
        didSet { persistSettings() }
    }

    @Published var petMiniSize: PetWidgetSize {
        didSet { persistSettings() }
    }

    @Published var clockScaleFull: Double {
        didSet {
            let clamped = min(max(clockScaleFull, Self.fullClockScaleRange.lowerBound), Self.fullClockScaleRange.upperBound)
            if clamped != clockScaleFull {
                clockScaleFull = clamped
                return
            }
            persistSettings()
        }
    }

    @Published var clockScaleMini: Double {
        didSet {
            let clamped = min(max(clockScaleMini, Self.miniClockScaleRange.lowerBound), Self.miniClockScaleRange.upperBound)
            if clamped != clockScaleMini {
                clockScaleMini = clamped
                return
            }
            persistSettings()
        }
    }

    /// Per-animal coat colors, stored as hex strings so each companion keeps
    /// its own custom color when you switch between them.
    @Published var petCoatOverrides: [String: String] {
        didSet { persistSettings() }
    }

    @Published var hapticsEnabled: Bool {
        didSet { persistSettings() }
    }

    @Published var idleOpacity: Double {
        didSet {
            let clamped = min(max(idleOpacity, 0.2), 1.0)
            if clamped != idleOpacity {
                idleOpacity = clamped
                return
            }
            persistSettings()
        }
    }

    @Published var compactIdleOpacity: Double {
        didSet {
            let clamped = min(max(compactIdleOpacity, 0.2), 1.0)
            if clamped != compactIdleOpacity {
                compactIdleOpacity = clamped
                return
            }
            persistSettings()
        }
    }

    @Published var focusSound: FocusSound {
        didSet {
            persistSettings()
            if focusSound == .off {
                stopAmbience()
            } else {
                startAmbience(force: true)
            }
        }
    }

    @Published var focusSoundVolume: Double {
        didSet {
            persistSettings()
            ambience.setVolume(focusSoundVolume)
        }
    }

    @Published private(set) var isAmbiencePlaying = false

    // MARK: Timer state

    @Published private(set) var mode: SessionMode = .focus
    @Published private(set) var remaining: TimeInterval = 25 * 60
    @Published private(set) var currentDuration: TimeInterval = 25 * 60
    @Published private(set) var isRunning = false
    @Published private(set) var cyclePosition = 0
    @Published private(set) var completedToday = 0
    @Published private(set) var celebration: Celebration?

    // MARK: Interaction state

    @Published private(set) var shouldDim = true
    @Published private(set) var isSettingsOpen = false
    @Published var isHovered = false {
        didSet { refreshDimming() }
    }

    // MARK: Private

    private let defaults = UserDefaults.standard
    private var timer: Timer?
    private var deadline: Date?
    private var advanceTask: Task<Void, Never>?
    private var audioPlayer: NSSound?
    private var lastCountdownHapticSecond: Int?
    private let ambience = AmbiencePlayer()

    init() {
        let store = UserDefaults.standard
        store.register(defaults: [
            "focusMinutes": 25,
            "shortBreakMinutes": 5,
            "longBreakMinutes": 15,
            "soundEnabled": true,
            "autoStartBreaks": false,
            "soundSource": SoundSource.system.rawValue,
            "backgroundStyle": WidgetBackgroundStyle.matcha.rawValue,
            "backgroundColor": "2F4635",
            "presentation": WidgetPresentation.full.rawValue,
            "petEnabled": true,
            "petSpecies": PetSpecies.cat.rawValue,
            "petTemperament": PetTemperament.playful.rawValue,
            "petFullSize": PetWidgetSize.medium.rawValue,
            "petMiniSize": PetWidgetSize.small.rawValue,
            "petCoatOverrides": [String: String](),
            "clockScaleFull": 1.0,
            "clockScaleMini": 1.0,
            "hapticsEnabled": true,
            "idleOpacity": 0.85,
            "compactIdleOpacity": 0.4,
            "focusSound": FocusSound.off.rawValue,
            "focusSoundVolume": 0.45,
        ])

        focusMinutes = min(max(store.integer(forKey: "focusMinutes"), Self.focusRange.lowerBound), Self.focusRange.upperBound)
        shortBreakMinutes = min(max(store.integer(forKey: "shortBreakMinutes"), Self.shortBreakRange.lowerBound), Self.shortBreakRange.upperBound)
        longBreakMinutes = min(max(store.integer(forKey: "longBreakMinutes"), Self.longBreakRange.lowerBound), Self.longBreakRange.upperBound)
        soundEnabled = store.bool(forKey: "soundEnabled")
        autoStartBreaks = store.bool(forKey: "autoStartBreaks")
        soundSource = SoundSource(rawValue: store.string(forKey: "soundSource") ?? "") ?? .system
        customSoundPath = store.string(forKey: "customSoundPath")
        backgroundStyle = WidgetBackgroundStyle(rawValue: store.string(forKey: "backgroundStyle") ?? "") ?? .matcha
        backgroundColor = Color(hexString: store.string(forKey: "backgroundColor") ?? "") ?? TokiColors.matcha
        photoPath = store.string(forKey: "photoPath")
        videoPath = store.string(forKey: "videoPath")
        presentation = WidgetPresentation(rawValue: store.string(forKey: "presentation") ?? "") ?? .full
        petEnabled = store.bool(forKey: "petEnabled")
        petSpecies = PetSpecies(rawValue: store.string(forKey: "petSpecies") ?? "") ?? .cat
        petTemperament = PetTemperament(rawValue: store.string(forKey: "petTemperament") ?? "") ?? .playful
        petFullSize = PetWidgetSize(rawValue: store.string(forKey: "petFullSize") ?? "") ?? .medium
        petMiniSize = PetWidgetSize(rawValue: store.string(forKey: "petMiniSize") ?? "") ?? .small
        petCoatOverrides = (store.dictionary(forKey: "petCoatOverrides") as? [String: String]) ?? [:]
        clockScaleFull = min(max(store.double(forKey: "clockScaleFull"), Self.fullClockScaleRange.lowerBound), Self.fullClockScaleRange.upperBound)
        clockScaleMini = min(max(store.double(forKey: "clockScaleMini"), Self.miniClockScaleRange.lowerBound), Self.miniClockScaleRange.upperBound)
        hapticsEnabled = store.bool(forKey: "hapticsEnabled")
        idleOpacity = min(max(store.double(forKey: "idleOpacity"), 0.2), 1.0)
        compactIdleOpacity = min(max(store.double(forKey: "compactIdleOpacity"), 0.2), 1.0)
        focusSound = FocusSound(rawValue: store.string(forKey: "focusSound") ?? "") ?? .off
        focusSoundVolume = min(max(store.double(forKey: "focusSoundVolume"), 0), 1)

        // Backgrounds are local files only. Clean up URLs from older builds.
        if let path = photoPath, Self.isWebLocation(path) {
            photoPath = nil
        }
        if let path = videoPath, Self.isWebLocation(path) {
            videoPath = nil
        }
        if backgroundStyle == .photo && !hasPhoto {
            backgroundStyle = .matcha
        }
        if backgroundStyle == .video && !hasVideo {
            backgroundStyle = .matcha
        }

        currentDuration = TimeInterval(focusMinutes * 60)
        remaining = currentDuration
        persistSettings()
        refreshDimming()
    }

    private static func isWebLocation(_ value: String) -> Bool {
        let lower = value.lowercased()
        return lower.hasPrefix("http://") || lower.hasPrefix("https://")
    }

    // MARK: - Derived UI values

    var displayTime: String {
        let seconds = max(0, Int(ceil(remaining)))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    var progress: Double {
        guard currentDuration > 0 else { return 0 }
        return min(1, max(0, 1 - remaining / currentDuration))
    }

    var totalMinutes: Int {
        max(1, Int((currentDuration / 60).rounded()))
    }

    var isActive: Bool {
        isRunning || celebration != nil
    }

    var photoURL: URL? {
        guard let path = photoPath, !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path)
    }

    var videoURL: URL? {
        guard let path = videoPath, !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path)
    }

    var customSoundURL: URL? {
        guard let customSoundPath, !customSoundPath.isEmpty else { return nil }
        return URL(fileURLWithPath: customSoundPath)
    }

    var hasPhoto: Bool {
        guard let path = photoPath, !path.isEmpty else { return false }
        return FileManager.default.fileExists(atPath: path)
    }

    var hasVideo: Bool {
        guard let path = videoPath, !path.isEmpty else { return false }
        return FileManager.default.fileExists(atPath: path)
    }

    var hasCustomSound: Bool {
        guard let path = customSoundPath, !path.isEmpty else { return false }
        return FileManager.default.fileExists(atPath: path)
    }

    var effectiveBackgroundStyle: WidgetBackgroundStyle {
        switch backgroundStyle {
        case .matcha:
            return .matcha
        case .photo:
            return hasPhoto ? .photo : .matcha
        case .video:
            return hasVideo ? .video : .matcha
        case .color:
            return .color
        }
    }

    var usesMediaBackground: Bool {
        effectiveBackgroundStyle == .photo || effectiveBackgroundStyle == .video
    }

    func backgroundBaseColor(for scheme: ColorScheme) -> Color {
        switch effectiveBackgroundStyle {
        case .matcha:
            return scheme == .dark ? TokiColors.matcha : TokiColors.matchaLight
        case .color:
            return backgroundColor
        case .photo, .video:
            return TokiColors.matcha
        }
    }

    func palette(for scheme: ColorScheme) -> TokiPalette {
        switch effectiveBackgroundStyle {
        case .photo, .video:
            return .dark
        case .matcha:
            return scheme == .dark ? .dark : .light
        case .color:
            return .forColor(backgroundColor)
        }
    }

    func accentColors(for scheme: ColorScheme) -> (start: Color, end: Color) {
        let lightBackground: Bool
        switch effectiveBackgroundStyle {
        case .photo, .video:
            lightBackground = false
        case .matcha:
            lightBackground = scheme == .light
        case .color:
            lightBackground = backgroundColor.isLightColor
        }
        return mode.accent(forLightBackground: lightBackground)
    }

    func duration(for mode: SessionMode) -> TimeInterval {
        switch mode {
        case .focus: return TimeInterval(focusMinutes * 60)
        case .shortBreak: return TimeInterval(shortBreakMinutes * 60)
        case .longBreak: return TimeInterval(longBreakMinutes * 60)
        }
    }

    // MARK: - Companions

    func petCoatHex(for species: PetSpecies) -> String {
        petCoatOverrides[species.rawValue] ?? species.defaultCoat.hexString
    }

    func petCoatRGB(for species: PetSpecies) -> PetRGB {
        PetRGB(hexString: petCoatHex(for: species)) ?? species.defaultCoat
    }

    func petCoatColor(for species: PetSpecies) -> Color {
        let rgb = petCoatRGB(for: species)
        return Color(
            .sRGB,
            red: Double(rgb.r) / 255,
            green: Double(rgb.g) / 255,
            blue: Double(rgb.b) / 255,
            opacity: 1
        )
    }

    func setPetCoat(_ color: Color, for species: PetSpecies) {
        setPetCoat(PetRGB(hexString: color.hexString) ?? species.defaultCoat, for: species)
    }

    func setPetCoat(_ rgb: PetRGB, for species: PetSpecies) {
        let hex = rgb.hexString
        guard petCoatOverrides[species.rawValue] != hex else { return }
        petCoatOverrides[species.rawValue] = hex
    }

    func petPixelScale(for presentation: WidgetPresentation) -> CGFloat {
        presentation == .full ? petFullSize.fullScale : petMiniSize.miniScale
    }

    func resetPetCoat(for species: PetSpecies) {
        guard petCoatOverrides[species.rawValue] != nil else { return }
        petCoatOverrides.removeValue(forKey: species.rawValue)
    }

    func isDefaultPetCoat(for species: PetSpecies) -> Bool {
        petCoatOverrides[species.rawValue] == nil
    }

    func nextPet() {
        guard let index = PetSpecies.allCases.firstIndex(of: petSpecies) else { return }
        let next = PetSpecies.allCases[(index + 1) % PetSpecies.allCases.count]
        petSpecies = next
        performClickHaptic()
    }

    // MARK: - Timer controls

    func toggle() {
        guard celebration == nil else { return }
        performClickHaptic()
        if isRunning {
            pause()
        } else {
            start()
        }
    }

    func start() {
        guard celebration == nil else { return }
        guard remaining > 0.05 else {
            currentDuration = duration(for: mode)
            remaining = currentDuration
            start()
            return
        }

        lastCountdownHapticSecond = remaining <= 5 ? Int(ceil(remaining)) : nil
        deadline = Date().addingTimeInterval(remaining)
        isRunning = true
        startTicker()
        refreshDimming()

        if mode == .focus {
            startAmbience(force: false)
        }
    }

    func pause() {
        guard isRunning else { return }

        if let deadline {
            let left = deadline.timeIntervalSinceNow
            if left <= 0 {
                remaining = 0
                finish()
                return
            }
            remaining = left
        }

        isRunning = false
        deadline = nil
        stopTicker()
        stopAmbience()
        refreshDimming()
    }

    func reset() {
        performClickHaptic()
        stopAmbience()
        advanceTask?.cancel()
        advanceTask = nil
        stopTicker()
        isRunning = false
        deadline = nil
        celebration = nil
        lastCountdownHapticSecond = nil
        currentDuration = duration(for: mode)
        remaining = currentDuration
        refreshDimming()
    }

    func select(_ newMode: SessionMode) {
        guard newMode != mode else { return }

        performClickHaptic()
        stopAmbience()
        advanceTask?.cancel()
        advanceTask = nil
        stopTicker()
        isRunning = false
        deadline = nil
        celebration = nil
        lastCountdownHapticSecond = nil
        mode = newMode
        currentDuration = duration(for: newMode)
        remaining = currentDuration
        refreshDimming()
    }

    // MARK: - Presentation

#if DEBUG
    /// Used by the screenshot harness to freeze a representative moment.
    func applyPreviewState(
        mode: SessionMode,
        remaining: TimeInterval,
        currentDuration: TimeInterval? = nil,
        isRunning: Bool,
        celebration: Celebration? = nil,
        cyclePosition: Int? = nil
    ) {
        self.mode = mode
        self.remaining = remaining
        self.currentDuration = currentDuration ?? remaining
        self.isRunning = isRunning
        self.celebration = celebration
        if let cyclePosition {
            self.cyclePosition = min(4, max(0, cyclePosition))
        }
    }
#endif

    func togglePresentation() {
        performClickHaptic()
        presentation = presentation == .full ? .mini : .full
    }

    func setPresentation(_ value: WidgetPresentation) {
        guard value != presentation else { return }
        performClickHaptic()
        presentation = value
    }

    func setSettingsOpen(_ open: Bool) {
        isSettingsOpen = open
        refreshDimming()
    }

    // MARK: - Background media

    func setPhoto(url: URL) {
        photoPath = url.path
        backgroundStyle = .photo
    }

    func clearPhoto() {
        photoPath = nil
        if backgroundStyle == .photo {
            backgroundStyle = .color
        }
    }

    func setVideo(url: URL) {
        videoPath = url.path
        backgroundStyle = .video
    }

    func clearVideo() {
        videoPath = nil
        if backgroundStyle == .video {
            backgroundStyle = .color
        }
    }

    // MARK: - Sound

    func setCustomSound(url: URL) {
        customSoundPath = url.path
        soundSource = .custom
        soundEnabled = true
    }

    func clearCustomSound() {
        customSoundPath = nil
        soundSource = .system
    }

    func previewSound() {
        playSound(fallbackNamed: celebration == .breakComplete ? "Pop" : "Glass", respectEnabled: false)
    }

    // MARK: - Ticker

    private func startTicker() {
        stopTicker()

        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.tick()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        tick()
    }

    private func stopTicker() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard isRunning, let deadline else { return }

        let left = deadline.timeIntervalSinceNow
        if left <= 0 {
            remaining = 0
            finish()
        } else {
            remaining = left
            updateCountdownHaptic()
        }
    }

    private func updateCountdownHaptic() {
        guard hapticsEnabled else { return }

        let seconds = Int(ceil(remaining))
        guard seconds > 0, seconds <= 5 else {
            lastCountdownHapticSecond = nil
            return
        }
        guard seconds != lastCountdownHapticSecond else { return }

        lastCountdownHapticSecond = seconds
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
    }

    func performClickHaptic() {
        guard hapticsEnabled else { return }
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    // MARK: - Focus ambience

    func toggleAmbience() {
        performClickHaptic()

        if isAmbiencePlaying {
            stopAmbience()
            return
        }

        if focusSound == .off {
            focusSound = .brownNoise
        }
        if !isAmbiencePlaying {
            startAmbience(force: true)
        }
    }

    private func startAmbience(force: Bool) {
        guard focusSound != .off else {
            stopAmbience()
            return
        }
        if isAmbiencePlaying && !force { return }

        let started = ambience.play(focusSound, volume: focusSoundVolume)
        if isAmbiencePlaying != started {
            isAmbiencePlaying = started
        }
    }

    private func stopAmbience() {
        ambience.stop()
        if isAmbiencePlaying {
            isAmbiencePlaying = false
        }
    }

    // MARK: - Completion

    private func finish() {
        guard isRunning else { return }

        isRunning = false
        stopTicker()
        stopAmbience()
        deadline = nil
        remaining = 0
        lastCountdownHapticSecond = nil

        switch mode {
        case .focus:
            cyclePosition = min(4, cyclePosition + 1)
            completedToday += 1
            celebration = .focusComplete
        case .shortBreak, .longBreak:
            celebration = .breakComplete
        }

        playSound(fallbackNamed: mode == .focus ? "Glass" : "Pop")
        scheduleAdvance()
        refreshDimming()
    }

    private func scheduleAdvance() {
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.4))
            guard !Task.isCancelled else { return }
            self?.advance()
        }
    }

    private func advance() {
        guard celebration != nil else { return }

        let nextMode: SessionMode
        switch mode {
        case .focus:
            nextMode = cyclePosition >= 4 ? .longBreak : .shortBreak
        case .shortBreak, .longBreak:
            nextMode = .focus
        }

        if mode == .longBreak {
            cyclePosition = 0
        }

        celebration = nil
        mode = nextMode
        currentDuration = duration(for: nextMode)
        remaining = currentDuration

        if autoStartBreaks && nextMode != .focus {
            start()
        }
        refreshDimming()
    }

    private func playSound(fallbackNamed name: String, respectEnabled: Bool = true) {
        if respectEnabled && !soundEnabled { return }

        audioPlayer?.stop()

        var sound: NSSound?
        if soundSource == .custom, let url = customSoundURL, FileManager.default.fileExists(atPath: url.path) {
            sound = NSSound(contentsOf: url, byReference: true)
        }
        if sound == nil {
            sound = NSSound(named: name)
        }

        audioPlayer = sound
        sound?.play()
    }

    // MARK: - Settings side effects

    private func syncIdleDurationIfNeeded(for changedMode: SessionMode) {
        guard changedMode == mode, !isRunning, celebration == nil else { return }
        currentDuration = duration(for: mode)
        remaining = currentDuration
    }

    private func persistSettings() {
        defaults.set(focusMinutes, forKey: "focusMinutes")
        defaults.set(shortBreakMinutes, forKey: "shortBreakMinutes")
        defaults.set(longBreakMinutes, forKey: "longBreakMinutes")
        defaults.set(soundEnabled, forKey: "soundEnabled")
        defaults.set(autoStartBreaks, forKey: "autoStartBreaks")
        defaults.set(soundSource.rawValue, forKey: "soundSource")
        defaults.set(customSoundPath, forKey: "customSoundPath")
        defaults.set(backgroundStyle.rawValue, forKey: "backgroundStyle")
        defaults.set(backgroundColor.hexString, forKey: "backgroundColor")
        defaults.set(photoPath, forKey: "photoPath")
        defaults.set(videoPath, forKey: "videoPath")
        defaults.set(presentation.rawValue, forKey: "presentation")
        defaults.set(petEnabled, forKey: "petEnabled")
        defaults.set(petSpecies.rawValue, forKey: "petSpecies")
        defaults.set(petTemperament.rawValue, forKey: "petTemperament")
        defaults.set(petFullSize.rawValue, forKey: "petFullSize")
        defaults.set(petMiniSize.rawValue, forKey: "petMiniSize")
        defaults.set(petCoatOverrides, forKey: "petCoatOverrides")
        defaults.set(clockScaleFull, forKey: "clockScaleFull")
        defaults.set(clockScaleMini, forKey: "clockScaleMini")
        defaults.set(hapticsEnabled, forKey: "hapticsEnabled")
        defaults.set(idleOpacity, forKey: "idleOpacity")
        defaults.set(compactIdleOpacity, forKey: "compactIdleOpacity")
        defaults.set(focusSound.rawValue, forKey: "focusSound")
        defaults.set(focusSoundVolume, forKey: "focusSoundVolume")
    }

    private func refreshDimming() {
        let dim = !(isHovered || isSettingsOpen || isRunning || celebration != nil)
        if shouldDim != dim {
            shouldDim = dim
        }
    }
}
