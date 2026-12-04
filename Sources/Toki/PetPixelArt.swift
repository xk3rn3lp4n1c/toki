import Foundation

// A tiny, dependency-free pixel-art engine for toki's widget companions.
// Every animal is drawn from the same 32 x 28 grid so all 320 frames (10
// animals x 32 frames) share a crisp, consistent little silhouette.

// MARK: - Color

struct PetRGB: Hashable {
    var r: UInt8
    var g: UInt8
    var b: UInt8
    var a: UInt8

    init(_ r: UInt8, _ g: UInt8, _ b: UInt8, a: UInt8 = 255) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    init(hex: UInt32, alpha: UInt8 = 255) {
        self.init(
            UInt8((hex >> 16) & 0xFF),
            UInt8((hex >> 8) & 0xFF),
            UInt8(hex & 0xFF),
            a: alpha
        )
    }

    init?(hexString: String) {
        var value = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") { value.removeFirst() }
        guard value.count == 6, let raw = UInt32(value, radix: 16) else { return nil }
        self.init(hex: raw)
    }

    var hexString: String {
        String(format: "%02X%02X%02X", r, g, b)
    }

    func mixed(with other: PetRGB, amount: Double) -> PetRGB {
        let t = min(1, max(0, amount))
        func mix(_ lhs: UInt8, _ rhs: UInt8) -> UInt8 {
            UInt8((Double(lhs) * (1 - t) + Double(rhs) * t).rounded())
        }
        return PetRGB(
            mix(r, other.r),
            mix(g, other.g),
            mix(b, other.b),
            a: mix(a, other.a)
        )
    }

    static let black = PetRGB(15, 15, 14)
    static let white = PetRGB(255, 253, 246)
}

// MARK: - HSB helpers

extension PetRGB {
    var hsbComponents: (hue: Double, saturation: Double, brightness: Double) {
        let r = Double(self.r) / 255
        let g = Double(self.g) / 255
        let b = Double(self.b) / 255
        let maximum = max(r, g, b)
        let minimum = min(r, g, b)
        let delta = maximum - minimum
        let brightness = maximum
        let saturation = maximum == 0 ? 0 : delta / maximum

        var hue = 0.0
        if delta > 0 {
            if maximum == r {
                hue = ((g - b) / delta).truncatingRemainder(dividingBy: 6)
            } else if maximum == g {
                hue = ((b - r) / delta) + 2
            } else {
                hue = ((r - g) / delta) + 4
            }
            hue /= 6
            if hue < 0 { hue += 1 }
        }
        return (hue, saturation, brightness)
    }

    static func fromHSB(hue: Double, saturation: Double, brightness: Double) -> PetRGB {
        let h = hue - floor(hue)
        let s = min(1, max(0, saturation))
        let v = min(1, max(0, brightness))
        let sector = h * 6
        let index = Int(floor(sector)) % 6
        let fraction = sector - floor(sector)
        let p = v * (1 - s)
        let q = v * (1 - s * fraction)
        let t = v * (1 - s * (1 - fraction))

        let rgb: (Double, Double, Double)
        switch index {
        case 0: rgb = (v, t, p)
        case 1: rgb = (q, v, p)
        case 2: rgb = (p, v, t)
        case 3: rgb = (p, q, v)
        case 4: rgb = (t, p, v)
        default: rgb = (v, p, q)
        }

        func byte(_ value: Double) -> UInt8 {
            UInt8((min(1, max(0, value)) * 255).rounded())
        }
        return PetRGB(byte(rgb.0), byte(rgb.1), byte(rgb.2))
    }
}

// MARK: - Species

enum PetSpecies: String, CaseIterable, Identifiable, Hashable {
    case cat
    case corgi
    case frog
    case capybara
    case penguin
    case fox
    case duck
    case axolotl
    case raccoon
    case hamster

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cat: return "Cat"
        case .corgi: return "Corgi"
        case .frog: return "Frog"
        case .capybara: return "Capybara"
        case .penguin: return "Penguin"
        case .fox: return "Fox"
        case .duck: return "Duck"
        case .axolotl: return "Axolotl"
        case .raccoon: return "Raccoon"
        case .hamster: return "Hamster"
        }
    }

    var motto: String {
        switch self {
        case .cat: return "Soft paws, sharp focus."
        case .corgi: return "Small legs, big feelings."
        case .frog: return "A little hop between tasks."
        case .capybara: return "Unbothered. Moisturized."
        case .penguin: return "Official break-time waddler."
        case .fox: return "Quick paws, quicker ideas."
        case .duck: return "Paddle first, worry later."
        case .axolotl: return "Smiles in slow motion."
        case .raccoon: return "Chief midnight snack inspector."
        case .hamster: return "Cheeks full of good intentions."
        }
    }

    var defaultCoat: PetRGB {
        switch self {
        case .cat: return PetRGB(hex: 0xE6A35B)
        case .corgi: return PetRGB(hex: 0xD9823E)
        case .frog: return PetRGB(hex: 0x8FBE68)
        case .capybara: return PetRGB(hex: 0xA97A52)
        case .penguin: return PetRGB(hex: 0x3E4D66)
        case .fox: return PetRGB(hex: 0xDD6E3E)
        case .duck: return PetRGB(hex: 0xF2C94C)
        case .axolotl: return PetRGB(hex: 0xF19AB7)
        case .raccoon: return PetRGB(hex: 0x8B9099)
        case .hamster: return PetRGB(hex: 0xE7B86A)
        }
    }

    var movementTitle: String {
        switch self {
        case .cat: return "Prowls"
        case .corgi: return "Trots"
        case .frog: return "Hops"
        case .capybara: return "Plods"
        case .penguin: return "Waddles"
        case .fox: return "Prances"
        case .duck: return "Waddles"
        case .axolotl: return "Drifts"
        case .raccoon: return "Sneaks"
        case .hamster: return "Scurries"
        }
    }

    var trickTitle: String {
        switch self {
        case .cat: return "Pounce"
        case .corgi: return "Zoomies"
        case .frog: return "Big leap"
        case .capybara: return "Mud bath"
        case .penguin: return "Belly slide"
        case .fox: return "Pounce"
        case .duck: return "Wing flap"
        case .axolotl: return "Bubble spin"
        case .raccoon: return "Sneak dash"
        case .hamster: return "Roll"
        }
    }

    var gait: PetGait {
        switch self {
        case .cat: return .prowl
        case .corgi: return .trot
        case .frog: return .hop
        case .capybara: return .plod
        case .penguin: return .waddle
        case .fox: return .prance
        case .duck: return .waddle
        case .axolotl: return .swim
        case .raccoon: return .sneak
        case .hamster: return .scurry
        }
    }

    var trick: PetTrick {
        switch self {
        case .cat, .fox: return .pounce
        case .corgi: return .zoomies
        case .frog: return .leap
        case .capybara: return .mudBath
        case .penguin: return .bellySlide
        case .duck: return .flap
        case .axolotl: return .bubbleSpin
        case .raccoon: return .sneakDash
        case .hamster: return .roll
        }
    }

    /// Roaming speed in points per second at the base widget size.
    var roamSpeed: Double {
        switch self {
        case .cat: return 9
        case .corgi: return 15
        case .frog: return 12
        case .capybara: return 5
        case .penguin: return 8
        case .fox: return 14
        case .duck: return 8.5
        case .axolotl: return 6.5
        case .raccoon: return 16
        case .hamster: return 22
        }
    }

    var walkFrameDuration: Double {
        switch self {
        case .capybara: return 0.18
        case .frog: return 0.15
        case .axolotl: return 0.18
        case .hamster: return 0.075
        case .raccoon: return 0.09
        default: return 0.11
        }
    }

    var accent: PetRGB {
        switch self {
        case .cat: return PetRGB(hex: 0xE88C9B)
        case .corgi: return PetRGB(hex: 0xF0A7A0)
        case .frog: return PetRGB(hex: 0xE79AA2)
        case .capybara: return PetRGB(hex: 0x6B4B34)
        case .penguin: return PetRGB(hex: 0xE89B3C)
        case .fox: return PetRGB(hex: 0xD95A6B)
        case .duck: return PetRGB(hex: 0xE9963A)
        case .axolotl: return PetRGB(hex: 0xEE7DA4)
        case .raccoon: return PetRGB(hex: 0xEFE6D2)
        case .hamster: return PetRGB(hex: 0xF0B9AE)
        }
    }

    var accentDark: PetRGB {
        switch self {
        case .cat: return PetRGB(hex: 0xB85D6D)
        case .corgi: return PetRGB(hex: 0x7A4A32)
        case .frog: return PetRGB(hex: 0x5E8E4C)
        case .capybara: return PetRGB(hex: 0x8A633F)
        case .penguin: return PetRGB(hex: 0xC77A26)
        case .fox: return PetRGB(hex: 0x3C3431)
        case .duck: return PetRGB(hex: 0xC57424)
        case .axolotl: return PetRGB(hex: 0xC7507D)
        case .raccoon: return PetRGB(hex: 0x3D3A3A)
        case .hamster: return PetRGB(hex: 0xA9773F)
        }
    }

    var belly: PetRGB {
        switch self {
        case .cat: return PetRGB(hex: 0xF7E8D2)
        case .corgi: return PetRGB(hex: 0xFFF7E8)
        case .frog: return PetRGB(hex: 0xF0E7C8)
        case .capybara: return PetRGB(hex: 0xDDBB92)
        case .penguin: return PetRGB(hex: 0xF6F0E4)
        case .fox: return PetRGB(hex: 0xFBF1DF)
        case .duck: return PetRGB(hex: 0xFBE9A9)
        case .axolotl: return PetRGB(hex: 0xFBE3EC)
        case .raccoon: return PetRGB(hex: 0xDCD7CC)
        case .hamster: return PetRGB(hex: 0xF7E4C2)
        }
    }
}

enum PetWidgetSize: String, CaseIterable, Identifiable {
    case small
    case medium
    case large

    var id: String { rawValue }

    var title: String {
        switch self {
        case .small: return "Small"
        case .medium: return "Medium"
        case .large: return "Large"
        }
    }

    var fullScale: CGFloat {
        switch self {
        case .small: return 0.75
        case .medium: return 1
        case .large: return 1.5
        }
    }

    var miniScale: CGFloat {
        switch self {
        case .small: return 0.5
        case .medium: return 0.75
        case .large: return 1
        }
    }
}

enum PetGait {
    case prowl
    case trot
    case hop
    case plod
    case waddle
    case prance
    case swim
    case sneak
    case scurry
}

enum PetTrick {
    case pounce
    case zoomies
    case leap
    case mudBath
    case bellySlide
    case flap
    case bubbleSpin
    case sneakDash
    case roll
}

enum PetTemperament: String, CaseIterable, Identifiable {
    case calm
    case playful
    case zoomies

    var id: String { rawValue }

    var title: String {
        switch self {
        case .calm: return "Calm"
        case .playful: return "Playful"
        case .zoomies: return "Zoomies"
        }
    }

    var speedMultiplier: Double {
        switch self {
        case .calm: return 0.7
        case .playful: return 1
        case .zoomies: return 1.5
        }
    }

    var trickChance: Double {
        switch self {
        case .calm: return 0.06
        case .playful: return 0.16
        case .zoomies: return 0.3
        }
    }

    var pauseChance: Double {
        switch self {
        case .calm: return 0.34
        case .playful: return 0.22
        case .zoomies: return 0.1
        }
    }
}

// MARK: - Animations

enum PetAnimation: String, CaseIterable, Identifiable {
    case idle
    case walk
    case happy
    case sad
    case angry
    case tired
    case sleep
    case trick
    case curious

    var id: String { rawValue }

    var title: String {
        switch self {
        case .idle: return "Idle"
        case .walk: return "Roam"
        case .happy: return "Happy"
        case .sad: return "Sad"
        case .angry: return "Angry"
        case .tired: return "Tired"
        case .sleep: return "Sleep"
        case .trick: return "Trick"
        case .curious: return "Curious"
        }
    }

    var frameCount: Int {
        switch self {
        case .idle: return 4
        case .walk: return 6
        case .happy: return 4
        case .sad: return 3
        case .angry: return 3
        case .tired: return 3
        case .sleep: return 2
        case .trick: return 4
        case .curious: return 3
        }
    }

    var baseFrameDuration: TimeInterval {
        switch self {
        case .idle: return 0.38
        case .walk: return 0.11
        case .happy: return 0.13
        case .sad: return 0.42
        case .angry: return 0.12
        case .tired: return 0.5
        case .sleep: return 0.9
        case .trick: return 0.14
        case .curious: return 0.4
        }
    }

    var loops: Bool {
        switch self {
        case .happy, .sad, .angry, .tired, .trick, .curious: return false
        default: return true
        }
    }
}

// MARK: - Ink

enum PetInk: UInt8 {
    case clear
    case outline
    case body
    case shade
    case light
    case belly
    case accent
    case accentDark
    case eye
    case glint
    case blush
    case dark
    case red
    case blue
    case gold
    case white
    case shadow
}

struct PetPalette {
    let species: PetSpecies
    let coat: PetRGB

    var outline: PetRGB { coat.mixed(with: .black, amount: 0.66) }
    var shade: PetRGB { coat.mixed(with: .black, amount: 0.17) }
    var light: PetRGB { coat.mixed(with: .white, amount: 0.24) }

    func color(for ink: PetInk) -> PetRGB? {
        switch ink {
        case .clear: return nil
        case .outline: return outline
        case .body: return coat
        case .shade: return shade
        case .light: return light
        case .belly: return species.belly
        case .accent: return species.accent
        case .accentDark: return species.accentDark
        case .eye: return PetRGB(hex: 0x2A2320)
        case .glint: return PetRGB(hex: 0xFFFDF6)
        case .blush: return PetRGB(hex: 0xF39AA0)
        case .dark: return PetRGB(hex: 0x3B332D)
        case .red: return PetRGB(hex: 0xD95A55)
        case .blue: return PetRGB(hex: 0x7FB9D8)
        case .gold: return PetRGB(hex: 0xEFC85B)
        case .white: return PetRGB(hex: 0xFFFBF0)
        case .shadow: return PetRGB(0, 0, 0, a: 36)
        }
    }
}

// MARK: - Frame

struct PetFrame {
    static let width = 32
    static let height = 28

    let width: Int
    let height: Int
    var pixels: [PetInk]

    init(width: Int = PetFrame.width, height: Int = PetFrame.height) {
        self.width = width
        self.height = height
        self.pixels = Array(repeating: .clear, count: width * height)
    }

    init(width: Int, height: Int, pixels: [PetInk]) {
        self.width = width
        self.height = height
        self.pixels = pixels
    }

    func ink(x: Int, y: Int) -> PetInk {
        guard x >= 0, x < width, y >= 0, y < height else { return .clear }
        return pixels[y * width + x]
    }
}

private struct PetCanvas {
    let width = PetFrame.width
    let height = PetFrame.height
    var pixels: [PetInk] = Array(repeating: .clear, count: PetFrame.width * PetFrame.height)

    mutating func set(_ x: Int, _ y: Int, _ ink: PetInk) {
        guard x >= 0, x < width, y >= 0, y < height, ink != .clear else { return }
        pixels[y * width + x] = ink
    }

    mutating func clear(_ x: Int, _ y: Int) {
        guard x >= 0, x < width, y >= 0, y < height else { return }
        pixels[y * width + x] = .clear
    }

    func ink(_ x: Int, _ y: Int) -> PetInk {
        guard x >= 0, x < width, y >= 0, y < height else { return .clear }
        return pixels[y * width + x]
    }

    mutating func fillRect(x: Int, y: Int, width w: Int, height h: Int, ink: PetInk) {
        guard w > 0, h > 0 else { return }
        for yy in y..<(y + h) {
            for xx in x..<(x + w) {
                set(xx, yy, ink)
            }
        }
    }

    mutating func outlineRect(x: Int, y: Int, width w: Int, height h: Int, ink: PetInk = .outline) {
        guard w > 0, h > 0 else { return }
        fillRect(x: x, y: y, width: w, height: 1, ink: ink)
        fillRect(x: x, y: y + h - 1, width: w, height: 1, ink: ink)
        fillRect(x: x, y: y, width: 1, height: h, ink: ink)
        fillRect(x: x + w - 1, y: y, width: 1, height: h, ink: ink)
    }

    mutating func fillEllipse(
        cx: Double,
        cy: Double,
        rx: Double,
        ry: Double,
        ink: PetInk,
        outline: Bool = false,
        outlineInk: PetInk = .outline
    ) {
        if outline {
            ellipsePass(cx: cx, cy: cy, rx: rx + 0.92, ry: ry + 0.92, ink: outlineInk)
        }
        ellipsePass(cx: cx, cy: cy, rx: rx, ry: ry, ink: ink)
    }

    private mutating func ellipsePass(cx: Double, cy: Double, rx: Double, ry: Double, ink: PetInk) {
        guard rx > 0, ry > 0 else { return }
        let minX = max(0, Int(floor(cx - rx)))
        let maxX = min(width - 1, Int(ceil(cx + rx)))
        let minY = max(0, Int(floor(cy - ry)))
        let maxY = min(height - 1, Int(ceil(cy + ry)))
        guard minX <= maxX, minY <= maxY else { return }

        for y in minY...maxY {
            let dy = (Double(y) + 0.5 - cy) / ry
            for x in minX...maxX {
                let dx = (Double(x) + 0.5 - cx) / rx
                if dx * dx + dy * dy <= 1 {
                    set(x, y, ink)
                }
            }
        }
    }

    mutating func tint(
        _ target: PetInk,
        to replacement: PetInk,
        cx: Double,
        cy: Double,
        rx: Double,
        ry: Double,
        parity: Int? = nil
    ) {
        let minX = max(0, Int(floor(cx - rx)))
        let maxX = min(width - 1, Int(ceil(cx + rx)))
        let minY = max(0, Int(floor(cy - ry)))
        let maxY = min(height - 1, Int(ceil(cy + ry)))
        guard minX <= maxX, minY <= maxY else { return }

        for y in minY...maxY {
            let dy = (Double(y) + 0.5 - cy) / ry
            for x in minX...maxX {
                let dx = (Double(x) + 0.5 - cx) / rx
                guard dx * dx + dy * dy <= 1, ink(x, y) == target else { continue }
                if let parity, (x + y) % 2 != parity { continue }
                set(x, y, replacement)
            }
        }
    }

    mutating func fillTriangle(
        _ a: PetPoint,
        _ b: PetPoint,
        _ c: PetPoint,
        ink: PetInk,
        outline: Bool = false,
        outlineInk: PetInk = .outline
    ) {
        if outline {
            let o = 0.85
            trianglePass(
                PetPoint(a.x - o, a.y - o),
                PetPoint(b.x + o * sign(b.x - a.x), b.y - o),
                PetPoint(c.x + o * sign(c.x - a.x), c.y + o),
                ink: outlineInk
            )
            // A second enlarged pass catches the third edge and makes ears chunky.
            trianglePass(
                PetPoint(a.x, a.y - 0.9),
                PetPoint(b.x - 0.9 * sign(b.x - a.x), b.y),
                PetPoint(c.x + 0.9, c.y),
                ink: outlineInk
            )
        }
        trianglePass(a, b, c, ink: ink)
    }

    private func sign(_ value: Double) -> Double {
        value < 0 ? -1 : 1
    }

    private mutating func trianglePass(_ a: PetPoint, _ b: PetPoint, _ c: PetPoint, ink: PetInk) {
        let minX = max(0, Int(floor(min(a.x, b.x, c.x))))
        let maxX = min(width - 1, Int(ceil(max(a.x, b.x, c.x))))
        let minY = max(0, Int(floor(min(a.y, b.y, c.y))))
        let maxY = min(height - 1, Int(ceil(max(a.y, b.y, c.y))))
        guard minX <= maxX, minY <= maxY else { return }

        func edge(_ p: PetPoint, _ q: PetPoint, _ px: Double, _ py: Double) -> Double {
            (px - p.x) * (q.y - p.y) - (py - p.y) * (q.x - p.x)
        }

        for y in minY...maxY {
            for x in minX...maxX {
                let px = Double(x) + 0.5
                let py = Double(y) + 0.5
                let e0 = edge(a, b, px, py)
                let e1 = edge(b, c, px, py)
                let e2 = edge(c, a, px, py)
                if (e0 >= 0 && e1 >= 0 && e2 >= 0) || (e0 <= 0 && e1 <= 0 && e2 <= 0) {
                    set(x, y, ink)
                }
            }
        }
    }

    mutating func line(from a: PetPoint, to b: PetPoint, ink: PetInk) {
        var x0 = Int(a.x.rounded())
        var y0 = Int(a.y.rounded())
        let x1 = Int(b.x.rounded())
        let y1 = Int(b.y.rounded())
        let dx = abs(x1 - x0)
        let sx = x0 < x1 ? 1 : -1
        let dy = -abs(y1 - y0)
        let sy = y0 < y1 ? 1 : -1
        var error = dx + dy

        while true {
            set(x0, y0, ink)
            if x0 == x1 && y0 == y1 { break }
            let e2 = 2 * error
            if e2 >= dy {
                error += dy
                x0 += sx
            }
            if e2 <= dx {
                error += dx
                y0 += sy
            }
        }
    }

    mutating func disc(cx: Double, cy: Double, radius: Double, ink: PetInk) {
        fillEllipse(cx: cx, cy: cy, rx: radius, ry: radius, ink: ink)
    }

    mutating func stroke(
        _ points: [PetPoint],
        width: Double,
        ink: PetInk,
        outline: Bool = false
    ) {
        guard points.count >= 2 else { return }
        let samples = max(2, Int((width + 1) * 3))
        if outline {
            for pair in zip(points, points.dropFirst()) {
                for step in 0...samples {
                    let t = Double(step) / Double(samples)
                    let p = pair.0.lerp(to: pair.1, t: t)
                    disc(cx: p.x, cy: p.y, radius: width * 0.5 + 0.85, ink: .outline)
                }
            }
        }
        for pair in zip(points, points.dropFirst()) {
            for step in 0...samples {
                let t = Double(step) / Double(samples)
                let p = pair.0.lerp(to: pair.1, t: t)
                disc(cx: p.x, cy: p.y, radius: width * 0.5, ink: ink)
            }
        }
    }

    mutating func shadow(cx: Double, cy: Double = 26.6, rx: Double, ry: Double = 1.25) {
        fillEllipse(cx: cx, cy: cy, rx: rx, ry: ry, ink: .shadow)
    }

    func frame() -> PetFrame {
        PetFrame(width: width, height: height, pixels: pixels)
    }
}

private struct PetPoint {
    var x: Double
    var y: Double

    init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    init(_ x: Double, _ y: Double) {
        self.x = x
        self.y = y
    }

    func lerp(to other: PetPoint, t: Double) -> PetPoint {
        PetPoint(x: x + (other.x - x) * t, y: y + (other.y - y) * t)
    }
}

// MARK: - Poses

enum PetEyeStyle {
    case open
    case blink
    case happy
    case sad
    case angry
    case sleepy
    case closed
    case wide
    case wink
}

enum PetMouthStyle {
    case none
    case small
    case smile
    case grin
    case frown
    case open
    case yawn
    case gritted
}

enum PetBrowStyle {
    case none
    case flat
    case angry
    case sad
}

enum PetBodyPose {
    case stand
    case crouch
    case leap
    case land
    case lie
    case slide
    case roll
}

struct PetPose {
    var bodyOffsetY = 0
    var headOffsetY = 0
    var headOffsetX = 0
    var bodySquash = 0.0
    var bodySway = 0
    var legFront = 0
    var legBack = 0
    var legFrontLift = 0
    var legBackLift = 0
    var tailSwing = 0.0
    var earDroop = 0
    var eye = PetEyeStyle.open
    var mouth = PetMouthStyle.small
    var brow = PetBrowStyle.none
    var blush = false
    var bodyPose = PetBodyPose.stand
    var effect = PetEffect.none
    var wingUp = false
    var trickStage = 0
}

enum PetEffect {
    case none
    case hearts
    case anger
    case tears
    case sweat
    case zzz
    case sparkle
    case bubbles
    case dust
    case question
}

// MARK: - Renderer

private final class PetFrameBox {
    let frame: PetFrame

    init(_ frame: PetFrame) {
        self.frame = frame
    }
}

enum PetSpriteRenderer {
    static let totalFrameCount = PetAnimation.allCases.reduce(0) { $0 + $1.frameCount }

    static func frame(
        species: PetSpecies,
        animation: PetAnimation,
        index: Int,
        coat: PetRGB
    ) -> PetFrame {
        let safeIndex = max(0, min(index, animation.frameCount - 1))
        let key = "\(species.rawValue)|\(coat.hexString)|\(animation.rawValue)|\(safeIndex)" as NSString
        if let cached = frameCache.object(forKey: key) {
            return cached.frame
        }

        let pose = pose(species: species, animation: animation, index: safeIndex)
        var canvas = PetCanvas()

        switch species {
        case .cat: drawCat(&canvas, pose: pose)
        case .corgi: drawCorgi(&canvas, pose: pose)
        case .frog: drawFrog(&canvas, pose: pose)
        case .capybara: drawCapybara(&canvas, pose: pose)
        case .penguin: drawPenguin(&canvas, pose: pose)
        case .fox: drawFox(&canvas, pose: pose)
        case .duck: drawDuck(&canvas, pose: pose)
        case .axolotl: drawAxolotl(&canvas, pose: pose)
        case .raccoon: drawRaccoon(&canvas, pose: pose)
        case .hamster: drawHamster(&canvas, pose: pose)
        }

        let frame = canvas.frame()
        frameCache.setObject(PetFrameBox(frame), forKey: key, cost: frame.pixels.count)
        return frame
    }

    private static let frameCache: NSCache<NSString, PetFrameBox> = {
        let cache = NSCache<NSString, PetFrameBox>()
        cache.countLimit = 600
        cache.totalCostLimit = 2_000_000
        return cache
    }()

    static func frameDuration(species: PetSpecies, animation: PetAnimation) -> TimeInterval {
        switch animation {
        case .walk: return species.walkFrameDuration
        default: return animation.baseFrameDuration
        }
    }
}

// MARK: - Pose recipes

private extension PetSpriteRenderer {
    static func pose(species: PetSpecies, animation: PetAnimation, index: Int) -> PetPose {
        var pose = PetPose()
        let count = Double(max(animation.frameCount, 1))
        let phase = Double(index) / count * .pi * 2

        switch animation {
        case .idle:
            pose.bodyOffsetY = index == 2 ? 1 : 0
            pose.headOffsetY = index == 3 ? 1 : 0
            pose.headOffsetX = index == 1 ? 1 : 0
            pose.tailSwing = sin(phase) * 0.8
            pose.eye = index == 3 ? .blink : .open
            pose.mouth = .small
            if species == .axolotl {
                pose.bodyOffsetY -= 1
                pose.bodySway = Int((sin(phase) * 1.2).rounded())
                pose.effect = .bubbles
            }
            if index == 2 {
                pose.earDroop = 0
            }

        case .walk:
            let step = sin(phase)
            pose.legFront = Int((step * 2).rounded())
            pose.legBack = Int((-step * 2).rounded())
            pose.legFrontLift = max(0, Int((-cos(phase) * 1.6).rounded()))
            pose.legBackLift = max(0, Int((cos(phase) * 1.6).rounded()))
            pose.tailSwing = step
            pose.eye = .open
            pose.mouth = .small

            switch species.gait {
            case .prowl:
                pose.bodyOffsetY = index % 3 == 1 ? 1 : 0
                pose.headOffsetY = index % 3 == 1 ? 1 : 0
            case .trot:
                pose.bodyOffsetY = index % 2 == 0 ? 0 : -1
                pose.headOffsetY = index % 2 == 0 ? 0 : -1
                pose.earDroop = index % 3 == 1 ? 1 : 0
            case .hop:
                let lift = abs(sin(phase))
                let hopLegs = [0, 2, 3, 2, 1, 0]
                pose.bodyOffsetY = -1 - Int((lift * 4).rounded())
                pose.headOffsetY = -Int((lift * 1.5).rounded())
                pose.legFront = hopLegs[index]
                pose.legBack = -hopLegs[index]
                pose.legFrontLift = hopLegs[index]
                pose.legBackLift = hopLegs[index]
                pose.mouth = .small
            case .plod:
                pose.bodyOffsetY = index % 3 == 2 ? 1 : 0
                pose.legFront = Int((step * 1.2).rounded())
                pose.legBack = Int((-step * 1.2).rounded())
            case .waddle:
                pose.bodySway = [1, 1, 0, -1, -1, 0][index]
                pose.bodyOffsetY = index % 2 == 0 ? 0 : 1
                pose.legFront = step >= 0 ? 1 : 0
                pose.legBack = step >= 0 ? 0 : 1
                pose.legFrontLift = index % 2 == 0 ? 1 : 0
                pose.legBackLift = index % 2 == 0 ? 0 : 1
            case .prance:
                pose.bodyOffsetY = -Int((abs(sin(phase * 2)) * 2).rounded())
                pose.headOffsetY = pose.bodyOffsetY
                pose.headOffsetX = step >= 0 ? 0 : 1
                pose.earDroop = 0
            case .swim:
                pose.bodyOffsetY = -1 + Int((sin(phase) * 1.4).rounded())
                pose.headOffsetY = Int((sin(phase + 0.7) * 1.0).rounded())
                pose.bodySway = Int((sin(phase) * 1.4).rounded())
                pose.legFront = 0
                pose.legBack = 0
                pose.tailSwing = step
                pose.effect = index % 3 == 0 ? .bubbles : .none
            case .sneak:
                pose.bodyPose = .crouch
                pose.bodyOffsetY = 1 + (index % 2)
                pose.headOffsetY = 1
                pose.legFront = Int((step * 1.4).rounded())
                pose.legBack = Int((-step * 1.4).rounded())
                pose.legFrontLift = 0
                pose.legBackLift = 0
                pose.tailSwing = 0.5
                pose.earDroop = -1
            case .scurry:
                pose.bodyOffsetY = index % 2 == 1 ? -1 : 0
                pose.legFront = Int((sin(phase * 2) * 2).rounded())
                pose.legBack = Int((-sin(phase * 2) * 2).rounded())
                pose.legFrontLift = abs(Int((cos(phase * 2) * 1.6).rounded()))
                pose.legBackLift = abs(Int((-cos(phase * 2) * 1.6).rounded()))
            }
            if species == .axolotl {
                pose.effect = index % 2 == 0 ? .bubbles : .none
            }

        case .happy:
            let hop = [0, -2, 1, -1][index]
            pose.bodyOffsetY = hop
            pose.headOffsetY = hop
            pose.eye = .happy
            pose.mouth = .grin
            pose.blush = true
            pose.tailSwing = index % 2 == 0 ? 1.4 : -1.4
            pose.legFrontLift = index == 1 ? 2 : 0
            pose.effect = (index == 1 || index == 3) ? .hearts : .none

        case .sad:
            pose.bodyOffsetY = 1 + index
            pose.headOffsetY = 1
            pose.headOffsetX = -1
            pose.eye = .sad
            pose.brow = .sad
            pose.mouth = .frown
            pose.earDroop = index + 1
            pose.tailSwing = -1
            pose.effect = index >= 1 ? .tears : .none
            if species == .axolotl {
                pose.bodyOffsetY = -1 + index
            }

        case .angry:
            pose.bodyOffsetY = index == 1 ? -1 : 0
            pose.headOffsetX = index == 1 ? 1 : 0
            pose.bodySway = index == 0 ? 2 : (index == 1 ? 0 : -2)
            pose.eye = .angry
            pose.brow = .angry
            pose.mouth = .gritted
            pose.earDroop = -1
            pose.effect = .anger
            pose.tailSwing = index == 1 ? 1.8 : -1.2

        case .tired:
            pose.bodyOffsetY = 1 + index
            pose.headOffsetY = 1
            pose.eye = .sleepy
            pose.brow = .flat
            pose.mouth = index == 1 ? .yawn : .small
            pose.earDroop = index + 1
            pose.tailSwing = -0.5
            pose.effect = index == 1 ? .sweat : .none
            if species == .axolotl {
                pose.bodyOffsetY = index
            }

        case .sleep:
            pose.bodyPose = .lie
            pose.bodyOffsetY = index
            pose.headOffsetY = 1
            pose.eye = .closed
            pose.mouth = .small
            pose.earDroop = 2
            pose.tailSwing = 0
            pose.effect = .zzz
            if species == .axolotl {
                pose.bodyOffsetY = index
            }

        case .curious:
            pose.headOffsetX = index == 2 ? -1 : 1
            pose.headOffsetY = index - 1
            pose.eye = .wide
            pose.mouth = .small
            pose.earDroop = -1
            pose.tailSwing = index == 2 ? 1.2 : -0.8
            pose.effect = index == 1 ? .question : .none

        case .trick:
            pose.trickStage = index
            pose.eye = .open
            pose.mouth = .small
            pose.tailSwing = index % 2 == 0 ? 1.5 : -1.5
            applyTrickPose(&pose, species: species, index: index)
        }

        return pose
    }

    static func applyTrickPose(_ pose: inout PetPose, species: PetSpecies, index: Int) {
        switch species.trick {
        case .pounce:
            switch index {
            case 0:
                pose.bodyPose = .crouch
                pose.bodyOffsetY = 1
                pose.headOffsetY = 1
                pose.eye = .wide
                pose.tailSwing = 1.6
            case 1:
                pose.bodyPose = .leap
                pose.bodyOffsetY = -3
                pose.headOffsetY = -2
                pose.legFront = 3
                pose.legBack = -3
                pose.legFrontLift = 2
                pose.legBackLift = 2
                pose.eye = .happy
                pose.mouth = .grin
                pose.effect = .dust
            case 2:
                pose.bodyPose = .leap
                pose.bodyOffsetY = -4
                pose.headOffsetY = -3
                pose.legFront = 4
                pose.legBack = -4
                pose.legFrontLift = 3
                pose.legBackLift = 3
                pose.eye = .happy
                pose.mouth = .grin
                pose.effect = .sparkle
            default:
                pose.bodyPose = .land
                pose.bodyOffsetY = 1
                pose.legFront = -2
                pose.legBack = 2
                pose.eye = .open
                pose.mouth = .smile
                pose.effect = .dust
            }
        case .zoomies:
            pose.bodyOffsetY = [-1, 0, -1, 1][index]
            pose.headOffsetY = -1
            pose.legFront = [3, -3, 2, -3][index]
            pose.legBack = [-3, 3, -2, 3][index]
            pose.legFrontLift = [2, 2, 1, 0][index]
            pose.legBackLift = [2, 2, 1, 0][index]
            pose.bodySway = [0, -1, 0, 1][index]
            pose.earDroop = 1
            pose.eye = .happy
            pose.mouth = .grin
            pose.effect = index >= 1 ? .dust : .none
        case .leap:
            switch index {
            case 0:
                pose.bodyPose = .crouch
                pose.bodyOffsetY = 2
                pose.headOffsetY = 1
                pose.legFront = 2
                pose.legBack = -2
                pose.eye = .wide
            case 1:
                pose.bodyPose = .leap
                pose.bodyOffsetY = -5
                pose.headOffsetY = -2
                pose.legFront = 4
                pose.legBack = -4
                pose.legFrontLift = 3
                pose.legBackLift = 3
                pose.eye = .happy
                pose.mouth = .grin
                pose.effect = .sparkle
            case 2:
                pose.bodyPose = .leap
                pose.bodyOffsetY = -4
                pose.headOffsetY = -1
                pose.legFront = 4
                pose.legBack = -4
                pose.legFrontLift = 3
                pose.legBackLift = 3
                pose.eye = .happy
                pose.mouth = .grin
                pose.effect = .bubbles
            default:
                pose.bodyPose = .land
                pose.bodyOffsetY = 2
                pose.legFront = -2
                pose.legBack = 2
                pose.eye = .open
                pose.mouth = .smile
                pose.effect = .dust
            }
        case .mudBath:
            pose.bodyPose = index == 0 ? .crouch : .lie
            pose.bodyOffsetY = index == 0 ? 1 : (index == 3 ? 3 : 2)
            pose.headOffsetY = index == 3 ? 2 : 1
            pose.eye = .happy
            pose.mouth = .grin
            pose.blush = true
            pose.effect = index >= 2 ? .sparkle : .none
        case .bellySlide:
            pose.bodyPose = .slide
            pose.bodyOffsetY = [2, 0, -1, 1][index]
            pose.bodySway = [0, 1, 0, -1][index]
            pose.eye = index == 0 ? .wide : .happy
            pose.mouth = .grin
            pose.legFront = 3
            pose.legBack = -3
            pose.effect = index >= 1 ? .dust : .none
        case .flap:
            pose.bodyPose = .stand
            pose.bodyOffsetY = index == 1 || index == 2 ? -2 : 0
            pose.bodySway = [0, -1, 1, 0][index]
            pose.headOffsetX = [0, -1, 1, 0][index]
            pose.headOffsetY = pose.bodyOffsetY
            pose.wingUp = true
            pose.eye = .happy
            pose.mouth = .grin
            pose.effect = index == 3 ? .sparkle : .none
        case .bubbleSpin:
            pose.bodyPose = .leap
            pose.bodyOffsetY = index == 0 ? 3 : -2 - index
            pose.bodySway = index == 0 ? -1 : (index == 1 ? 1 : 0)
            pose.eye = .happy
            pose.mouth = .grin
            pose.effect = .bubbles
            pose.tailSwing = index == 1 ? 2.5 : -2.5
        case .sneakDash:
            switch index {
            case 0:
                pose.bodyPose = .crouch
                pose.bodyOffsetY = 2
                pose.headOffsetY = 1
                pose.eye = .wide
                pose.tailSwing = 1
            case 1:
                pose.bodyPose = .leap
                pose.bodyOffsetY = -2
                pose.headOffsetY = -1
                pose.legFront = 3
                pose.legBack = -3
                pose.legFrontLift = 2
                pose.legBackLift = 2
                pose.eye = .happy
                pose.mouth = .grin
                pose.effect = .dust
            case 2:
                pose.bodyPose = .leap
                pose.bodyOffsetY = -1
                pose.legFront = 4
                pose.legBack = -4
                pose.legFrontLift = 2
                pose.legBackLift = 2
                pose.eye = .happy
                pose.mouth = .grin
                pose.effect = .dust
            default:
                pose.bodyPose = .land
                pose.bodyOffsetY = 1
                pose.legFront = -2
                pose.legBack = 2
                pose.eye = .open
                pose.effect = .sparkle
            }
        case .roll:
            pose.bodyPose = index == 0 ? .crouch : .roll
            pose.bodyOffsetY = index == 0 ? 1 : (index - 2)
            pose.eye = index == 0 ? .wide : .closed
            pose.mouth = .grin
            pose.effect = index >= 1 ? .dust : .none
        }
    }
}

// MARK: - Shared marks

private extension PetCanvas {
    mutating func bodyShape(
        cx: Double,
        cy: Double,
        rx: Double,
        ry: Double,
        outline: Bool = true
    ) {
        fillEllipse(cx: cx, cy: cy, rx: rx, ry: ry, ink: .body, outline: outline)
    }

    mutating func texturedBody(
        cx: Double,
        cy: Double,
        rx: Double,
        ry: Double
    ) {
        bodyShape(cx: cx, cy: cy, rx: rx, ry: ry)
        tint(
            .body,
            to: .shade,
            cx: cx + 1.2,
            cy: cy + ry * 0.5,
            rx: rx * 0.9,
            ry: ry * 0.5,
            parity: 0
        )
        tint(
            .body,
            to: .light,
            cx: cx - rx * 0.25,
            cy: cy - ry * 0.4,
            rx: rx * 0.48,
            ry: ry * 0.4
        )
    }

    mutating func limb(
        x: Int,
        y: Int,
        width: Int = 3,
        height: Int = 4,
        fill: PetInk = .body,
        paw: PetInk? = nil
    ) {
        fillRect(x: x - 1, y: y - 1, width: width + 2, height: height + 2, ink: .outline)
        fillRect(x: x, y: y, width: width, height: height, ink: fill)
        if let paw {
            fillRect(x: x, y: y + height - 1, width: width, height: 1, ink: paw)
        }
    }

    mutating func eye(at x: Int, y: Int, style: PetEyeStyle, wide: Bool = false) {
        switch style {
        case .open:
            if wide {
                fillRect(x: x, y: y, width: 3, height: 3, ink: .eye)
                set(x + 1, y + 1, .glint)
            } else {
                fillRect(x: x, y: y, width: 2, height: 3, ink: .eye)
                set(x, y, .glint)
            }
        case .blink:
            fillRect(x: x, y: y + 2, width: 2, height: 1, ink: .eye)
            set(x - 1, y + 1, .eye)
            set(x + 2, y + 1, .eye)
        case .happy:
            set(x, y + 1, .eye)
            set(x + 1, y, .eye)
            set(x + 2, y + 1, .eye)
        case .sad:
            fillRect(x: x, y: y + 1, width: 2, height: 2, ink: .eye)
            set(x, y, .outline)
            set(x + 2, y + 2, .outline)
        case .angry:
            fillRect(x: x, y: y + 1, width: 2, height: 2, ink: .eye)
            set(x - 1, y, .outline)
            set(x, y, .outline)
            set(x + 1, y, .outline)
            set(x + 2, y + 1, .outline)
        case .sleepy:
            fillRect(x: x, y: y + 2, width: 3, height: 1, ink: .eye)
            set(x - 1, y + 1, .eye)
            set(x + 3, y + 1, .eye)
        case .closed:
            set(x, y + 1, .outline)
            set(x + 1, y + 2, .outline)
            set(x + 2, y + 1, .outline)
        case .wide:
            fillRect(x: x, y: y, width: 3, height: 3, ink: .eye)
            set(x + 1, y + 1, .glint)
            set(x + 2, y + 2, .glint)
        case .wink:
            set(x, y + 1, .eye)
            set(x + 1, y + 1, .eye)
        }
    }

    mutating func frogEye(at x: Int, y: Int, style: PetEyeStyle) {
        switch style {
        case .happy, .closed, .sleepy, .blink:
            eye(at: x, y: y, style: style, wide: true)
        case .angry:
            fillEllipse(cx: Double(x) + 1.2, cy: Double(y) + 1.2, rx: 1.8, ry: 1.8, ink: .glint)
            fillRect(x: x + 1, y: y + 1, width: 2, height: 2, ink: .eye)
            set(x + 1, y + 1, .glint)
            set(x - 1, y - 1, .outline)
            set(x, y - 1, .outline)
            set(x + 1, y - 1, .outline)
        case .sad:
            fillEllipse(cx: Double(x) + 1.2, cy: Double(y) + 1.2, rx: 1.8, ry: 1.8, ink: .glint)
            fillRect(x: x + 1, y: y + 1, width: 2, height: 2, ink: .eye)
            set(x + 2, y + 2, .blue)
            set(x - 1, y, .outline)
            set(x, y, .outline)
        default:
            fillEllipse(cx: Double(x) + 1.2, cy: Double(y) + 1.2, rx: 1.9, ry: 1.9, ink: .glint)
            fillRect(x: x + 1, y: y + 1, width: 2, height: 2, ink: .eye)
            set(x + 1, y + 1, .glint)
        }
    }

    mutating func brow(at x: Int, y: Int, style: PetBrowStyle) {
        switch style {
        case .none:
            break
        case .flat:
            fillRect(x: x, y: y, width: 3, height: 1, ink: .outline)
        case .angry:
            set(x, y, .outline)
            set(x + 1, y, .outline)
            set(x + 2, y + 1, .outline)
        case .sad:
            set(x, y + 1, .outline)
            set(x + 1, y, .outline)
            set(x + 2, y, .outline)
        }
    }

    mutating func mouth(at x: Int, y: Int, style: PetMouthStyle) {
        switch style {
        case .none:
            break
        case .small:
            fillRect(x: x, y: y, width: 2, height: 1, ink: .outline)
        case .smile:
            set(x, y, .outline)
            set(x + 1, y + 1, .outline)
            set(x + 2, y, .outline)
        case .grin:
            fillRect(x: x, y: y, width: 3, height: 2, ink: .outline)
            fillRect(x: x + 1, y: y + 1, width: 2, height: 1, ink: .accent)
        case .frown:
            set(x, y + 1, .outline)
            set(x + 1, y, .outline)
            set(x + 2, y + 1, .outline)
        case .open:
            fillRect(x: x, y: y, width: 3, height: 2, ink: .outline)
            fillRect(x: x + 1, y: y + 1, width: 2, height: 1, ink: .accent)
        case .yawn:
            fillEllipse(cx: Double(x) + 1.5, cy: Double(y) + 1, rx: 1.8, ry: 1.4, ink: .outline)
            set(x + 1, y + 2, .accent)
        case .gritted:
            fillRect(x: x, y: y, width: 3, height: 2, ink: .outline)
            fillRect(x: x, y: y, width: 3, height: 1, ink: .glint)
        }
    }

    mutating func blush(at x: Int, y: Int) {
        set(x, y, .blush)
        set(x + 1, y, .blush)
        set(x, y + 1, .blush)
    }

    mutating func groundShadow(rx: Double) {
        shadow(cx: 16, rx: rx)
    }

    mutating func effects(_ effect: PetEffect, x: Int, y: Int, species: PetSpecies) {
        switch effect {
        case .none:
            break
        case .hearts:
            drawHeart(x: x, y: y)
            drawHeart(x: x + 7, y: y - 4)
        case .anger:
            drawAngerMark(x: x + 2, y: y - 1)
        case .tears:
            set(x, y + 5, .blue)
            set(x, y + 6, .blue)
            set(x + 1, y + 6, .blue)
        case .sweat:
            set(x + 4, y + 3, .blue)
            set(x + 4, y + 4, .blue)
            set(x + 5, y + 4, .blue)
        case .zzz:
            drawZ(x: x + 1, y: y - 3)
            drawZ(x: x + 6, y: y - 8)
        case .sparkle:
            drawSparkle(x: x + 4, y: y - 3)
            drawSparkle(x: x - 8, y: y - 1)
        case .bubbles:
            set(x + 4, y - 2, .blue)
            set(x + 5, y - 2, .blue)
            set(x + 4, y - 1, .blue)
            set(x + 9, y - 6, .blue)
            set(x + 10, y - 6, .blue)
        case .dust:
            set(x + 1, y + 1, .belly)
            set(x + 2, y + 1, .belly)
            set(x - 2, y + 3, .belly)
            set(x - 1, y + 3, .belly)
        case .question:
            drawQuestionMark(x: x + 1, y: y - 2)
        }
    }

    mutating func drawHeart(x: Int, y: Int) {
        set(x, y, .red)
        set(x + 2, y, .red)
        set(x - 1, y + 1, .red)
        set(x, y + 1, .red)
        set(x + 1, y + 1, .red)
        set(x + 2, y + 1, .red)
        set(x + 3, y + 1, .red)
        set(x, y + 2, .blush)
        set(x + 1, y + 2, .blush)
        set(x + 2, y + 2, .blush)
        set(x + 1, y + 3, .red)
    }

    mutating func drawAngerMark(x: Int, y: Int) {
        set(x, y, .red)
        set(x + 4, y, .red)
        set(x + 1, y + 1, .red)
        set(x + 3, y + 1, .red)
        set(x + 2, y + 2, .red)
        set(x + 1, y + 3, .red)
        set(x + 3, y + 3, .red)
        set(x, y + 4, .red)
        set(x + 4, y + 4, .red)
    }

    mutating func drawZ(x: Int, y: Int) {
        for i in 0..<4 {
            outlineIfClear(x: x + i, y: y)
            outlineIfClear(x: x + i, y: y + 4)
        }
        set(x, y, .white)
        set(x + 1, y, .white)
        set(x + 2, y, .white)
        set(x + 3, y, .white)
        set(x + 2, y + 1, .white)
        set(x + 1, y + 2, .white)
        set(x, y + 3, .white)
        set(x, y + 4, .white)
        set(x + 1, y + 4, .white)
        set(x + 2, y + 4, .white)
        set(x + 3, y + 4, .white)
    }

    mutating func outlineIfClear(x: Int, y: Int) {
        if ink(x, y) == .clear {
            set(x, y, .outline)
        }
    }

    mutating func drawSparkle(x: Int, y: Int) {
        set(x + 1, y, .gold)
        set(x, y + 1, .gold)
        set(x + 1, y + 1, .glint)
        set(x + 2, y + 1, .gold)
        set(x + 1, y + 2, .gold)
    }

    mutating func drawQuestionMark(x: Int, y: Int) {
        set(x + 1, y, .white)
        set(x + 2, y, .white)
        set(x + 3, y + 1, .white)
        set(x + 2, y + 2, .white)
        set(x + 3, y + 3, .white)
        set(x + 2, y + 4, .white)
        set(x + 2, y + 6, .white)
    }
}

// MARK: - Species

private extension PetSpriteRenderer {
    static func drawCat(_ c: inout PetCanvas, pose p: PetPose) {
        let lie = p.bodyPose == .lie
        let crouch = p.bodyPose == .crouch
        let leap = p.bodyPose == .leap
        let bodyY = (lie ? 22.1 : 19.7) + Double(p.bodyOffsetY) + (crouch ? 1.4 : 0) - (leap ? 0.8 : 0)
        let headX = 23.3 + Double(p.headOffsetX) + Double(p.bodySway) * 0.6
        let headY = (lie ? 18.4 : 13.9) + Double(p.bodyOffsetY + p.headOffsetY) + (crouch ? 1 : 0)

        c.groundShadow(rx: lie ? 9.2 : 7.6)

        // A cat tail is a thin question mark, not a big squirrel brush.
        let tailTipY = lie ? 23.3 : 12.3 + p.tailSwing * 2.1
        let tailPoints = [
            PetPoint(x: 11.8, y: bodyY + 0.4),
            PetPoint(x: 7.4, y: bodyY + 2.0 + p.tailSwing * 0.4),
            PetPoint(x: 4.8, y: tailTipY)
        ]
        c.stroke(tailPoints, width: 1.35, ink: .body, outline: true)

        if !lie {
            c.limb(x: 11 + p.legBack, y: 22 - p.legBackLift + p.bodyOffsetY, width: 3, height: 4, fill: .shade, paw: .belly)
        } else {
            c.fillRect(x: 10, y: 24, width: 8, height: 2, ink: .shade)
        }

        c.texturedBody(cx: 16, cy: bodyY, rx: 7.6, ry: 4.8)
        c.fillEllipse(cx: 17.4, cy: bodyY + 1.9, rx: 4.3, ry: 1.5, ink: .belly)
        // Tabby stripes on the back.
        c.set(10, Int(bodyY) - 2, .shade)
        c.set(11, Int(bodyY) - 2, .shade)
        c.set(13, Int(bodyY) - 3, .shade)
        c.set(14, Int(bodyY) - 3, .shade)

        if !lie {
            c.limb(x: 18 + p.legFront, y: 22 - p.legFrontLift + p.bodyOffsetY, width: 3, height: 4, fill: .body, paw: .belly)
        }

        // Head
        c.fillEllipse(cx: headX, cy: headY, rx: 5.8, ry: 5.2, ink: .body, outline: true)
        c.tint(.body, to: .light, cx: headX - 1, cy: headY - 2, rx: 2.6, ry: 1.7)

        // Ears. Kept short and wide so the cat reads as a cat, not a rabbit.
        let earDrop = Double(p.earDroop) * 0.7
        c.fillTriangle(
            PetPoint(x: headX - 4.9, y: headY - 3.7 + earDrop),
            PetPoint(x: headX - 4.1, y: headY - 8.9 + earDrop * 1.3),
            PetPoint(x: headX - 0.7, y: headY - 3.9 + earDrop),
            ink: .body,
            outline: true
        )
        c.fillTriangle(
            PetPoint(x: headX - 3.9, y: headY - 4.5 + earDrop),
            PetPoint(x: headX - 3.6, y: headY - 7.6 + earDrop * 1.1),
            PetPoint(x: headX - 1.8, y: headY - 4.5 + earDrop),
            ink: .accent
        )
        c.fillTriangle(
            PetPoint(x: headX + 0.2, y: headY - 3.9 + earDrop),
            PetPoint(x: headX + 2.2, y: headY - 9.2 + earDrop * 1.3),
            PetPoint(x: headX + 4.8, y: headY - 3.2 + earDrop),
            ink: .body,
            outline: true
        )
        c.fillTriangle(
            PetPoint(x: headX + 1.2, y: headY - 4.5 + earDrop),
            PetPoint(x: headX + 2.2, y: headY - 7.9 + earDrop),
            PetPoint(x: headX + 3.6, y: headY - 4.2 + earDrop),
            ink: .accent
        )

        // Cream muzzle around the nose.
        c.fillEllipse(cx: headX + 3.6, cy: headY + 1.5, rx: 2.6, ry: 1.8, ink: .belly)
        c.set(Int(headX) + 5, Int(headY) + 1, .accentDark) // nose
        c.set(Int(headX) + 5, Int(headY) + 2, .accent)
        c.mouth(at: Int(headX) + 4, y: Int(headY) + 3, style: p.mouth)
        c.eye(at: Int(headX) + 1, y: Int(headY) - 1, style: p.eye)
        c.brow(at: Int(headX) - 1, y: Int(headY) - 3, style: p.brow)
        if p.blush {
            c.blush(at: Int(headX) + 1, y: Int(headY) + 2)
        }
        // Whiskers.
        c.line(from: PetPoint(x: headX + 5, y: headY + 1), to: PetPoint(x: headX + 8, y: headY), ink: .outline)
        c.line(from: PetPoint(x: headX + 5, y: headY + 2), to: PetPoint(x: headX + 8, y: headY + 3), ink: .outline)

        c.effects(p.effect, x: Int(headX) + 1, y: Int(headY) - 6, species: .cat)
    }

    static func drawCorgi(_ c: inout PetCanvas, pose p: PetPose) {
        let lie = p.bodyPose == .lie
        let crouch = p.bodyPose == .crouch
        let leap = p.bodyPose == .leap
        let bodyY = (lie ? 22.3 : 19.9) + Double(p.bodyOffsetY) + (crouch ? 1 : 0) - (leap ? 0.8 : 0)
        let headX = 23.2 + Double(p.headOffsetX) + Double(p.bodySway) * 0.7
        let headY = (lie ? 18.6 : 14.7) + Double(p.bodyOffsetY + p.headOffsetY) + (crouch ? 1 : 0)

        c.groundShadow(rx: lie ? 11.5 : 10.5)
        // A fluffy little nub of a tail.
        let sway = p.tailSwing * 1.2
        c.stroke(
            [PetPoint(x: 6.1, y: bodyY - 0.5), PetPoint(x: 4.2 + sway, y: bodyY - 2.8)],
            width: 2.0,
            ink: .belly,
            outline: true
        )

        if !lie {
            c.limb(x: 9 + p.legBack, y: 22 - p.legBackLift + p.bodyOffsetY, width: 3, height: 4, fill: .shade, paw: .belly)
        }

        c.texturedBody(cx: 14.8, cy: bodyY, rx: 9.8, ry: 4.3)
        c.fillEllipse(cx: 18.2, cy: bodyY + 1.6, rx: 5.4, ry: 2.0, ink: .belly)
        // White chest and neck.
        c.fillEllipse(cx: 20.2, cy: bodyY - 0.8, rx: 3.6, ry: 3.0, ink: .belly)

        if !lie {
            c.limb(x: 18 + p.legFront, y: 22 - p.legFrontLift + p.bodyOffsetY, width: 3, height: 4, fill: .body, paw: .belly)
        }

        c.fillEllipse(cx: headX, cy: headY, rx: 6.0, ry: 5.1, ink: .body, outline: true)
        c.tint(.body, to: .light, cx: headX - 1.2, cy: headY - 2, rx: 2.6, ry: 1.7)
        // White blaze and muzzle, so the face reads as a dog.
        c.fillEllipse(cx: headX + 0.7, cy: headY + 2.5, rx: 1.3, ry: 2.7, ink: .belly)
        c.fillEllipse(cx: headX + 3.7, cy: headY + 1.6, rx: 2.8, ry: 2.2, ink: .belly)

        // Big upright ears with rounded tips.
        let earDrop = Double(p.earDroop) * 0.9
        c.fillTriangle(
            PetPoint(x: headX - 5.1, y: headY - 3.5 + earDrop),
            PetPoint(x: headX - 3.9, y: headY - 10.2 + earDrop * 1.2),
            PetPoint(x: headX - 0.4, y: headY - 3.2 + earDrop),
            ink: .body,
            outline: true
        )
        c.fillTriangle(
            PetPoint(x: headX - 3.8, y: headY - 4.1 + earDrop),
            PetPoint(x: headX - 3.4, y: headY - 8.6 + earDrop * 1.1),
            PetPoint(x: headX - 1.4, y: headY - 4.0 + earDrop),
            ink: .accent
        )
        c.fillTriangle(
            PetPoint(x: headX + 0.3, y: headY - 3.7 + earDrop),
            PetPoint(x: headX + 2.4, y: headY - 9.9 + earDrop * 1.2),
            PetPoint(x: headX + 4.9, y: headY - 2.5 + earDrop),
            ink: .body,
            outline: true
        )
        c.fillTriangle(
            PetPoint(x: headX + 1.4, y: headY - 4.2 + earDrop),
            PetPoint(x: headX + 2.4, y: headY - 8.1 + earDrop * 1.1),
            PetPoint(x: headX + 3.7, y: headY - 3.6 + earDrop),
            ink: .accent
        )

        c.eye(at: Int(headX) + 1, y: Int(headY) - 1, style: p.eye)
        c.brow(at: Int(headX) - 1, y: Int(headY) - 3, style: p.brow)
        c.set(Int(headX) + 5, Int(headY) + 1, .dark)
        c.set(Int(headX) + 5, Int(headY) + 2, .accent)
        c.mouth(at: Int(headX) + 3, y: Int(headY) + 3, style: p.mouth == .none ? .small : p.mouth)
        if p.mouth == .grin {
            c.fillRect(x: Int(headX) + 4, y: Int(headY) + 4, width: 2, height: 2, ink: .accent)
        }
        if p.blush {
            c.blush(at: Int(headX) + 1, y: Int(headY) + 2)
        }

        c.effects(p.effect, x: Int(headX) + 1, y: Int(headY) - 6, species: .corgi)
    }

    static func drawFrog(_ c: inout PetCanvas, pose p: PetPose) {
        let lie = p.bodyPose == .lie
        let crouch = p.bodyPose == .crouch
        let leap = p.bodyPose == .leap
        let bodyY = (lie ? 22.3 : 20.1) + Double(p.bodyOffsetY) + (crouch ? 1.5 : 0) - (leap ? 1 : 0)
        let headTiltX = Double(p.headOffsetX) + Double(p.bodySway) * 0.85
        let headY = (lie ? 19.5 : 16.3) + Double(p.bodyOffsetY + p.headOffsetY) + (crouch ? 1 : 0)

        c.groundShadow(rx: lie ? 10.5 : 9.5)

        if !lie {
            // Folded back leg and big webbed foot.
            c.fillEllipse(cx: 8.5, cy: bodyY + 1.2, rx: 3.8, ry: 2.6, ink: .shade, outline: true)
            c.limb(x: 6 + p.legBack, y: 23 - p.legBackLift + p.bodyOffsetY, width: 4, height: 3, fill: .shade, paw: .belly)
        }

        c.texturedBody(cx: 16.5, cy: bodyY, rx: 9.0, ry: 5.4)
        c.fillEllipse(cx: 17.5, cy: bodyY + 2.2, rx: 5.7, ry: 1.9, ink: .belly)

        if !lie {
            c.limb(x: 22 + p.legFront, y: 23 - p.legFrontLift + p.bodyOffsetY, width: 4, height: 3, fill: .body, paw: .belly)
        }

        // Head is part of the body, with two eye mounds on top.
        c.fillEllipse(cx: 21.5 + headTiltX, cy: headY + 0.4, rx: 7.2, ry: 5.2, ink: .body, outline: true)
        c.tint(.body, to: .shade, cx: 25, cy: headY + 3.5, rx: 4.2, ry: 2.0, parity: 0)
        c.fillEllipse(cx: 16.7 + headTiltX, cy: headY - 3.2, rx: 3.1, ry: 2.8, ink: .body, outline: true)
        c.fillEllipse(cx: 23.8 + headTiltX, cy: headY - 3.9, rx: 3.2, ry: 3.0, ink: .body, outline: true)
        let tilt = Int(headTiltX.rounded())
        c.frogEye(at: 16 + tilt, y: Int(headY) - 4, style: p.eye)
        c.frogEye(at: 23 + tilt, y: Int(headY) - 5, style: p.eye)
        if p.brow != .none {
            c.brow(at: 15 + tilt, y: Int(headY) - 7, style: p.brow)
        }
        // Wide frog smile with dark corners.
        let mouthY = Int(headY) + 3
        c.set(19 + tilt, mouthY, .outline)
        c.set(20 + tilt, mouthY + 1, .outline)
        c.set(21 + tilt, mouthY + 1, .outline)
        c.set(22 + tilt, mouthY + 1, .outline)
        c.set(23 + tilt, mouthY + 1, .outline)
        c.set(24 + tilt, mouthY, .outline)
        c.set(25 + tilt, mouthY - 1, .outline)
        if p.mouth == .grin || p.mouth == .open {
            c.fillRect(x: 21 + tilt, y: mouthY + 2, width: 3, height: 1, ink: .accent)
        }
        if p.blush {
            c.blush(at: 18 + tilt, y: Int(headY) + 1)
            c.blush(at: 25 + tilt, y: Int(headY) + 1)
        }
        // Back spots.
        c.set(11, Int(bodyY) - 2, .accentDark)
        c.set(13, Int(bodyY) - 3, .accentDark)
        c.set(12, Int(bodyY), .accentDark)

        c.effects(p.effect, x: tilt + 19, y: Int(headY) - 12, species: .frog)
    }

    static func drawCapybara(_ c: inout PetCanvas, pose p: PetPose) {
        let lie = p.bodyPose == .lie
        let crouch = p.bodyPose == .crouch
        let leap = p.bodyPose == .leap
        let bodyY = (lie ? 22.3 : 20.4) + Double(p.bodyOffsetY) + (crouch ? 1 : 0) - (leap ? 0.5 : 0)
        let headX = 24.8 + Double(p.headOffsetX) + Double(p.bodySway) * 0.4
        let headY = (lie ? 20.0 : 17.2) + Double(p.bodyOffsetY + p.headOffsetY) + (crouch ? 1 : 0)

        c.groundShadow(rx: lie ? 11.5 : 11)

        if !lie {
            c.limb(x: 8 + p.legBack, y: 23 - p.legBackLift + p.bodyOffsetY, width: 3, height: 3, fill: .shade, paw: .accentDark)
            c.limb(x: 15 + p.legBack, y: 23 - p.legBackLift + p.bodyOffsetY, width: 3, height: 3, fill: .shade, paw: .accentDark)
        }

        c.texturedBody(cx: 15.5, cy: bodyY, rx: 10.1, ry: 5.8)
        // Tiny ear.
        c.fillEllipse(cx: 21.2, cy: headY - 5.3, rx: 1.8, ry: 1.6, ink: .shade, outline: true)
        c.fillEllipse(cx: 21.2, cy: headY - 5.1, rx: 0.9, ry: 0.8, ink: .accentDark)

        if !lie {
            c.limb(x: 23 + p.legFront, y: 23 - p.legFrontLift + p.bodyOffsetY, width: 3, height: 3, fill: .body, paw: .accentDark)
        }

        c.fillEllipse(cx: headX, cy: headY, rx: 6.2, ry: 5.4, ink: .body, outline: true)
        // Blocky muzzle.
        c.fillEllipse(cx: headX + 4.7, cy: headY + 1.0, rx: 3.2, ry: 3.0, ink: .light, outline: true)
        c.fillEllipse(cx: headX + 6.0, cy: headY + 0.6, rx: 1.7, ry: 1.5, ink: .shade)
        c.set(Int(headX) + 8, Int(headY) + 1, .dark)
        c.set(Int(headX) + 8, Int(headY) + 2, .accentDark)
        c.set(Int(headX) + 7, Int(headY) + 1, .shade)
        c.eye(at: Int(headX) + 1, y: Int(headY) - 1, style: p.eye)
        c.brow(at: Int(headX) - 1, y: Int(headY) - 3, style: p.brow)
        c.mouth(at: Int(headX) + 6, y: Int(headY) + 3, style: p.mouth == .grin ? .small : p.mouth)
        if p.blush {
            c.blush(at: Int(headX) + 1, y: Int(headY) + 2)
        }
        // Fur scribbles.
        c.set(10, Int(bodyY) - 3, .shade)
        c.set(11, Int(bodyY) - 3, .shade)
        c.set(17, Int(bodyY) - 3, .shade)
        c.set(18, Int(bodyY) - 3, .shade)

        c.effects(p.effect, x: Int(headX) + 1, y: Int(headY) - 6, species: .capybara)
    }

    static func drawPenguin(_ c: inout PetCanvas, pose p: PetPose) {
        c.groundShadow(rx: p.bodyPose == .slide ? 11 : 7.5)

        if p.bodyPose == .slide {
            drawSlidingPenguin(&c, pose: p)
            return
        }

        let lie = p.bodyPose == .lie
        let bodyY = (lie ? 22.0 : 18.3) + Double(p.bodyOffsetY)
        let headX = 20.5 + Double(p.headOffsetX) + Double(p.bodySway)
        let headY = (lie ? 15.0 : 10.2) + Double(p.bodyOffsetY + p.headOffsetY)
        let bellyY = bodyY + 0.5

        // Back tail.
        c.fillTriangle(
            PetPoint(x: 10, y: bodyY + 2),
            PetPoint(x: 7, y: bodyY + 5),
            PetPoint(x: 12, y: bodyY + 5),
            ink: .shade,
            outline: true
        )

        // Body.
        c.texturedBody(cx: 16.5, cy: bodyY, rx: 7.2, ry: 8.6)
        c.fillEllipse(cx: 17.0, cy: bellyY, rx: 4.5, ry: 7.2, ink: .belly)

        // Feet sit over the body silhouette so the waddle is readable.
        if !lie {
            c.limb(x: 12 + p.legBack, y: 25 - p.legBackLift, width: 4, height: 2, fill: .accent, paw: .accentDark)
            c.limb(x: 19 + p.legFront, y: 25 - p.legFrontLift, width: 4, height: 2, fill: .accent, paw: .accentDark)
        }

        // Face patch and head.
        c.fillEllipse(cx: headX, cy: headY, rx: 5.3, ry: 5.0, ink: .body, outline: true)
        c.fillEllipse(cx: headX + 0.8, cy: headY + 0.9, rx: 3.6, ry: 3.4, ink: .belly)
        c.tint(.belly, to: .body, cx: headX + 2.8, cy: headY - 2.2, rx: 2.4, ry: 2.0)

        // Flipper.
        if p.wingUp {
            c.fillEllipse(cx: 10.0, cy: bodyY - 5.0, rx: 2.2, ry: 4.6, ink: .shade, outline: true)
            c.tint(.shade, to: .body, cx: 10.0, cy: bodyY - 6.0, rx: 1.2, ry: 2.2)
        } else {
            c.fillEllipse(cx: 10.7, cy: bodyY + 0.5, rx: 2.3, ry: 5.0, ink: .shade, outline: true)
        }

        // Beak.
        c.fillTriangle(
            PetPoint(x: headX + 4.2, y: headY - 0.2),
            PetPoint(x: headX + 9.0, y: headY + 1.2),
            PetPoint(x: headX + 4.0, y: headY + 2.6),
            ink: .accent,
            outline: true
        )
        c.set(Int(headX) + 6, Int(headY) + 1, .accentDark)

        c.eye(at: Int(headX), y: Int(headY) - 1, style: p.eye)
        c.brow(at: Int(headX) - 2, y: Int(headY) - 3, style: p.brow)
        if p.blush {
            c.blush(at: Int(headX) - 1, y: Int(headY) + 3)
        }

        c.effects(p.effect, x: Int(headX) + 1, y: Int(headY) - 6, species: .penguin)
    }

    static func drawSlidingPenguin(_ c: inout PetCanvas, pose p: PetPose) {
        let y = 22.4 + Double(p.bodyOffsetY)
        // Body horizontal on the belly, head forward.
        c.fillEllipse(cx: 17.5, cy: y, rx: 9.2, ry: 4.4, ink: .body, outline: true)
        c.fillEllipse(cx: 17.8, cy: y + 1.1, rx: 7.2, ry: 2.7, ink: .belly)
        c.fillEllipse(cx: 24.4, cy: y - 2.3, rx: 4.5, ry: 4.0, ink: .body, outline: true)
        c.fillEllipse(cx: 24.7, cy: y - 1.8, rx: 3.0, ry: 2.7, ink: .belly)
        c.fillTriangle(
            PetPoint(x: 27.2, y: y - 3.0),
            PetPoint(x: 31.5, y: y - 2.2),
            PetPoint(x: 27.4, y: y - 0.6),
            ink: .accent,
            outline: true
        )
        // Flipper and feet trail behind.
        c.fillEllipse(cx: 9.3, cy: y - 2.2, rx: 2.0, ry: 3.2, ink: .shade, outline: true)
        c.limb(x: 10, y: Int(y) - 1, width: 4, height: 2, fill: .accent, paw: .accentDark)
        c.limb(x: 17, y: Int(y) - 1, width: 4, height: 2, fill: .accent, paw: .accentDark)
        c.eye(at: 24, y: Int(y) - 4, style: p.eye)
        c.mouth(at: 26, y: Int(y) - 1, style: .none)
        c.fillTriangle(
            PetPoint(x: 24.5, y: y - 4.5),
            PetPoint(x: 25.5, y: y - 7.5),
            PetPoint(x: 27.0, y: y - 4.0),
            ink: .body,
            outline: true
        )
        c.effects(p.effect, x: 8, y: Int(y) - 2, species: .penguin)
    }

    static func drawFox(_ c: inout PetCanvas, pose p: PetPose) {
        let lie = p.bodyPose == .lie
        let crouch = p.bodyPose == .crouch
        let leap = p.bodyPose == .leap
        let bodyY = (lie ? 22.0 : 20.0) + Double(p.bodyOffsetY) + (crouch ? 1.5 : 0) - (leap ? 1 : 0)
        let headX = 23.5 + Double(p.headOffsetX) + Double(p.bodySway) * 0.5
        let headY = (lie ? 18.2 : 14.2) + Double(p.bodyOffsetY + p.headOffsetY) + (crouch ? 1 : 0)

        c.groundShadow(rx: lie ? 12 : 9.5)

        // A big, low-sweeping fox brush with a cream tip.
        let swing = p.tailSwing * 1.8
        let tailBase = PetPoint(x: 10.5, y: bodyY + 0.5)
        let tailMid = PetPoint(x: 5.4, y: bodyY + 1.2 + swing)
        let tailTip = PetPoint(x: 3.0 + (lie ? 1 : 0), y: (lie ? 22.5 : 13.5) + swing * 1.3)
        c.stroke([tailBase, tailMid, tailTip], width: 4.5, ink: .body, outline: true)
        c.fillEllipse(cx: tailTip.x + 0.4, cy: tailTip.y + 0.8, rx: 2.4, ry: 2.8, ink: .belly)
        c.tint(.belly, to: .body, cx: tailTip.x + 1.2, cy: tailTip.y - 1.3, rx: 1.3, ry: 1.1)
        c.set(2, Int(tailTip.y) - 2, .shade)

        if !lie {
            c.limb(x: 11 + p.legBack, y: 22 - p.legBackLift + p.bodyOffsetY, width: 3, height: 4, fill: .accentDark, paw: .belly)
        }

        c.texturedBody(cx: 15.5, cy: bodyY, rx: 8.4, ry: 4.9)
        c.fillEllipse(cx: 18.0, cy: bodyY + 2.0, rx: 4.7, ry: 1.9, ink: .belly)

        if !lie {
            c.limb(x: 19 + p.legFront, y: 22 - p.legFrontLift + p.bodyOffsetY, width: 3, height: 4, fill: .accentDark, paw: .belly)
        }

        c.fillEllipse(cx: headX, cy: headY, rx: 5.7, ry: 5.0, ink: .body, outline: true)
        c.tint(.body, to: .light, cx: headX - 0.8, cy: headY - 2, rx: 2.5, ry: 1.7)
        // Pointed snout.
        c.fillTriangle(
            PetPoint(x: headX + 3.3, y: headY + 0.2),
            PetPoint(x: headX + 8.4, y: headY + 2.0),
            PetPoint(x: headX + 3.5, y: headY + 4.2),
            ink: .belly,
            outline: true
        )
        c.fillEllipse(cx: headX + 4.5, cy: headY + 3.2, rx: 2.5, ry: 1.9, ink: .belly)
        c.set(Int(headX) + 7, Int(headY) + 2, .dark)
        c.set(Int(headX) + 7, Int(headY) + 3, .accentDark)

        // Tall fox ears.
        let earDrop = Double(p.earDroop) * 0.8
        c.fillTriangle(
            PetPoint(x: headX - 5.0, y: headY - 3.8 + earDrop),
            PetPoint(x: headX - 3.4, y: headY - 11.2 + earDrop * 1.2),
            PetPoint(x: headX - 0.2, y: headY - 3.5 + earDrop),
            ink: .body,
            outline: true
        )
        c.fillTriangle(
            PetPoint(x: headX - 3.8, y: headY - 4.3 + earDrop),
            PetPoint(x: headX - 3.0, y: headY - 8.8 + earDrop),
            PetPoint(x: headX - 1.3, y: headY - 4.0 + earDrop),
            ink: .accent
        )
        c.fillTriangle(
            PetPoint(x: headX + 0.4, y: headY - 3.8 + earDrop),
            PetPoint(x: headX + 2.8, y: headY - 10.4 + earDrop * 1.2),
            PetPoint(x: headX + 4.8, y: headY - 2.8 + earDrop),
            ink: .body,
            outline: true
        )
        c.fillTriangle(
            PetPoint(x: headX + 1.4, y: headY - 4.3 + earDrop),
            PetPoint(x: headX + 2.8, y: headY - 8.2 + earDrop),
            PetPoint(x: headX + 3.8, y: headY - 3.8 + earDrop),
            ink: .accent
        )

        c.eye(at: Int(headX) + 1, y: Int(headY) - 1, style: p.eye)
        c.brow(at: Int(headX) - 1, y: Int(headY) - 3, style: p.brow)
        c.mouth(at: Int(headX) + 3, y: Int(headY) + 3, style: p.mouth)
        if p.blush {
            c.blush(at: Int(headX) + 1, y: Int(headY) + 2)
        }

        c.effects(p.effect, x: Int(headX) + 1, y: Int(headY) - 6, species: .fox)
    }

    static func drawDuck(_ c: inout PetCanvas, pose p: PetPose) {
        let lie = p.bodyPose == .lie
        let crouch = p.bodyPose == .crouch
        let leap = p.bodyPose == .leap
        let bodyY = (lie ? 22.2 : 20.3) + Double(p.bodyOffsetY) + (crouch ? 1 : 0) - (leap ? 1 : 0)
        let headX = 23.3 + Double(p.headOffsetX) + Double(p.bodySway) * 0.6
        let headY = (lie ? 18.4 : 12.3) + Double(p.bodyOffsetY + p.headOffsetY) + (crouch ? 1 : 0)

        c.groundShadow(rx: lie ? 9 : 8)
        // Upturned tail feather.
        c.fillTriangle(
            PetPoint(x: 9.2, y: bodyY - 1.0),
            PetPoint(x: 5.5, y: bodyY - 5.0 + p.tailSwing),
            PetPoint(x: 10.5, y: bodyY - 2.5),
            ink: .body,
            outline: true
        )

        c.texturedBody(cx: 16, cy: bodyY, rx: 7.8, ry: 5.3)
        c.fillEllipse(cx: 16, cy: bodyY + 2.0, rx: 4.6, ry: 1.8, ink: .belly)

        if !lie {
            c.limb(x: 13 + p.legBack, y: 24 - p.legBackLift + p.bodyOffsetY, width: 3, height: 2, fill: .accent, paw: .accentDark)
            c.limb(x: 19 + p.legFront, y: 24 - p.legFrontLift + p.bodyOffsetY, width: 3, height: 2, fill: .accent, paw: .accentDark)
        }

        // Wing.
        if p.wingUp {
            c.fillEllipse(cx: 11.3, cy: bodyY - 4.4, rx: 5.2, ry: 2.1, ink: .light, outline: true)
            c.tint(.light, to: .shade, cx: 12.0, cy: bodyY - 3.5, rx: 3.5, ry: 1.0, parity: 0)
        } else {
            c.fillEllipse(cx: 16.2, cy: bodyY - 0.1, rx: 4.3, ry: 3.1, ink: .light, outline: true)
            c.tint(.light, to: .shade, cx: 17.0, cy: bodyY + 1.3, rx: 2.8, ry: 1.1, parity: 0)
        }

        // Head and bill.
        c.fillEllipse(cx: headX, cy: headY, rx: 4.9, ry: 4.6, ink: .body, outline: true)
        c.tint(.body, to: .light, cx: headX - 0.5, cy: headY - 1.5, rx: 2.0, ry: 1.4)
        c.fillTriangle(
            PetPoint(x: headX + 3.8, y: headY - 0.2),
            PetPoint(x: headX + 8.8, y: headY + 0.9),
            PetPoint(x: headX + 3.8, y: headY + 2.4),
            ink: .accent,
            outline: true
        )
        c.fillRect(x: Int(headX) + 5, y: Int(headY) + 2, width: 2, height: 1, ink: .accentDark)
        c.eye(at: Int(headX), y: Int(headY) - 1, style: p.eye)
        c.brow(at: Int(headX) - 2, y: Int(headY) - 3, style: p.brow)
        if p.blush {
            c.blush(at: Int(headX) - 1, y: Int(headY) + 2)
        }

        c.effects(p.effect, x: Int(headX) + 1, y: Int(headY) - 6, species: .duck)
    }

    static func drawAxolotl(_ c: inout PetCanvas, pose p: PetPose) {
        let lie = p.bodyPose == .lie
        let crouch = p.bodyPose == .crouch
        let leap = p.bodyPose == .leap
        let float: Double = (!lie && !crouch) ? -2 : 0
        let bodyY = (lie ? 23.0 : 20.8) + Double(p.bodyOffsetY) + float - (leap ? 0.5 : 0)
        let headX = 23.4 + Double(p.headOffsetX) + Double(p.bodySway) * 0.6
        let headY = (lie ? 19.0 : 16.8) + Double(p.bodyOffsetY + p.headOffsetY) + (crouch ? 1 : 0)

        c.groundShadow(rx: lie ? 9.5 : 8.5)

        // Big, wavy tail fin. It sits high so the silhouette reads as an axolotl.
        let tailPhase = p.tailSwing * 1.4
        c.fillEllipse(cx: 6.4, cy: bodyY - 1.2, rx: 5.4, ry: 4.5, ink: .belly, outline: true)
        c.fillTriangle(
            PetPoint(x: 4.2, y: bodyY + 1.0),
            PetPoint(x: 0.8, y: bodyY - 1.8 + tailPhase),
            PetPoint(x: 7.0, y: bodyY - 5.2),
            ink: .belly,
            outline: true
        )
        c.tint(.belly, to: .accent, cx: 4.4, cy: bodyY - 2.4, rx: 2.8, ry: 1.9)
        c.set(4, Int(bodyY) - 4, .accentDark)
        c.set(3, Int(bodyY) - 2, .accentDark)
        c.set(5, Int(bodyY) - 1, .accentDark)
        c.set(2, Int(bodyY), .accentDark)

        if !lie {
            c.limb(x: 10 + p.legBack, y: 24 - p.legBackLift + p.bodyOffsetY, width: 2, height: 3, fill: .shade, paw: .accent)
        }

        c.texturedBody(cx: 15.0, cy: bodyY, rx: 8.3, ry: 4.5)
        c.fillEllipse(cx: 17.0, cy: bodyY + 2.0, rx: 5.0, ry: 1.5, ink: .belly)

        if !lie {
            c.limb(x: 21 + p.legFront, y: 24 - p.legFrontLift + p.bodyOffsetY, width: 2, height: 3, fill: .body, paw: .accent)
        }

        c.fillEllipse(cx: headX, cy: headY, rx: 6.3, ry: 5.2, ink: .body, outline: true)
        c.tint(.body, to: .light, cx: headX - 1, cy: headY - 2.5, rx: 2.6, ry: 1.7)
        c.fillEllipse(cx: headX + 1.8, cy: headY + 1.6, rx: 3.4, ry: 2.2, ink: .belly)
        c.set(Int(headX) - 1, Int(headY) - 3, .accentDark)
        c.set(Int(headX), Int(headY) - 3, .accentDark)
        c.set(16, Int(bodyY) - 2, .accent)
        c.set(12, Int(bodyY), .accent)

        // Three feathery external gills, drawn over the shoulder so they stay visible.
        let gillBase = PetPoint(x: headX - 2.7, y: headY - 0.7)
        let fronds: [[PetPoint]] = [
            [gillBase, PetPoint(x: headX - 6.8, y: headY - 4.8 + tailPhase), PetPoint(x: headX - 9.0, y: headY - 5.4 + tailPhase)],
            [gillBase.lerp(to: PetPoint(x: headX - 2.4, y: headY + 1.0), t: 0.3), PetPoint(x: headX - 8.4, y: headY - 0.8 + tailPhase), PetPoint(x: headX - 10.5, y: headY - 0.5 + tailPhase)],
            [gillBase.lerp(to: PetPoint(x: headX - 2.0, y: headY + 2.0), t: 0.65), PetPoint(x: headX - 7.4, y: headY + 3.0 + tailPhase), PetPoint(x: headX - 9.4, y: headY + 3.8 + tailPhase)]
        ]
        for frond in fronds {
            c.stroke(frond, width: 1.5, ink: .accent, outline: true)
            if let tip = frond.last {
                c.set(Int(tip.x), Int(tip.y), .accentDark)
                c.set(Int(tip.x) + 1, Int(tip.y), .accentDark)
            }
        }

        c.eye(at: Int(headX) + 1, y: Int(headY) - 1, style: p.eye)
        c.brow(at: Int(headX) - 1, y: Int(headY) - 3, style: p.brow)
        c.mouth(at: Int(headX) + 3, y: Int(headY) + 3, style: p.mouth == .grin ? .smile : p.mouth)
        if p.blush {
            c.blush(at: Int(headX) + 1, y: Int(headY) + 2)
        }

        c.effects(p.effect, x: Int(headX) + 1, y: Int(headY) - 7, species: .axolotl)
    }

    static func drawRaccoon(_ c: inout PetCanvas, pose p: PetPose) {
        let lie = p.bodyPose == .lie
        let crouch = p.bodyPose == .crouch
        let leap = p.bodyPose == .leap
        let bodyY = (lie ? 22.1 : 20.0) + Double(p.bodyOffsetY) + (crouch ? 1.5 : 0) - (leap ? 1 : 0)
        let headX = 23.2 + Double(p.headOffsetX) + Double(p.bodySway) * 0.5
        let headY = (lie ? 18.5 : 14.4) + Double(p.bodyOffsetY + p.headOffsetY) + (crouch ? 1 : 0)

        c.groundShadow(rx: lie ? 10.5 : 8.5)

        // Ringed tail.
        let tailSwing = p.tailSwing * 1.5
        let tailPoints = [
            PetPoint(x: 11.0, y: bodyY + 1.0),
            PetPoint(x: 6.5, y: bodyY + 0.5 + tailSwing),
            PetPoint(x: 4.2, y: (lie ? 22.0 : 12.0) + tailSwing * 1.4)
        ]
        c.stroke(tailPoints, width: 4.2, ink: .body, outline: true)
        for (index, point) in tailPoints.enumerated() where index > 0 {
            c.fillEllipse(cx: point.x + 0.4, cy: point.y - 1.0, rx: 1.7, ry: 1.4, ink: .accentDark)
        }
        c.fillEllipse(cx: tailPoints[2].x + 0.6, cy: tailPoints[2].y + 1.4, rx: 2.1, ry: 1.8, ink: .accentDark)

        if !lie {
            c.limb(x: 11 + p.legBack, y: 22 - p.legBackLift + p.bodyOffsetY, width: 3, height: 4, fill: .shade, paw: .accentDark)
        }

        c.texturedBody(cx: 15.0, cy: bodyY, rx: 8.0, ry: 5.0)
        c.fillEllipse(cx: 17.5, cy: bodyY + 2.1, rx: 4.5, ry: 1.8, ink: .belly)
        // Cool gray chest tuft.
        c.fillEllipse(cx: 19.8, cy: bodyY - 0.5, rx: 2.6, ry: 2.2, ink: .light)

        if !lie {
            c.limb(x: 19 + p.legFront, y: 22 - p.legFrontLift + p.bodyOffsetY, width: 3, height: 4, fill: .body, paw: .accentDark)
        }

        c.fillEllipse(cx: headX, cy: headY, rx: 6.0, ry: 5.2, ink: .body, outline: true)
        c.fillEllipse(cx: headX + 2.0, cy: headY + 1.0, rx: 4.4, ry: 3.8, ink: .belly)
        // Dark bandit mask, with a cream patch so the eye stays readable.
        c.fillRect(x: Int(headX) - 5, y: Int(headY) - 2, width: 10, height: 3, ink: .accentDark)
        c.fillRect(x: Int(headX) - 4, y: Int(headY) + 1, width: 2, height: 1, ink: .accentDark)
        c.fillRect(x: Int(headX) + 3, y: Int(headY) + 1, width: 2, height: 1, ink: .accentDark)
        c.fillEllipse(cx: headX + 1.1, cy: headY - 0.4, rx: 2.5, ry: 1.9, ink: .belly)
        c.fillEllipse(cx: headX + 4.6, cy: headY + 2.5, rx: 2.1, ry: 1.7, ink: .belly)
        c.set(Int(headX) + 7, Int(headY) + 2, .dark)

        // Pointy ears.
        c.fillTriangle(
            PetPoint(x: headX - 5.0, y: headY - 3.7),
            PetPoint(x: headX - 3.6, y: headY - 9.4),
            PetPoint(x: headX - 0.6, y: headY - 3.6),
            ink: .body,
            outline: true
        )
        c.fillTriangle(
            PetPoint(x: headX + 0.3, y: headY - 3.8),
            PetPoint(x: headX + 2.6, y: headY - 9.8),
            PetPoint(x: headX + 4.8, y: headY - 3.0),
            ink: .body,
            outline: true
        )
        c.fillTriangle(
            PetPoint(x: headX + 1.4, y: headY - 4.2),
            PetPoint(x: headX + 2.6, y: headY - 8.0),
            PetPoint(x: headX + 3.8, y: headY - 3.8),
            ink: .accentDark
        )

        c.eye(at: Int(headX) + 1, y: Int(headY) - 1, style: p.eye)
        c.brow(at: Int(headX) - 1, y: Int(headY) - 3, style: p.brow)
        c.mouth(at: Int(headX) + 4, y: Int(headY) + 4, style: p.mouth == .grin ? .small : p.mouth)
        if p.blush {
            c.blush(at: Int(headX) + 1, y: Int(headY) + 2)
        }

        c.effects(p.effect, x: Int(headX) + 1, y: Int(headY) - 6, species: .raccoon)
    }

    static func drawHamster(_ c: inout PetCanvas, pose p: PetPose) {
        if p.bodyPose == .roll {
            drawRollingHamster(&c, pose: p)
            return
        }

        let lie = p.bodyPose == .lie
        let crouch = p.bodyPose == .crouch
        let leap = p.bodyPose == .leap
        let bodyY = (lie ? 22.4 : 20.0) + Double(p.bodyOffsetY) + (crouch ? 1 : 0) - (leap ? 1 : 0)
        let headX = 22.5 + Double(p.headOffsetX) + Double(p.bodySway) * 0.5
        let headY = (lie ? 18.6 : 15.0) + Double(p.bodyOffsetY + p.headOffsetY) + (crouch ? 1 : 0)

        c.groundShadow(rx: lie ? 9.5 : 8)

        if !lie {
            c.limb(x: 12 + p.legBack, y: 23 - p.legBackLift + p.bodyOffsetY, width: 3, height: 3, fill: .shade, paw: .accent)
        }

        c.texturedBody(cx: 16.5, cy: bodyY, rx: 8.0, ry: 6.4)
        c.fillEllipse(cx: 17.0, cy: bodyY + 2.6, rx: 5.6, ry: 2.6, ink: .belly)

        if !lie {
            c.limb(x: 19 + p.legFront, y: 23 - p.legFrontLift + p.bodyOffsetY, width: 3, height: 3, fill: .body, paw: .accent)
        }

        c.fillEllipse(cx: headX, cy: headY, rx: 5.7, ry: 5.3, ink: .body, outline: true)
        c.tint(.body, to: .light, cx: headX - 1, cy: headY - 2, rx: 2.5, ry: 1.8)

        // Big cheek pouch.
        c.fillEllipse(cx: headX + 1.7, cy: headY + 2.2, rx: 4.0, ry: 3.2, ink: .light, outline: true)
        c.fillEllipse(cx: headX + 4.0, cy: headY + 2.7, rx: 2.0, ry: 1.7, ink: .belly)
        c.tint(.belly, to: .shade, cx: headX + 5.3, cy: headY + 3.2, rx: 1.2, ry: 0.8)

        // Round ears.
        c.fillEllipse(cx: headX - 3.7, cy: headY - 5.2, rx: 2.7, ry: 2.5, ink: .body, outline: true)
        c.fillEllipse(cx: headX - 3.7, cy: headY - 5.2, rx: 1.3, ry: 1.2, ink: .accent)
        c.fillEllipse(cx: headX + 1.2, cy: headY - 5.8, rx: 2.5, ry: 2.3, ink: .body, outline: true)
        c.fillEllipse(cx: headX + 1.2, cy: headY - 5.8, rx: 1.2, ry: 1.1, ink: .accent)

        c.eye(at: Int(headX) + 1, y: Int(headY) - 1, style: p.eye)
        c.brow(at: Int(headX) - 1, y: Int(headY) - 3, style: p.brow)
        c.set(Int(headX) + 5, Int(headY) + 2, .accentDark)
        c.set(Int(headX) + 5, Int(headY) + 3, .accent)
        c.mouth(at: Int(headX) + 4, y: Int(headY) + 4, style: p.mouth)
        if p.blush {
            c.blush(at: Int(headX) + 2, y: Int(headY) + 1)
        }
        // Whiskers.
        c.line(from: PetPoint(x: headX + 5, y: headY + 2), to: PetPoint(x: headX + 8, y: headY + 1), ink: .outline)
        c.line(from: PetPoint(x: headX + 5, y: headY + 3), to: PetPoint(x: headX + 8, y: headY + 4), ink: .outline)
        // Tiny tail.
        c.fillEllipse(cx: 8.0, cy: bodyY - 1.0, rx: 1.4, ry: 1.2, ink: .accent, outline: true)

        c.effects(p.effect, x: Int(headX) + 1, y: Int(headY) - 6, species: .hamster)
    }

    static func drawRollingHamster(_ c: inout PetCanvas, pose p: PetPose) {
        let centerY = 20.0 + Double(p.bodyOffsetY)
        c.groundShadow(rx: 8.2)
        c.fillEllipse(cx: 16, cy: centerY, rx: 8.2, ry: 7.2, ink: .body, outline: true)
        c.tint(.body, to: .shade, cx: 18, cy: centerY + 3.4, rx: 6.2, ry: 2.5, parity: 0)
        c.tint(.body, to: .light, cx: 13, cy: centerY - 3.4, rx: 4.0, ry: 2.4)
        // Curled paws and cheek peeking from the ball.
        c.fillEllipse(cx: 21.5, cy: centerY - 0.8, rx: 3.0, ry: 2.7, ink: .belly)
        c.set(23, Int(centerY) - 2, .accentDark)
        c.set(22, Int(centerY) + 1, .accent)
        c.fillEllipse(cx: 11.5, cy: centerY + 4.2, rx: 1.8, ry: 1.2, ink: .accent)
        c.fillEllipse(cx: 19.5, cy: centerY + 4.7, rx: 1.8, ry: 1.2, ink: .accent)
        c.fillRect(x: 8, y: Int(centerY) + 5, width: 2, height: 1, ink: .outline)
        c.fillRect(x: 12, y: Int(centerY) + 6, width: 2, height: 1, ink: .outline)
        c.fillRect(x: 22, y: Int(centerY) + 5, width: 2, height: 1, ink: .outline)
        // Motion marks.
        c.set(3, Int(centerY) + 2, .white)
        c.set(4, Int(centerY) + 2, .white)
        c.set(2, Int(centerY) + 4, .white)
        c.set(3, Int(centerY) + 4, .white)
        c.set(27, Int(centerY) - 4, .white)
        c.set(28, Int(centerY) - 4, .white)
        c.effects(p.effect, x: 21, y: Int(centerY) - 8, species: .hamster)
    }
}
