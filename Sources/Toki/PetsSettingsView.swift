import SwiftUI
import Combine

struct PetsSettingsView: View {
    @ObservedObject var model: TokiModel
    @Environment(\.colorScheme) private var colorScheme

    @State private var previewAnimation: PetAnimation = .walk
    @State private var previewFrame = 0
    @State private var previewClock: TimeInterval = 0
    @State private var showingColorPopover = false
    @State private var hexText = ""
    @State private var hexError = false

    private let previewTimer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    private var species: PetSpecies { model.petSpecies }
    private var coat: PetRGB { model.petCoatRGB(for: species) }
    private var coatHSB: (hue: Double, saturation: Double, brightness: Double) { coat.hsbComponents }
    private var coatBrightness: Binding<Double> {
        let hsb = coatHSB
        return Binding(
            get: { hsb.brightness },
            set: { value in
                let rgb = PetRGB.fromHSB(
                    hue: hsb.hue,
                    saturation: hsb.saturation,
                    brightness: max(0.1, value)
                )
                model.setPetCoat(rgb, for: species)
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            companionCard
            speciesSection
            sizeSection
            coatSection
            temperamentSection
            moodSection
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { syncHexText() }
        .onReceive(previewTimer) { _ in advancePreview() }
        .onChange(of: model.petSpecies) { _, _ in
            previewFrame = 0
            previewClock = 0
            syncHexText()
        }
        .onChange(of: model.petCoatHex(for: species)) { _, _ in
            syncHexText()
        }
        .onChange(of: previewAnimation) { _, _ in
            previewFrame = 0
            previewClock = 0
        }
    }

    // MARK: - Intro

    private var companionCard: some View {
        card {
            HStack(spacing: 14) {
                PetSpriteView(
                    frame: PetSpriteRenderer.frame(
                        species: species,
                        animation: .idle,
                        index: previewFrame % PetAnimation.idle.frameCount,
                        coat: coat
                    ),
                    palette: PetPalette(species: species, coat: coat),
                    pixelScale: 2
                )
                .frame(width: 64, height: 56)
                .padding(6)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(TokiColors.matchaDeep.opacity(0.08))
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text("A tiny companion")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(TokiColors.ink)
                    Text("Roams your widget, keeps you company, and reacts to the timer.")
                        .font(.system(size: 10.5, weight: .regular, design: .rounded))
                        .foregroundStyle(TokiColors.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Toggle("", isOn: $model.petEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tint(TokiColors.accent)
                    .accessibilityLabel("Show pet in widget")
                    .onChange(of: model.petEnabled) { _, isOn in
                        if isOn { model.performClickHaptic() }
                    }
            }
        }
    }

    // MARK: - Species

    private var speciesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                caption("Meet your companion")
                Spacer()
                Text(species.motto)
                    .font(.system(size: 9.5, weight: .regular, design: .rounded))
                    .foregroundStyle(TokiColors.mutedInk)
                    .lineLimit(1)
            }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 5),
                spacing: 7
            ) {
                ForEach(PetSpecies.allCases) { option in
                    speciesCard(option)
                }
            }

            footnote("\(species.title) \(species.movementTitle.lowercased()) across the widget and has a \(species.trickTitle.lowercased()) trick. Every companion comes with \(PetSpriteRenderer.totalFrameCount) unique hand-drawn frames.")
        }
    }

    private func speciesCard(_ option: PetSpecies) -> some View {
        let selected = option == species
        let palette = PetPalette(species: option, coat: model.petCoatRGB(for: option))
        return Button {
            model.performClickHaptic()
            model.petSpecies = option
        } label: {
            VStack(spacing: 3) {
                PetSpriteView(
                    frame: PetSpriteRenderer.frame(species: option, animation: .idle, index: 0, coat: model.petCoatRGB(for: option)),
                    palette: palette,
                    pixelScale: 1
                )
                .frame(height: 30)

                Text(option.title)
                    .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(selected ? TokiColors.accent : TokiColors.ink.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? TokiColors.accent.opacity(0.11) : TokiColors.ink.opacity(0.035))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(selected ? TokiColors.accent.opacity(0.6) : TokiColors.line.opacity(0.35), lineWidth: selected ? 1.2 : 1)
            )
        }
        .buttonStyle(.plain)
        .help("\(option.motto)  \(option.movementTitle) · \(option.trickTitle)")
        .accessibilityLabel(option.title)
    }

    // MARK: - Size

    private var sizeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            caption("Pet size")

            card {
                VStack(alignment: .leading, spacing: 13) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Full widget")
                                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                .foregroundStyle(TokiColors.ink)
                            Text("Roams along the bottom edge.")
                                .font(.system(size: 10, weight: .regular, design: .rounded))
                                .foregroundStyle(TokiColors.mutedInk)
                        }

                        Spacer(minLength: 8)

                        PetSizePicker(selection: $model.petFullSize)
                    }

                    divider

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Mini widget")
                                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                .foregroundStyle(TokiColors.ink)
                            Text("A smaller roaming buddy.")
                                .font(.system(size: 10, weight: .regular, design: .rounded))
                                .foregroundStyle(TokiColors.mutedInk)
                        }

                        Spacer(minLength: 8)

                        PetSizePicker(selection: $model.petMiniSize)
                    }

                    Text("The pet always renders behind the clock, controls, and progress line, so changing its size never moves the interface.")
                        .font(.system(size: 10.5, weight: .regular, design: .rounded))
                        .foregroundStyle(TokiColors.mutedInk)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - Coat

    private var coatSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                caption("Coat color")
                Spacer()
                if !model.isDefaultPetCoat(for: species) {
                    Button("Reset") {
                        model.performClickHaptic()
                        model.resetPetCoat(for: species)
                    }
                    .buttonStyle(PetSmallButtonStyle())
                }
            }

            card {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(model.petCoatColor(for: species))
                            .frame(width: 28, height: 28)
                            .overlay(Circle().strokeBorder(TokiColors.line.opacity(0.6), lineWidth: 1))

                        VStack(alignment: .leading, spacing: 1) {
                            Text(model.isDefaultPetCoat(for: species) ? "Default coat" : "Custom coat")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(TokiColors.ink)
                            Text("#\(model.petCoatHex(for: species))")
                                .font(.system(size: 10, weight: .regular, design: .monospaced))
                                .foregroundStyle(TokiColors.mutedInk)
                        }

                        Spacer(minLength: 8)

                        Text(model.isDefaultPetCoat(for: species) ? "ORIGINAL" : "EDITED")
                            .font(.system(size: 8, weight: .semibold, design: .rounded))
                            .tracking(0.9)
                            .foregroundStyle(TokiColors.mutedInk.opacity(0.75))
                    }

                    HStack(spacing: 8) {
                        ForEach(PetCoatPreset.allCases) { preset in
                            Button {
                                model.performClickHaptic()
                                model.setPetCoat(preset.rgb, for: species)
                            } label: {
                                Circle()
                                    .fill(preset.color)
                                    .frame(width: 23, height: 23)
                                    .overlay {
                                        Circle()
                                            .strokeBorder(TokiColors.ink.opacity(0.08), lineWidth: 1)
                                    }
                                    .overlay {
                                        Circle()
                                            .strokeBorder(Color.white.opacity(model.petCoatHex(for: species).uppercased() == preset.hex.uppercased() ? 1 : 0), lineWidth: 2)
                                    }
                            }
                            .buttonStyle(.plain)
                            .help(preset.title)
                            .accessibilityLabel(preset.title)
                        }

                        Spacer(minLength: 0)
                    }

                    divider

                    HStack(spacing: 8) {
                        Button {
                            showingColorPopover = true
                        } label: {
                            Label("More colors…", systemImage: "paintpalette.fill")
                        }
                        .buttonStyle(PetSmallButtonStyle())
                        .popover(isPresented: $showingColorPopover, arrowEdge: .bottom) {
                            colorPopover
                        }

                        Spacer(minLength: 4)

                        hexField
                    }

                    if hexError {
                        Text("Use 3 or 6 hex digits, like E6A35B.")
                            .font(.system(size: 9.5, weight: .regular, design: .rounded))
                            .foregroundStyle(TokiColors.warning)
                    }

                    Text("Colors are saved per animal, so every companion can keep its own look.")
                        .font(.system(size: 10, weight: .regular, design: .rounded))
                        .foregroundStyle(TokiColors.mutedInk)
                }
            }
        }
    }

    // MARK: - Temperament

    private var temperamentSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            caption("Energy")

            card {
                VStack(alignment: .leading, spacing: 11) {
                    HStack(spacing: 4) {
                        ForEach(PetTemperament.allCases) { option in
                            Button {
                                model.performClickHaptic()
                                model.petTemperament = option
                            } label: {
                                Text(option.title)
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(model.petTemperament == option ? TokiColors.settingsCard : TokiColors.ink.opacity(0.65))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 32)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(model.petTemperament == option ? TokiColors.accent : Color.clear)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(TokiColors.ink.opacity(0.05))
                    )

                    Text(temperamentNote)
                        .font(.system(size: 10, weight: .regular, design: .rounded))
                        .foregroundStyle(TokiColors.mutedInk)
                }
            }
        }
    }

    private var temperamentNote: String {
        switch model.petTemperament {
        case .calm: return "Slow wanders, longer rests, and rare tricks."
        case .playful: return "A curious pace with plenty of pauses and little tricks."
        case .zoomies: return "Fast little feet, more airtime, and show-off energy."
        }
    }

    // MARK: - Mood preview

    private var moodSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                caption("Mood check")
                Spacer()
                Text("\(previewAnimation.frameCount) frames")
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .foregroundStyle(TokiColors.mutedInk)
            }

            card {
                VStack(spacing: 12) {
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(moodStageGradient)

                        PetMoodSky(dark: colorScheme == .dark)

                        petStagePattern

                        VStack {
                            HStack {
                                Text(species.title.uppercased())
                                    .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                    .tracking(1.2)
                                    .foregroundStyle(stageLabelColor)
                                Spacer()
                                Text(previewAnimation.title.uppercased())
                                    .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                    .tracking(1.2)
                                    .foregroundStyle(stageLabelColor)
                            }
                            Spacer()
                        }
                        .padding(12)

                        PetSpriteView(
                            frame: PetSpriteRenderer.frame(
                                species: species,
                                animation: previewAnimation,
                                index: previewFrame % previewAnimation.frameCount,
                                coat: coat
                            ),
                            palette: PetPalette(species: species, coat: coat),
                            pixelScale: 3
                        )
                        .frame(width: 96, height: 84)
                        .padding(.bottom, 12)
                    }
                    .frame(height: 130)

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 3),
                        spacing: 5
                    ) {
                        ForEach(PetAnimation.allCases) { animation in
                            Button {
                                model.performClickHaptic()
                                previewAnimation = animation
                            } label: {
                                Text(animation.title)
                                    .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                                    .foregroundStyle(previewAnimation == animation ? TokiColors.settingsCard : TokiColors.ink.opacity(0.67))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 27)
                                    .background(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .fill(previewAnimation == animation ? TokiColors.accent : TokiColors.ink.opacity(0.045))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var moodStageGradient: LinearGradient {
        if colorScheme == .dark {
            return LinearGradient(
                colors: [
                    TokiColors.matchaDeep.opacity(0.96),
                    TokiColors.matcha.opacity(0.98)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }

        return LinearGradient(
            colors: [
                Color(hex: 0xF4F2E2),
                Color(hex: 0xE2E9D1),
                Color(hex: 0xCBD9B6)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var stageLabelColor: Color {
        colorScheme == .dark
            ? TokiColors.cream.opacity(0.55)
            : TokiColors.matcha.opacity(0.55)
    }

    private var petStagePattern: some View {
        Canvas { context, size in
            let dot = colorScheme == .dark
                ? Color.white.opacity(0.06)
                : TokiColors.matcha.opacity(0.10)
            for y in stride(from: 18.0, to: size.height, by: 18) {
                for x in stride(from: 18.0, to: size.width, by: 18) {
                    context.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: 1.5, height: 1.5)),
                        with: .color(dot)
                    )
                }
            }
            var floor = Path()
            floor.move(to: CGPoint(x: 0, y: size.height - 18))
            floor.addLine(to: CGPoint(x: size.width, y: size.height - 18))
            context.stroke(
                floor,
                with: .color(colorScheme == .dark ? Color.white.opacity(0.10) : TokiColors.matcha.opacity(0.16)),
                lineWidth: 1
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .allowsHitTesting(false)
    }

    // MARK: - Color field

    private var hexField: some View {
        HStack(spacing: 5) {
            Text("#")
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(TokiColors.mutedInk)

            TextField("RRGGBB", text: $hexText)
                .textFieldStyle(.plain)
                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(TokiColors.ink)
                .frame(width: 58)
                .onSubmit { applyHexText() }

            Button {
                applyHexText()
            } label: {
                Image(systemName: "checkmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(TokiColors.settingsCard)
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(TokiColors.accent))
            }
            .buttonStyle(.plain)
            .help("Apply hex color")
            .accessibilityLabel("Apply hex color")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(TokiColors.settingsBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(hexError ? TokiColors.warning.opacity(0.7) : TokiColors.line.opacity(0.4), lineWidth: 1)
        )
    }

    private var colorPopover: some View {
        VStack(spacing: 14) {
            HStack(spacing: 9) {
                Circle()
                    .fill(model.petCoatColor(for: species))
                    .frame(width: 25, height: 25)
                    .overlay(Circle().strokeBorder(TokiColors.line.opacity(0.6), lineWidth: 1))

                VStack(alignment: .leading, spacing: 1) {
                    Text("Custom color")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(TokiColors.ink)
                    Text("#\(model.petCoatHex(for: species))")
                        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                        .foregroundStyle(TokiColors.mutedInk)
                }

                Spacer(minLength: 4)

                Button("Done") {
                    showingColorPopover = false
                }
                .buttonStyle(PetSmallButtonStyle())
            }

            PetColorWheel(coat: coat) { rgb in
                model.setPetCoat(rgb, for: species)
            }
            .frame(width: 200, height: 200)

            VStack(spacing: 7) {
                HStack(spacing: 6) {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(TokiColors.accentSoft)
                    Text("Brightness")
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(TokiColors.ink)
                    Spacer(minLength: 2)
                    Text("\(Int((coatHSB.brightness * 100).rounded()))%")
                        .font(.system(size: 10, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(TokiColors.mutedInk)
                }

                Slider(value: coatBrightness, in: 0.1...1.0)
                    .tint(model.petCoatColor(for: species))
            }

            HStack(spacing: 6) {
                Text("Hue \(Int((coatHSB.hue * 360).rounded()))°  ·  Sat \(Int((coatHSB.saturation * 100).rounded()))%")
                    .font(.system(size: 9, weight: .regular, design: .monospaced))
                    .foregroundStyle(TokiColors.mutedInk.opacity(0.9))

                Spacer(minLength: 4)

                Button("Default") {
                    model.resetPetCoat(for: species)
                }
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .foregroundStyle(TokiColors.accent)
                .buttonStyle(.plain)
                .disabled(model.isDefaultPetCoat(for: species))
                .opacity(model.isDefaultPetCoat(for: species) ? 0.4 : 1)
            }
        }
        .padding(18)
        .frame(width: 268)
    }

    private func syncHexText() {
        let hex = model.petCoatHex(for: species).uppercased()
        if hexText != hex {
            hexText = hex
        }
        if hexError {
            hexError = false
        }
    }

    private func applyHexText() {
        var value = hexText.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if value.hasPrefix("#") {
            value.removeFirst()
        }
        if value.count == 3 {
            value = value.map { "\($0)\($0)" }.joined()
        }
        guard value.count == 6, value.allSatisfy({ $0.isHexDigit }) else {
            hexError = true
            return
        }
        guard let rgb = PetRGB(hexString: value) else {
            hexError = true
            return
        }
        hexText = value
        hexError = false
        model.setPetCoat(rgb, for: species)
    }

    // MARK: - Animation ticker

    private func advancePreview() {
        let duration = PetSpriteRenderer.frameDuration(species: species, animation: previewAnimation)
        previewClock += 0.1
        guard previewClock >= duration else { return }
        previewClock = 0
        previewFrame = (previewFrame + 1) % previewAnimation.frameCount
    }

    // MARK: - Building blocks

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(15)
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
}

// MARK: - Mood stage sky

private struct PetMoodSky: View {
    let dark: Bool

    var body: some View {
        GeometryReader { proxy in
            let scale = max(2, proxy.size.width / 105)
            Canvas { context, size in
                let cloudInk = dark
                    ? Color(hex: 0xDDE7D1).opacity(0.17)
                    : Color.white.opacity(0.58)
                let cloudShade = dark
                    ? Color(hex: 0xAFC8A2).opacity(0.11)
                    : Color(hex: 0x9FB68A).opacity(0.16)

                func cloud(at x: CGFloat, _ y: CGFloat, size cloudSize: CGFloat) {
                    let unit = cloudSize / 7
                    let blocks: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                        (1, 2, 5, 2),
                        (2, 1, 3, 1),
                        (0, 3, 7, 1),
                        (2, 4, 3, 1)
                    ]
                    for block in blocks {
                        let rect = CGRect(
                            x: x + block.0 * unit,
                            y: y + block.1 * unit,
                            width: block.2 * unit,
                            height: block.3 * unit
                        )
                        context.fill(Path(rect), with: .color(cloudInk))
                    }
                    context.fill(
                        Path(CGRect(
                            x: x + 1.2 * unit,
                            y: y + 3.7 * unit,
                            width: 4.6 * unit,
                            height: 0.7 * unit
                        )),
                        with: .color(cloudShade)
                    )
                }

                cloud(at: scale * 5, size.height * 0.22, size: scale * 8)
                cloud(at: size.width - scale * 26, size.height * 0.36, size: scale * 11)
                cloud(at: size.width * 0.42, size.height * 0.12, size: scale * 6)
            }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Size picker

private struct PetSizePicker: View {
    @Binding var selection: PetWidgetSize

    var body: some View {
        HStack(spacing: 3) {
            ForEach(PetWidgetSize.allCases) { size in
                Button {
                    selection = size
                } label: {
                    Text(size.title)
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(selection == size ? TokiColors.settingsCard : TokiColors.ink.opacity(0.65))
                        .frame(width: 48, height: 26)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(selection == size ? TokiColors.accent : Color.clear)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(size.title)
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(TokiColors.ink.opacity(0.05))
        )
    }
}

// MARK: - Color wheel

struct PetColorWheel: View {
    let coat: PetRGB
    let onChange: (PetRGB) -> Void

    private let hueColors: [Color] = [
        Color(red: 1, green: 0, blue: 0),
        Color(red: 1, green: 1, blue: 0),
        Color(red: 0, green: 1, blue: 0),
        Color(red: 0, green: 1, blue: 1),
        Color(red: 0, green: 0, blue: 1),
        Color(red: 1, green: 0, blue: 1),
        Color(red: 1, green: 0, blue: 0)
    ]

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let center = CGPoint(x: proxy.size.width / 2, y: proxy.size.height / 2)
            let maxRadius = max(1, side / 2 - 8)
            let hsb = coat.hsbComponents
            let angle = hsb.hue * .pi * 2
            let indicatorRadius = maxRadius * hsb.saturation
            let indicator = CGPoint(
                x: center.x + cos(angle) * indicatorRadius,
                y: center.y + sin(angle) * indicatorRadius
            )

            ZStack {
                Circle()
                    .fill(
                        AngularGradient(
                            colors: hueColors,
                            center: .center,
                            startAngle: .degrees(0),
                            endAngle: .degrees(360)
                        )
                    )

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.white, .white.opacity(0)],
                            center: .center,
                            startRadius: 0,
                            endRadius: maxRadius
                        )
                    )

                Circle()
                    .strokeBorder(Color.black.opacity(0.12), lineWidth: 1)

                Circle()
                    .fill(modelColor)
                    .frame(width: 15, height: 15)
                    .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
                    .overlay(Circle().strokeBorder(Color.black.opacity(0.22), lineWidth: 0.5))
                    .position(indicator)
            }
            .frame(width: side, height: side)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in
                        update(at: value.location, center: center, maxRadius: maxRadius, brightness: hsb.brightness)
                    }
            )
            .help("Drag to choose a hue and saturation")
            .accessibilityLabel("Coat color wheel")
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private var modelColor: Color {
        Color(
            .sRGB,
            red: Double(coat.r) / 255,
            green: Double(coat.g) / 255,
            blue: Double(coat.b) / 255,
            opacity: 1
        )
    }

    private func update(at point: CGPoint, center: CGPoint, maxRadius: CGFloat, brightness: Double) {
        let dx = Double(point.x - center.x)
        let dy = Double(point.y - center.y)
        let distance = min(Double(maxRadius), hypot(dx, dy))
        var hue = atan2(dy, dx) / (.pi * 2)
        if hue < 0 { hue += 1 }
        let saturation = distance / Double(maxRadius)
        onChange(
            PetRGB.fromHSB(
                hue: hue,
                saturation: saturation,
                brightness: max(0.1, brightness)
            )
        )
    }
}

// MARK: - Coat presets

private enum PetCoatPreset: String, CaseIterable, Identifiable {
    case tangerine
    case cocoa
    case cream
    case moss
    case slate
    case rose
    case sky
    case butter

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tangerine: return "Tangerine"
        case .cocoa: return "Cocoa"
        case .cream: return "Cream"
        case .moss: return "Moss"
        case .slate: return "Slate"
        case .rose: return "Rose"
        case .sky: return "Sky"
        case .butter: return "Butter"
        }
    }

    var hex: String {
        switch self {
        case .tangerine: return "E6A35B"
        case .cocoa: return "9B6A4C"
        case .cream: return "DCCDB6"
        case .moss: return "8FBE68"
        case .slate: return "7C8A9A"
        case .rose: return "E99CB2"
        case .sky: return "8EBAD1"
        case .butter: return "EBCB65"
        }
    }

    var rgb: PetRGB {
        PetRGB(hexString: hex) ?? PetRGB(hex: 0xE6A35B)
    }

    var color: Color {
        Color(hexString: hex) ?? .gray
    }
}

// MARK: - Button style

private struct PetSmallButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
            .foregroundStyle(TokiColors.accent)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule().fill(TokiColors.accent.opacity(configuration.isPressed ? 0.18 : 0.10))
            )
            .overlay(
                Capsule().strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
            )
            .contentShape(Capsule())
    }
}
