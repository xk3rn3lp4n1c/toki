import SwiftUI
import AppKit

// MARK: - Color helpers

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }

    init?(hexString: String) {
        var value = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        guard value.count == 6, let hex = UInt32(value, radix: 16) else { return nil }
        self.init(hex: hex)
    }

    var hexString: String {
        guard let ns = NSColor(self).usingColorSpace(.sRGB) else { return "2F4635" }
        let red = Int((ns.redComponent * 255).rounded())
        let green = Int((ns.greenComponent * 255).rounded())
        let blue = Int((ns.blueComponent * 255).rounded())
        return String(format: "%02X%02X%02X", red, green, blue)
    }

    var isLightColor: Bool {
        guard let ns = NSColor(self).usingColorSpace(.sRGB) else { return false }
        let luminance = 0.2126 * ns.redComponent
            + 0.7152 * ns.greenComponent
            + 0.0722 * ns.blueComponent
        return luminance > 0.62
    }
}

// MARK: - Palette

enum TokiColors {
    // Fixed widget colors
    static let matcha = Color(hex: 0x2F4635)
    static let matchaLight = Color(hex: 0xE7EBDC)
    static let matchaDeep = Color(hex: 0x1C2A21)
    static let matchaDark = Color(hex: 0x223328)
    static let cream = Color(hex: 0xF2ECDD)
    static let creamDeep = Color(hex: 0xE4DBC7)
    static let inkFixed = Color(hex: 0x1E2B23)

    // Appearance-aware settings colors
    static let settingsBackground = adaptive(light: 0xF4F0E4, dark: 0x131A16)
    static let settingsCard = adaptive(light: 0xFBF8EF, dark: 0x1D2821)
    static let ink = adaptive(light: 0x1E2B23, dark: 0xF1ECDF)
    static let mutedInk = adaptive(light: 0x6E786C, dark: 0x9DAA9D)
    static let line = adaptive(light: 0xE1DAC9, dark: 0x2E3B32)
    static let warning = adaptive(light: 0xA15C3B, dark: 0xE0A07F)

    static let accent = adaptive(light: 0x2F4635, dark: 0xC9DDB2)
    static let accentSoft = adaptive(light: 0x5D7860, dark: 0xA9BEA2)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(
                srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

struct TokiPalette {
    let text: Color
    let secondary: Color
    let buttonFill: Color
    let buttonIcon: Color
    let softFill: Color
    let track: Color
    let border: Color

    static let dark = TokiPalette(
        text: TokiColors.cream,
        secondary: TokiColors.cream.opacity(0.62),
        buttonFill: TokiColors.cream,
        buttonIcon: TokiColors.matchaDark,
        softFill: Color.white.opacity(0.11),
        track: Color.white.opacity(0.17),
        border: Color.white.opacity(0.14)
    )

    static let light = TokiPalette(
        text: TokiColors.inkFixed,
        secondary: TokiColors.inkFixed.opacity(0.58),
        buttonFill: TokiColors.inkFixed,
        buttonIcon: Color(hex: 0xF8F4E9),
        softFill: Color.black.opacity(0.07),
        track: Color.black.opacity(0.12),
        border: Color.black.opacity(0.10)
    )

    static func forColor(_ color: Color) -> TokiPalette {
        color.isLightColor ? .light : .dark
    }
}

// MARK: - Mode accents

extension SessionMode {
    var uiTitle: String {
        switch self {
        case .focus: return "focus"
        case .shortBreak: return "short break"
        case .longBreak: return "long break"
        }
    }

    var menuTitle: String {
        switch self {
        case .focus: return "Focus"
        case .shortBreak: return "Short Break"
        case .longBreak: return "Long Break"
        }
    }

    var symbol: String {
        switch self {
        case .focus: return "scope"
        case .shortBreak: return "cup.and.saucer.fill"
        case .longBreak: return "moon.stars.fill"
        }
    }

    func accent(forLightBackground light: Bool) -> (start: Color, end: Color) {
        if light {
            switch self {
            case .focus:
                return (Color(hex: 0x66816A), Color(hex: 0x3B5942))
            case .shortBreak:
                return (Color(hex: 0xB08C52), Color(hex: 0x80643A))
            case .longBreak:
                return (Color(hex: 0x7D9C80), Color(hex: 0x54715A))
            }
        }

        switch self {
        case .focus:
            return (Color(hex: 0xDCE8C7), Color(hex: 0xA9C68F))
        case .shortBreak:
            return (Color(hex: 0xEFDFB4), Color(hex: 0xD7BD84))
        case .longBreak:
            return (Color(hex: 0xD2E2D2), Color(hex: 0xAAC6AE))
        }
    }
}

// MARK: - Metrics

enum WidgetMetrics {
    static let fullBase = CGSize(width: 300, height: 168)
    static let miniBase = CGSize(width: 158, height: 50)

    static let fullCorner: CGFloat = 26
    static let miniCorner: CGFloat = 14

    static let fullWidthRange: ClosedRange<CGFloat> = 240...480
    static let miniWidthRange: ClosedRange<CGFloat> = 132...260

    static func base(for presentation: WidgetPresentation) -> CGSize {
        presentation == .full ? fullBase : miniBase
    }

    static func aspect(for presentation: WidgetPresentation) -> CGFloat {
        let base = base(for: presentation)
        return base.width / base.height
    }

    static func size(width: CGFloat, for presentation: WidgetPresentation) -> CGSize {
        let aspect = aspect(for: presentation)
        return CGSize(width: width, height: width / aspect)
    }

    static func widthRange(for presentation: WidgetPresentation) -> ClosedRange<CGFloat> {
        presentation == .full ? fullWidthRange : miniWidthRange
    }

    static func defaultWidth(for presentation: WidgetPresentation) -> CGFloat {
        base(for: presentation).width
    }

    static func cornerRadius(for presentation: WidgetPresentation, scale: CGFloat) -> CGFloat {
        let base = presentation == .full ? fullCorner : miniCorner
        return max(8, base * scale)
    }
}

// MARK: - Interaction

struct PressScaleButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.9

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
