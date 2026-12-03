import SwiftUI
import AppKit

struct WidgetView: View {
    @ObservedObject var model: TokiModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let base = WidgetMetrics.base(for: model.presentation)
            let fitScale = min(size.width / base.width, size.height / base.height)
            let cornerRadius = WidgetMetrics.cornerRadius(for: model.presentation, scale: fitScale)
            let palette = model.palette(for: colorScheme)

            ZStack {
                WidgetBackground(model: model, size: size)

                if model.presentation == .full {
                    FullWidgetContent(model: model, scale: fitScale)
                } else {
                    MiniWidgetContent(model: model, scale: fitScale)
                }

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(palette.border, lineWidth: 1)
                    .allowsHitTesting(false)

                if model.presentation == .full {
                    ResizeGrip(model: model)
                        .frame(width: 14, height: 14)
                        .padding(.trailing, 6)
                        .padding(.bottom, 6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .background(
                HoverTrackingView { hovering in
                    model.isHovered = hovering
                }
            )
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .gesture(WindowDragGesture())
            .contextMenu {
                contextMenu
            }
        }
    }

    // MARK: - Context menu

    @ViewBuilder
    private var contextMenu: some View {
        Button(model.isRunning ? "Pause" : "Start") {
            model.toggle()
        }
        .disabled(model.celebration != nil)

        Button("Reset Timer") {
            model.reset()
        }

        Divider()

        Button(model.presentation == .full ? "Mini Widget" : "Full Widget") {
            model.togglePresentation()
        }

        ForEach(SessionMode.allCases) { mode in
            Toggle(
                isOn: Binding(
                    get: { model.mode == mode },
                    set: { isOn in
                        if isOn { model.select(mode) }
                    }
                )
            ) {
                Label(mode.menuTitle, systemImage: mode.symbol)
            }
        }

        Divider()

        Button(model.isAmbiencePlaying ? "Stop Focus Sound" : "Start Focus Sound") {
            model.toggleAmbience()
        }
        Button("Settings…") {
            post(.tokiOpenSettings)
        }
        Button("About toki") {
            post(.tokiOpenAbout)
        }

        Divider()

        Button("Reset Position") {
            post(.tokiResetPosition)
        }
        Button("Reset Size") {
            post(.tokiResetSize)
        }

        Divider()

        Button("Quit toki") {
            NSApp.terminate(nil)
        }
    }
}

// MARK: - Full widget

private struct FullWidgetContent: View {
    @ObservedObject var model: TokiModel
    let scale: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = model.palette(for: colorScheme)
        let accent = model.accentColors(for: colorScheme)

        VStack(spacing: 0) {
            header(palette: palette)

            Spacer(minLength: s(4))

            timerRow(palette: palette)

            Spacer(minLength: s(9))

            progressBar(palette: palette, accent: accent)
        }
        .padding(.horizontal, s(16))
        .padding(.top, s(14))
        .padding(.bottom, s(22))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func s(_ value: CGFloat) -> CGFloat {
        value * scale
    }

    // MARK: Header

    private func header(palette: TokiPalette) -> some View {
        HStack(spacing: s(7)) {
            FrogMark(height: s(22))
                .scaleEffect(model.celebration != nil ? 1.12 : 1)
                .rotationEffect(.degrees(model.celebration != nil ? 8 : 0))
                .animation(.spring(response: 0.35, dampingFraction: 0.5), value: model.celebration)

            VStack(alignment: .leading, spacing: -s(1)) {
                Text("toki")
                    .font(.system(size: s(16), weight: .semibold, design: .rounded))
                    .tracking(-0.2 * scale)
                    .foregroundStyle(palette.text)
                Text(model.mode.uiTitle.uppercased())
                    .font(.system(size: s(8), weight: .semibold, design: .rounded))
                    .tracking(1.1 * scale)
                    .foregroundStyle(palette.secondary)
            }

            Spacer(minLength: s(4))

            sessionDots(palette: palette)

            iconButton(
                symbol: "rectangle.compress.vertical",
                help: "Mini mode",
                palette: palette
            ) {
                model.togglePresentation()
            }

            iconButton(
                symbol: model.isAmbiencePlaying ? "speaker.wave.2.fill" : "speaker.slash.fill",
                help: model.isAmbiencePlaying ? "Stop focus sound" : "Play focus sound",
                palette: palette
            ) {
                model.toggleAmbience()
            }

            iconButton(
                symbol: "gearshape.fill",
                help: "Settings",
                palette: palette
            ) {
                post(.tokiOpenSettings)
            }
        }
    }

    private func sessionDots(palette: TokiPalette) -> some View {
        HStack(spacing: s(3.5)) {
            ForEach(0..<4, id: \.self) { index in
                Circle()
                    .fill(index < model.cyclePosition ? palette.text : palette.text.opacity(0.24))
                    .frame(width: s(5), height: s(5))
                    .overlay {
                        if model.mode == .focus && index == model.cyclePosition && model.cyclePosition < 4 {
                            Circle()
                                .strokeBorder(palette.text.opacity(0.9), lineWidth: max(0.8, s(0.9)))
                        }
                    }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.65), value: model.cyclePosition)
        .help("Focus sessions in this cycle")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(model.cyclePosition) of 4 focus sessions complete")
    }

    private func iconButton(
        symbol: String,
        help: String,
        palette: TokiPalette,
        tint: Color? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: s(8.5), weight: .semibold))
                .foregroundStyle(tint ?? palette.text.opacity(0.88))
                .frame(width: s(21), height: s(21))
                .background(Circle().fill(palette.softFill))
        }
        .buttonStyle(PressScaleButtonStyle())
        .help(help)
        .accessibilityLabel(help)
    }

    // MARK: Timer

    private func timerRow(palette: TokiPalette) -> some View {
        HStack(alignment: .center, spacing: s(8)) {
            VStack(alignment: .leading, spacing: 0) {
                Text(model.celebration?.title ?? model.displayTime)
                    .font(.system(size: timerFontSize * scale, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .tracking(-0.8 * scale)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(height: s(46), alignment: .leading)
                    .foregroundStyle(palette.text)
                    .contentTransition(.opacity)

                Button {
                    post(.tokiOpenSettings)
                } label: {
                    Text(model.celebration?.subtitle ?? "of \(model.totalMinutes) min")
                        .font(.system(size: s(10), weight: .medium, design: .rounded))
                        .foregroundStyle(palette.secondary)
                }
                .buttonStyle(.plain)
                .help("Change timer length")
            }
            .animation(.easeInOut(duration: 0.18), value: model.celebration)

            Spacer(minLength: s(2))

            resetButton(palette: palette)
            playButton(palette: palette)
        }
    }

    private var timerFontSize: CGFloat {
        model.celebration == nil ? 42 : 34
    }

    private func resetButton(palette: TokiPalette) -> some View {
        Button {
            model.reset()
        } label: {
            Image(systemName: "arrow.counterclockwise")
                .font(.system(size: s(11), weight: .semibold))
                .foregroundStyle(palette.text.opacity(0.9))
                .frame(width: s(28), height: s(28))
                .background(Circle().fill(palette.softFill))
        }
        .buttonStyle(PressScaleButtonStyle())
        .help("Reset timer")
        .accessibilityLabel("Reset timer")
    }

    private func playButton(palette: TokiPalette) -> some View {
        Button {
            model.toggle()
        } label: {
            ZStack {
                Circle()
                    .fill(palette.buttonFill)

                Image(systemName: model.isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: s(16), weight: .semibold))
                    .foregroundStyle(palette.buttonIcon)
                    .offset(x: model.isRunning ? 0 : s(1.5))
            }
            .frame(width: s(44), height: s(44))
            .shadow(color: Color.black.opacity(0.14), radius: s(4), x: 0, y: s(2))
        }
        .buttonStyle(PressScaleButtonStyle())
        .disabled(model.celebration != nil)
        .opacity(model.celebration != nil ? 0.65 : 1)
        .help(model.isRunning ? "Pause timer" : "Start timer")
        .accessibilityLabel(model.isRunning ? "Pause timer" : "Start timer")
    }

    // MARK: Progress

    private func progressBar(palette: TokiPalette, accent: (start: Color, end: Color)) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(palette.track)

                if model.progress > 0 {
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [accent.start, accent.end],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(s(7), proxy.size.width * model.progress))
                }
            }
        }
        .frame(height: s(7))
        .animation(.linear(duration: 0.22), value: model.progress)
        .help("Session progress")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Int((model.progress * 100).rounded())) percent complete")
    }
}

// MARK: - Mini widget

private struct MiniWidgetContent: View {
    @ObservedObject var model: TokiModel
    let scale: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = model.palette(for: colorScheme)
        let accent = model.accentColors(for: colorScheme)

        ZStack(alignment: .bottomLeading) {
            mascotPeek

            Group {
                if model.miniProgressStyle == .ring {
                    ringLayout(palette: palette, accent: accent)
                } else {
                    barLayout(palette: palette, accent: accent)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.linear(duration: 0.22), value: model.progress)
        .animation(.easeInOut(duration: 0.18), value: model.celebration)
    }

    // The frog peeks out of the bottom-left corner and is clipped by the widget mask.
    private var mascotPeek: some View {
        FrogMark(height: s(27))
            .opacity(0.92)
            .offset(x: -s(6), y: s(8))
            .allowsHitTesting(false)
    }

    // MARK: Layouts

    private func ringLayout(palette: TokiPalette, accent: (start: Color, end: Color)) -> some View {
        HStack(spacing: s(12)) {
            timerText(palette: palette)
            progressRing(palette: palette, accent: accent)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal, s(12))
        .padding(.vertical, s(6))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func barLayout(palette: TokiPalette, accent: (start: Color, end: Color)) -> some View {
        VStack(spacing: s(4)) {
            HStack(spacing: s(12)) {
                timerText(palette: palette)
                actionButton(palette: palette)
            }
            .frame(maxWidth: .infinity, alignment: .center)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(palette.track)

                    if model.progress > 0 {
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [accent.start, accent.end],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(s(4), proxy.size.width * model.progress))
                    }
                }
            }
            .frame(height: s(3))
        }
        .padding(.horizontal, s(12))
        .padding(.top, s(4))
        .padding(.bottom, s(8))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Elements

    private func timerText(palette: TokiPalette) -> some View {
        Text(model.celebration?.title ?? model.displayTime)
            .font(.system(size: s(24), weight: .semibold, design: .rounded))
            .monospacedDigit()
            .tracking(-0.6 * scale)
            .foregroundStyle(palette.text)
            .lineLimit(1)
            .minimumScaleFactor(0.62)
            .contentTransition(.opacity)
            .onTapGesture(count: 2) {
                model.setPresentation(.full)
            }
            .help("Double-click for the full widget")
    }

    private func progressRing(palette: TokiPalette, accent: (start: Color, end: Color)) -> some View {
        ZStack {
            Circle()
                .inset(by: s(1.5))
                .stroke(palette.track, style: StrokeStyle(lineWidth: s(2.4), lineCap: .round))

            if model.progress > 0 {
                Circle()
                    .inset(by: s(1.5))
                    .trim(from: 0, to: model.progress)
                    .stroke(
                        LinearGradient(
                            colors: [accent.start, accent.end],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        style: StrokeStyle(lineWidth: s(2.4), lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }

            actionButton(palette: palette)
        }
        .frame(width: s(38), height: s(38))
    }

    private func actionButton(palette: TokiPalette) -> some View {
        Button {
            model.toggle()
        } label: {
            ZStack {
                Circle()
                    .fill(palette.buttonFill)

                Image(systemName: model.isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: s(11), weight: .semibold))
                    .foregroundStyle(palette.buttonIcon)
                    .offset(x: model.isRunning ? 0 : s(1))
            }
            .frame(width: s(29), height: s(29))
            .shadow(color: Color.black.opacity(0.12), radius: s(3), x: 0, y: s(1))
        }
        .buttonStyle(PressScaleButtonStyle())
        .disabled(model.celebration != nil)
        .opacity(model.celebration != nil ? 0.65 : 1)
        .help(model.isRunning ? "Pause timer" : "Start timer")
        .accessibilityLabel(model.isRunning ? "Pause timer" : "Start timer")
    }

    private func s(_ value: CGFloat) -> CGFloat {
        value * scale
    }
}

// MARK: - Background

private struct WidgetBackground: View {
    @ObservedObject var model: TokiModel
    let size: CGSize
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            model.backgroundBaseColor(for: colorScheme)

            switch model.effectiveBackgroundStyle {
            case .photo:
                if let url = model.photoURL {
                    PhotoBackground(url: url)
                        .frame(width: size.width, height: size.height)
                }
            case .video:
                if let url = model.videoURL {
                    LoopingVideoBackground(url: url)
                        .frame(width: size.width, height: size.height)
                }
            case .color, .matcha:
                EmptyView()
            }

            if model.usesMediaBackground {
                Color(hex: 0x0C150F)
                    .opacity(0.48)

                LinearGradient(
                    colors: [
                        Color(hex: 0x0A120C).opacity(0.10),
                        Color(hex: 0x0A120C).opacity(0.38)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            RadialGradient(
                colors: [
                    Color.white.opacity(model.usesMediaBackground ? 0.05 : 0.10),
                    Color.white.opacity(0)
                ],
                center: .topLeading,
                startRadius: 2,
                endRadius: max(size.width, size.height) * 1.15
            )

            LinearGradient(
                colors: [Color.black.opacity(0), Color.black.opacity(0.10)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .frame(width: size.width, height: size.height)
    }
}

// MARK: - Resize grip

private struct ResizeDragStart {
    let size: CGSize
    let topLeft: NSPoint
}

private struct ResizeGrip: View {
    @ObservedObject var model: TokiModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var dragStart: ResizeDragStart?

    var body: some View {
        let palette = model.palette(for: colorScheme)

        Image(systemName: "arrow.down.right")
            .font(.system(size: 7.5, weight: .bold))
            .foregroundStyle(palette.text.opacity(model.isHovered ? 0.72 : 0.26))
            .frame(width: 14, height: 14)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { value in
                        guard let window = widgetWindow() else { return }

                        if dragStart == nil {
                            dragStart = ResizeDragStart(
                                size: window.frame.size,
                                topLeft: NSPoint(x: window.frame.minX, y: window.frame.maxY)
                            )
                        }
                        guard let start = dragStart else { return }

                        let aspect = WidgetMetrics.aspect(for: model.presentation)
                        let delta = max(value.translation.width, value.translation.height * aspect)
                        let range = WidgetMetrics.widthRange(for: model.presentation)
                        let width = min(max(start.size.width + delta, range.lowerBound), range.upperBound)
                        let newSize = WidgetMetrics.size(width: width, for: model.presentation)

                        var frame = NSRect(
                            x: start.topLeft.x,
                            y: start.topLeft.y - newSize.height,
                            width: newSize.width,
                            height: newSize.height
                        )

                        if let visible = (window.screen ?? NSScreen.main)?.visibleFrame {
                            frame.origin.x = min(max(frame.origin.x, visible.minX), visible.maxX - newSize.width)
                            frame.origin.y = min(max(frame.origin.y, visible.minY), visible.maxY - newSize.height)
                        }

                        window.setFrame(frame, display: true)
                    }
                    .onEnded { _ in
                        dragStart = nil
                    }
            )
            .help("Drag to resize")
            .accessibilityLabel("Resize widget")
    }

    private func widgetWindow() -> NSWindow? {
        NSApp.windows.first { $0 is TokiPanel }
    }
}

// MARK: - Notifications

func post(_ name: Notification.Name) {
    NotificationCenter.default.post(name: name, object: nil)
}
