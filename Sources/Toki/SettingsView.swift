import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct SettingsView: View {
    @ObservedObject var model: TokiModel
    @ObservedObject private var tabState = SettingsTabState.shared
    @State private var showingVersionHistory = false

    var body: some View {
        VStack(spacing: 0) {
            header

            tabBar
                .padding(.horizontal, 26)

            ScrollView {
                tabContent
                    .id(tabState.selected)
                    .transition(.opacity)
                    .padding(.horizontal, 26)
                    .padding(.top, 18)
                    .padding(.bottom, 16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.never)
            .frame(maxHeight: .infinity)

            footer
        }
        .frame(width: 420, height: 700)
        .background(TokiColors.settingsBackground)
        .animation(.easeInOut(duration: 0.18), value: tabState.selected)
        .sheet(isPresented: $showingVersionHistory) {
            ChangelogView()
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch tabState.selected {
        case .timer:
            timerTab
        case .pets:
            PetsSettingsView(model: model)
        case .background:
            backgroundTab
        case .sound:
            soundTab
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 9) {
            FrogMark(height: 27)

            Text("toki")
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundStyle(TokiColors.ink)
                .tracking(-0.4)

            Text("settings")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(TokiColors.mutedInk)
                .padding(.top, 8)

            Spacer()
        }
        .padding(.horizontal, 26)
        .padding(.top, 32)
        .padding(.bottom, 16)
    }

    // MARK: - Tabs

    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(SettingsTab.allCases) { tab in
                Button {
                    model.performClickHaptic()
                    withAnimation(.easeInOut(duration: 0.18)) {
                        tabState.selected = tab
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 10, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(tabState.selected == tab ? TokiColors.settingsCard : TokiColors.ink.opacity(0.65))
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(tabState.selected == tab ? TokiColors.accent : Color.clear)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(TokiColors.ink.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
        )
    }

    // MARK: - Timer tab

    private var timerTab: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                caption("Session lengths")

                card {
                    VStack(spacing: 0) {
                        DurationRow(
                            title: "Focus",
                            value: $model.focusMinutes,
                            range: TokiModel.focusRange
                        )
                        divider
                        DurationRow(
                            title: "Short break",
                            value: $model.shortBreakMinutes,
                            range: TokiModel.shortBreakRange
                        )
                        divider
                        DurationRow(
                            title: "Long break",
                            value: $model.longBreakMinutes,
                            range: TokiModel.longBreakRange
                        )
                    }
                }

                footnote("Any focus length up to 3 hours. Changing the active length resets a paused timer.")
            }

            VStack(alignment: .leading, spacing: 8) {
                caption("Behavior")

                card {
                    VStack(alignment: .leading, spacing: 14) {
                        settingsToggle(
                            title: "Auto-start breaks",
                            subtitle: "Begin the break as soon as a focus session ends.",
                            isOn: $model.autoStartBreaks
                        ) { _ in
                            model.performClickHaptic()
                        }

                        divider

                        settingsToggle(
                            title: "Haptic feedback",
                            subtitle: "Light taps on play, reset, and the final five seconds.",
                            isOn: $model.hapticsEnabled
                        ) { isOn in
                            if isOn { model.performClickHaptic() }
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                caption("Clock size")

                card {
                    VStack(alignment: .leading, spacing: 14) {
                        clockScaleRow(
                            title: "Full widget",
                            value: $model.clockScaleFull,
                            range: TokiModel.fullClockScaleRange
                        )

                        divider

                        clockScaleRow(
                            title: "Mini widget",
                            value: $model.clockScaleMini,
                            range: TokiModel.miniClockScaleRange
                        )

                        Text("Scale the countdown independently for each layout. The rest of the widget stays put.")
                            .font(.system(size: 10.5, weight: .regular, design: .rounded))
                            .foregroundStyle(TokiColors.mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func clockScaleRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 10) {
                Text(title)
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundStyle(TokiColors.ink)

                Spacer()

                Text("\(Int((value.wrappedValue * 100).rounded()))%")
                    .font(.system(size: 11, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(TokiColors.mutedInk)
            }

            Slider(value: value, in: range, step: 0.01)
                .tint(TokiColors.accent)
        }
    }

    // MARK: - Background tab

    private var backgroundTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            PillSelector(
                items: WidgetBackgroundStyle.allCases,
                selection: $model.backgroundStyle,
                title: { $0.title },
                onSelect: { model.performClickHaptic() }
            )

            card {
                switch model.backgroundStyle {
                case .matcha:
                    matchaControls
                case .color:
                    colorControls
                case .photo:
                    photoControls
                case .video:
                    videoControls
                }
            }

            footnote("Choose a local photo or video file. Media is aspect-filled with a matcha scrim. Matcha follows your system light or dark appearance.")

            VStack(alignment: .leading, spacing: 8) {
                caption("Opacity")

                card {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Text("Idle opacity")
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundStyle(TokiColors.ink)

                                Spacer()

                                Text("\(Int((model.idleOpacity * 100).rounded()))%")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(TokiColors.mutedInk)
                            }

                            Slider(value: $model.idleOpacity, in: 0.2...1.0, step: 0.01)
                                .tint(TokiColors.accent)
                        }

                        divider

                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 10) {
                                Text("Compact opacity")
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundStyle(TokiColors.ink)

                                Spacer()

                                Text("\(Int((model.compactIdleOpacity * 100).rounded()))%")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded).monospacedDigit())
                                    .foregroundStyle(TokiColors.mutedInk)
                            }

                            Slider(value: $model.compactIdleOpacity, in: 0.2...1.0, step: 0.01)
                                .tint(TokiColors.accent)
                        }

                        Text("How much the regular and compact widgets fade when you're not interacting with them. 20–100%; 100% keeps them fully visible.")
                            .font(.system(size: 10.5, weight: .regular, design: .rounded))
                            .foregroundStyle(TokiColors.mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var matchaControls: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [TokiColors.matchaLight, TokiColors.matcha],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Circle()
                    .strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text("System adaptive")
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(TokiColors.ink)
                Text("Pale matcha by day, deep matcha by night.")
                    .font(.system(size: 10.5, weight: .regular, design: .rounded))
                    .foregroundStyle(TokiColors.mutedInk)
            }

            Spacer()
        }
    }

    private var colorControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text("Base color")
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundStyle(TokiColors.ink)

                Spacer(minLength: 8)

                ColorPicker("", selection: $model.backgroundColor, supportsOpacity: false)
                    .labelsHidden()
                    .frame(width: 34)
            }

            HStack(spacing: 10) {
                ForEach(ColorPreset.allCases) { preset in
                    Button {
                        model.backgroundColor = preset.color
                    } label: {
                        Circle()
                            .fill(preset.color)
                            .frame(width: 26, height: 26)
                            .overlay {
                                Circle()
                                    .strokeBorder(
                                        Color.white.opacity(model.backgroundColor.hexString == preset.color.hexString ? 1 : 0),
                                        lineWidth: 2
                                    )
                            }
                            .overlay {
                                Circle()
                                    .strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .help(preset.title)
                    .accessibilityLabel(preset.title)
                }

                Spacer(minLength: 0)
            }
        }
    }

    private var photoControls: some View {
        MediaFileRow(
            fileName: displayName(for: model.photoPath) ?? "No photo selected",
            subtitle: fileStatus(
                path: model.photoPath,
                missingText: "No photo selected",
                presentText: "Fills the widget"
            ),
            hasFile: model.hasPhoto,
            chooseTitle: model.hasPhoto ? "Change…" : "Choose…",
            chooseAction: { choosePhoto() },
            clearAction: model.photoPath == nil ? nil : { model.clearPhoto() }
        ) {
            PhotoThumbnail(url: model.photoURL)
        }
    }

    private var videoControls: some View {
        MediaFileRow(
            fileName: displayName(for: model.videoPath) ?? "No video selected",
            subtitle: fileStatus(
                path: model.videoPath,
                missingText: "No video selected",
                presentText: "Loops silently, fills the widget"
            ),
            hasFile: model.hasVideo,
            chooseTitle: model.hasVideo ? "Change…" : "Choose…",
            chooseAction: { chooseVideo() },
            clearAction: model.videoPath == nil ? nil : { model.clearVideo() }
        ) {
            MediaSymbolThumbnail(symbol: "film.fill")
        }
    }

    // MARK: - Sound tab

    private var soundTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            card {
                VStack(alignment: .leading, spacing: 16) {
                    settingsToggle(
                        title: "Completion sound",
                        subtitle: "Play a chime when a focus session or break ends.",
                        isOn: $model.soundEnabled
                    )

                    if model.soundEnabled {
                        PillSelector(
                            items: SoundSource.allCases,
                            selection: $model.soundSource,
                            title: { $0.title },
                            onSelect: { model.performClickHaptic() }
                        )

                        if model.soundSource == .custom {
                            MediaFileRow(
                                fileName: displayName(for: model.customSoundPath) ?? "No audio selected",
                                subtitle: fileStatus(
                                    path: model.customSoundPath,
                                    missingText: "No audio selected",
                                    presentText: "Plays when a timer ends"
                                ),
                                hasFile: model.hasCustomSound,
                                chooseTitle: model.hasCustomSound ? "Change…" : "Choose…",
                                chooseAction: { chooseAudio() },
                                clearAction: model.customSoundPath == nil ? nil : { model.clearCustomSound() },
                                testAction: { model.previewSound() }
                            ) {
                                MediaSymbolThumbnail(symbol: "waveform")
                            }
                        } else {
                            systemSoundControls
                        }
                    }
                }
            }

            footnote("Use a built-in chime, or choose your own audio file.")

            VStack(alignment: .leading, spacing: 8) {
                caption("Focus ambience")

                card {
                    VStack(alignment: .leading, spacing: 14) {
                        PillSelector(
                            items: FocusSound.allCases,
                            selection: $model.focusSound,
                            title: { $0.title },
                            onSelect: { model.performClickHaptic() }
                        )

                        HStack(spacing: 10) {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(TokiColors.accentSoft)

                            Slider(value: $model.focusSoundVolume, in: 0...1)
                                .tint(TokiColors.accent)

                            Text("\(Int((model.focusSoundVolume * 100).rounded()))%")
                                .font(.system(size: 10.5, weight: .medium, design: .rounded).monospacedDigit())
                                .foregroundStyle(TokiColors.mutedInk)
                                .frame(width: 34, alignment: .trailing)
                        }

                        HStack(spacing: 10) {
                            Text("Plays while you focus. Choose Off to silence.")
                                .font(.system(size: 10.5, weight: .regular, design: .rounded))
                                .foregroundStyle(TokiColors.mutedInk)

                            Spacer()

                            Button(model.isAmbiencePlaying ? "Stop" : "Play") {
                                model.toggleAmbience()
                            }
                            .buttonStyle(SmallOutlineButtonStyle())
                        }
                    }
                }

                footnote("Generated locally, so it works offline.")
            }
        }
    }

    private var systemSoundControls: some View {
        HStack(spacing: 10) {
            Text("System chime")
                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                .foregroundStyle(TokiColors.mutedInk)

            Spacer()

            Button {
                model.previewSound()
            } label: {
                Label("Play test", systemImage: "speaker.wave.2.fill")
            }
            .buttonStyle(SmallOutlineButtonStyle())
        }
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 16) {
            Button("Reset position") {
                post(.tokiResetPosition)
            }
            Button("Reset size") {
                post(.tokiResetSize)
            }
            Button("About") {
                post(.tokiOpenAbout)
            }

            Spacer()

            Button {
                showingVersionHistory = true
            } label: {
                HStack(spacing: 4) {
                    Text("toki \(AppInfo.version)")
                    Image(systemName: "chevron.right")
                        .font(.system(size: 7, weight: .bold))
                }
                .foregroundStyle(TokiColors.mutedInk.opacity(0.8))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Version history")
            .accessibilityLabel("toki \(AppInfo.version), version history")
        }
        .buttonStyle(.plain)
        .font(.system(size: 10.5, weight: .medium, design: .rounded))
        .foregroundStyle(TokiColors.accentSoft)
        .padding(.horizontal, 26)
        .padding(.vertical, 14)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(TokiColors.line.opacity(0.4))
                .frame(height: 1)
        }
    }

    private func settingsToggle(
        title: String,
        subtitle: String,
        isOn: Binding<Bool>,
        onToggle: @escaping (Bool) -> Void = { _ in }
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(TokiColors.ink)
                Text(subtitle)
                    .font(.system(size: 10.5, weight: .regular, design: .rounded))
                    .foregroundStyle(TokiColors.mutedInk)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(TokiColors.accent)
                .onChange(of: isOn.wrappedValue) { _, newValue in
                    onToggle(newValue)
                }
                .accessibilityLabel(title)
        }
    }

    // MARK: - Building blocks

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(TokiColors.settingsCard)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
        )
    }

    private func caption(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 9.5, weight: .semibold, design: .rounded))
            .tracking(1.2)
            .foregroundStyle(TokiColors.mutedInk)
    }

    private func footnote(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10.5, weight: .regular, design: .rounded))
            .foregroundStyle(TokiColors.mutedInk.opacity(0.85))
            .fixedSize(horizontal: false, vertical: true)
    }

    private var divider: some View {
        Rectangle()
            .fill(TokiColors.line.opacity(0.4))
            .frame(height: 1)
            .padding(.vertical, 4)
    }

    // MARK: - Helpers

    private func displayName(for path: String?) -> String? {
        guard let path, !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path).lastPathComponent
    }

    private func fileStatus(path: String?, missingText: String, presentText: String) -> String {
        guard let path, !path.isEmpty else { return missingText }
        return FileManager.default.fileExists(atPath: path) ? presentText : "File not found"
    }

    private func choosePhoto() {
        chooseFile(type: .image, message: "Choose a photo for your toki widget.") { url in
            model.setPhoto(url: url)
        }
    }

    private func chooseVideo() {
        chooseFile(type: .movie, message: "Choose a video for your toki widget.") { url in
            model.setVideo(url: url)
        }
    }

    private func chooseAudio() {
        chooseFile(type: .audio, message: "Choose the sound that plays when a timer ends.") { url in
            model.setCustomSound(url: url)
        }
    }

    private func chooseFile(type: UTType, message: String, completion: @escaping (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [type]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.canCreateDirectories = false
        panel.message = message
        panel.prompt = "Choose"

        NSApp.activate(ignoringOtherApps: true)
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            completion(url)
        }
    }
}

// MARK: - Duration row

private struct DurationRow: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(TokiColors.ink)

            Spacer(minLength: 8)

            stepButton(symbol: "minus", enabled: value > range.lowerBound) {
                value = max(range.lowerBound, value - 1)
            }

            HStack(spacing: 4) {
                TextField("", value: $value, format: .number)
                    .textFieldStyle(.plain)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                    .frame(width: 32)

                Text("min")
                    .font(.system(size: 10.5, weight: .regular, design: .rounded))
                    .foregroundStyle(TokiColors.mutedInk)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(TokiColors.settingsBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
            )

            stepButton(symbol: "plus", enabled: value < range.upperBound) {
                value = min(range.upperBound, value + 1)
            }
        }
        .frame(height: 46)
    }

    private func stepButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(enabled ? TokiColors.accent : TokiColors.accent.opacity(0.25))
                .frame(width: 27, height: 27)
                .background(
                    Circle()
                        .fill(TokiColors.accent.opacity(enabled ? 0.10 : 0.04))
                )
                .overlay(
                    Circle()
                        .strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

// MARK: - Pill selector

private struct PillSelector<Item: Hashable & Identifiable>: View {
    let items: [Item]
    @Binding var selection: Item
    let title: (Item) -> String
    var onSelect: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items) { item in
                Button {
                    onSelect?()
                    withAnimation(.easeInOut(duration: 0.16)) {
                        selection = item
                    }
                } label: {
                    Text(title(item))
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(selection == item ? TokiColors.settingsCard : TokiColors.ink.opacity(0.65))
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(selection == item ? TokiColors.accent : Color.clear)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(title(item))
            }
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(TokiColors.ink.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
        )
    }
}

// MARK: - Media row

private struct MediaFileRow<Thumbnail: View>: View {
    let fileName: String
    let subtitle: String
    let hasFile: Bool
    let chooseTitle: String
    let chooseAction: () -> Void
    let clearAction: (() -> Void)?
    let testAction: (() -> Void)?
    let thumbnail: () -> Thumbnail

    init(
        fileName: String,
        subtitle: String,
        hasFile: Bool,
        chooseTitle: String,
        chooseAction: @escaping () -> Void,
        clearAction: (() -> Void)? = nil,
        testAction: (() -> Void)? = nil,
        @ViewBuilder thumbnail: @escaping () -> Thumbnail
    ) {
        self.fileName = fileName
        self.subtitle = subtitle
        self.hasFile = hasFile
        self.chooseTitle = chooseTitle
        self.chooseAction = chooseAction
        self.clearAction = clearAction
        self.testAction = testAction
        self.thumbnail = thumbnail
    }

    var body: some View {
        HStack(spacing: 12) {
            thumbnail()
                .frame(width: 42, height: 42)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(TokiColors.accent.opacity(0.08))
                )
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(fileName)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(TokiColors.ink)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Text(subtitle)
                    .font(.system(size: 10, weight: .regular, design: .rounded))
                    .foregroundStyle(hasFile ? TokiColors.mutedInk : TokiColors.warning)
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            if let testAction {
                Button(action: testAction) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(TokiColors.accent)
                        .frame(width: 27, height: 27)
                        .background(Circle().fill(TokiColors.accent.opacity(0.10)))
                        .overlay(Circle().strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Preview sound")
                .accessibilityLabel("Preview sound")
            }

            Button(chooseTitle, action: chooseAction)
                .buttonStyle(SmallOutlineButtonStyle())

            if let clearAction {
                Button(action: clearAction) {
                    Image(systemName: "xmark")
                        .font(.system(size: 7.5, weight: .bold))
                        .foregroundStyle(TokiColors.mutedInk)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(TokiColors.settingsBackground))
                        .overlay(Circle().strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Remove")
                .accessibilityLabel("Remove")
            }
        }
        .frame(minHeight: 46)
    }
}

private struct PhotoThumbnail: View {
    let url: URL?
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                placeholder
            }
        }
        .task(id: url) {
            image = nil
            guard let url else { return }
            image = NSImage(contentsOf: url)
        }
    }

    private var placeholder: some View {
        Image(systemName: "photo")
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(TokiColors.accentSoft)
    }
}

private struct MediaSymbolThumbnail: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(TokiColors.accentSoft)
    }
}

// MARK: - Button styles

private struct SmallOutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
            .foregroundStyle(TokiColors.accent)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                Capsule().fill(TokiColors.accent.opacity(configuration.isPressed ? 0.18 : 0.10))
            )
            .overlay(
                Capsule().strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
            )
            .contentShape(Capsule())
    }
}

// MARK: - Color presets

private enum ColorPreset: String, CaseIterable, Identifiable {
    case matcha
    case deep
    case moss
    case sage

    var id: String { rawValue }

    var title: String {
        switch self {
        case .matcha: return "Matcha"
        case .deep: return "Deep matcha"
        case .moss: return "Moss"
        case .sage: return "Sage"
        }
    }

    var color: Color {
        switch self {
        case .matcha: return Color(hex: 0x2F4635)
        case .deep: return Color(hex: 0x1C2A21)
        case .moss: return Color(hex: 0x425A45)
        case .sage: return Color(hex: 0x70896F)
        }
    }
}
