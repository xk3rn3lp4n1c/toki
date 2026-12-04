import SwiftUI
import Combine

// MARK: - Roaming context

struct PetRoamContext {
    let species: PetSpecies
    let temperament: PetTemperament
    let isRunning: Bool
    let mode: SessionMode
    let isHovered: Bool
    let celebration: Bool
    let remaining: TimeInterval
    let presentation: WidgetPresentation
    let size: CGSize
    let petPixelScale: CGFloat
    let laneInset: CGFloat
}

// MARK: - Engine

@MainActor
final class PetRoamEngine: ObservableObject {
    @Published private(set) var x: CGFloat = 0.68
    @Published private(set) var direction: CGFloat = -1
    @Published private(set) var animation: PetAnimation = .idle
    @Published private(set) var frameIndex = 0

    private var lastTick: Date?
    private var lastActivity = Date()
    private var lastSpecies: PetSpecies?
    private var currentTarget: PetAnimation?
    private var frameClock: TimeInterval = 0

    private var override: PetAnimation?
    private var overrideUntil = Date.distantPast
    private var pauseUntil = Date.distantPast
    private var pauseAnimation = PetAnimation.idle
    private var nextDecision = Date.distantPast
    private var nextTrickAllowed = Date.distantPast

    private var wasRunning = false
    private var wasHovered = false
    private var wasCelebrating = false
    private var lastRemaining: TimeInterval = 0
    private var idleSadShown = false
    private var idleTiredShown = false

    func reset() {
        currentTarget = nil
        frameClock = 0
        override = nil
        overrideUntil = .distantPast
        pauseUntil = .distantPast
        nextDecision = .distantPast
    }

    func tick(now: Date, context: PetRoamContext) {
        guard let previousTick = lastTick else {
            lastTick = now
            lastActivity = now
            lastSpecies = context.species
            wasRunning = context.isRunning
            wasHovered = context.isHovered
            wasCelebrating = context.celebration
            lastRemaining = context.remaining
            animation = context.isRunning ? .walk : .idle
            frameIndex = 0
            return
        }

        let dt = min(0.25, max(0, now.timeIntervalSince(previousTick)))
        let previousRemaining = lastRemaining
        lastTick = now
        lastRemaining = context.remaining

        if lastSpecies != context.species {
            lastSpecies = context.species
            reset()
        }

        // Any interaction or an active timer keeps the pet feeling social.
        if context.isRunning || context.isHovered || context.celebration {
            lastActivity = now
        }

        // Small event reactions.
        if context.celebration && !wasCelebrating {
            override = .happy
            overrideUntil = now.addingTimeInterval(2.6)
            pauseUntil = .distantPast
            nextDecision = overrideUntil
        }
        if context.isHovered && !wasHovered {
            override = .happy
            overrideUntil = now.addingTimeInterval(1.5)
            pauseUntil = .distantPast
            nextDecision = overrideUntil
        }
        if context.isHovered == false && wasHovered {
            // Let the pet take a beat after the cursor leaves.
            nextDecision = max(nextDecision, now.addingTimeInterval(0.8))
        }
        if context.isRunning != wasRunning {
            if context.isRunning {
                override = .happy
                overrideUntil = now.addingTimeInterval(1.0)
                nextDecision = overrideUntil
                nextTrickAllowed = now.addingTimeInterval(8)
            } else if !context.celebration {
                let wasReset = context.remaining > previousRemaining + 20
                override = wasReset ? .angry : .sad
                overrideUntil = now.addingTimeInterval(wasReset ? 1.9 : 2.1)
                nextDecision = overrideUntil
            }
        }

        let idleFor = now.timeIntervalSince(lastActivity)
        let isResting = !context.isRunning && !context.isHovered && !context.celebration

        if !isResting {
            idleSadShown = false
            idleTiredShown = false
        } else {
            // A quiet pet gets a short case of the blues, then a yawn, then
            // eventually curls up for a nap. The moods come and go instead of
            // leaving the little thing moping all afternoon.
            if idleFor > 24, !idleSadShown {
                idleSadShown = true
                override = .sad
                overrideUntil = now.addingTimeInterval(4.2)
                nextDecision = overrideUntil
            }
            if idleFor > 52, !idleTiredShown {
                idleTiredShown = true
                override = .tired
                overrideUntil = now.addingTimeInterval(4.6)
                nextDecision = overrideUntil
            }
        }

        var target: PetAnimation
        var shouldMove = false

        if let activeOverride = override, now < overrideUntil {
            target = activeOverride
        } else {
            if override != nil {
                override = nil
            }

            if context.celebration {
                target = .happy
            } else if idleFor > 95 && isResting {
                target = .sleep
            } else if context.isRunning && context.mode == .focus && context.remaining <= 5.5 {
                target = .angry
            } else if now < pauseUntil {
                target = pauseAnimation
            } else {
                target = .walk
                shouldMove = true

                if now >= nextDecision {
                    decideNextAction(now: now, context: context)
                    // The decision can start a pause or a trick immediately.
                    if let activeOverride = override, now < overrideUntil {
                        target = activeOverride
                        shouldMove = false
                    } else if now < pauseUntil {
                        target = pauseAnimation
                        shouldMove = false
                    }
                }
            }
        }

        if shouldMove {
            let petWidth = 32 * context.petPixelScale
            let available = max(1, context.size.width - petWidth - context.laneInset * 2)
            var speed = context.species.roamSpeed * context.temperament.speedMultiplier
            speed *= gaitSpeedMultiplier(context.species, frame: frameIndex)
            if context.mode != .focus && context.isRunning {
                speed *= 1.15
            }
            let normalizedDelta = CGFloat(speed) * CGFloat(dt) / available
            x += direction * normalizedDelta

            if x <= 0.02 {
                x = 0.02
                direction = 1
                if Bool.random() && now >= nextTrickAllowed {
                    nextTrickAllowed = now.addingTimeInterval(10)
                    pauseUntil = now.addingTimeInterval(1.0)
                    pauseAnimation = .curious
                }
            } else if x >= 0.98 {
                x = 0.98
                direction = -1
                if Bool.random() && now >= nextTrickAllowed {
                    nextTrickAllowed = now.addingTimeInterval(10)
                    pauseUntil = now.addingTimeInterval(1.0)
                    pauseAnimation = .curious
                }
            }
        }

        updateAnimation(target: target, dt: dt, species: context.species, temperament: context.temperament)

        wasRunning = context.isRunning
        wasHovered = context.isHovered
        wasCelebrating = context.celebration
    }

    private func decideNextAction(now: Date, context: PetRoamContext) {
        let roll = Double.random(in: 0...1)
        let trickChance = context.temperament.trickChance
        let pauseChance = context.temperament.pauseChance

        if now >= nextTrickAllowed, roll < trickChance {
            override = .trick
            let total = Double(PetAnimation.trick.frameCount) * PetAnimation.trick.baseFrameDuration
            overrideUntil = now.addingTimeInterval(total + 0.03)
            nextDecision = overrideUntil
            nextTrickAllowed = now.addingTimeInterval(Double.random(in: 9...17))
            pauseUntil = .distantPast
            return
        }

        if roll < trickChance + pauseChance {
            let pauseLength = Double.random(in: 1.6...4.2)
            pauseUntil = now.addingTimeInterval(pauseLength)
            pauseAnimation = Bool.random(probability: 0.28) ? .curious : .idle
            nextDecision = pauseUntil
            if Bool.random(probability: 0.35) {
                direction *= -1
            }
            return
        }

        // Mostly wandering, with occasional happy little skip during a break.
        if context.isRunning && context.mode != .focus && Bool.random(probability: 0.2) {
            override = .happy
            overrideUntil = now.addingTimeInterval(1.1)
            nextDecision = overrideUntil
            return
        }

        nextDecision = now.addingTimeInterval(Double.random(in: 2.8...6.4))
    }

    private func updateAnimation(
        target: PetAnimation,
        dt: TimeInterval,
        species: PetSpecies,
        temperament: PetTemperament
    ) {
        if currentTarget != target {
            currentTarget = target
            frameClock = 0
            frameIndex = 0
            if animation != target {
                animation = target
            }
        } else {
            frameClock += dt
        }

        let baseDuration = PetSpriteRenderer.frameDuration(species: species, animation: target)
        let duration = baseDuration / (target == .walk ? max(0.7, temperament.speedMultiplier * 0.82 + 0.18) : 1)
        let elapsed = Int(frameClock / max(0.03, duration))
        // A trick is a one-shot: play all four stages, then hold the landing
        // pose until the engine returns to roaming.
        let index = target == .trick
            ? min(elapsed, target.frameCount - 1)
            : elapsed % target.frameCount
        if frameIndex != index {
            frameIndex = index
        }
    }

    private func gaitSpeedMultiplier(_ species: PetSpecies, frame: Int) -> Double {
        let phase = Double(frame) / Double(PetAnimation.walk.frameCount)
        switch species.gait {
        case .hop:
            return 0.45 + 1.1 * abs(sin(phase * .pi * 2))
        case .waddle:
            return 0.8 + 0.35 * abs(sin(phase * .pi * 2))
        case .scurry:
            return 0.7 + 0.65 * abs(sin(phase * .pi * 4))
        case .sneak:
            return 0.62 + 0.12 * sin(phase * .pi * 2)
        case .swim:
            return 0.82 + 0.3 * sin(phase * .pi * 2)
        case .plod:
            return 0.78
        case .prance:
            return 0.9 + 0.2 * abs(sin(phase * .pi * 4))
        default:
            return 1
        }
    }

}

private extension Bool {
    static func random(probability: Double) -> Bool {
        Double.random(in: 0...1) < probability
    }
}

// MARK: - Roaming view

struct PetRoamView: View {
    @ObservedObject var model: TokiModel
    let presentation: WidgetPresentation
    let containerSize: CGSize

    @StateObject private var engine = PetRoamEngine()
    private let ticker = Timer.publish(every: 1.0 / 12.0, on: .main, in: .common).autoconnect()

    private var pixelScale: CGFloat {
        model.petPixelScale(for: presentation)
    }

    private var petSize: CGSize {
        CGSize(width: 32 * pixelScale, height: 28 * pixelScale)
    }

    private var laneInset: CGFloat {
        presentation == .full ? 12 : 3
    }

    private var laneY: CGFloat {
        // The pet is a background layer: it is pinned to the bottom edge so
        // the controls above never have to make room for it.
        containerSize.height - petSize.height / 2
    }

    var body: some View {
        let frame = PetSpriteRenderer.frame(
            species: model.petSpecies,
            animation: engine.animation,
            index: engine.frameIndex,
            coat: model.petCoatRGB(for: model.petSpecies)
        )
        let palette = PetPalette(species: model.petSpecies, coat: model.petCoatRGB(for: model.petSpecies))
        let available = max(1, containerSize.width - petSize.width - laneInset * 2)
        let laneX = laneInset + petSize.width / 2 + available * engine.x

        ZStack(alignment: .topLeading) {
            PetSpriteView(frame: frame, palette: palette, pixelScale: pixelScale)
                .frame(width: petSize.width, height: petSize.height)
                .scaleEffect(x: engine.direction < 0 ? -1 : 1, y: 1, anchor: .center)
                .position(x: laneX, y: laneY)
                .allowsHitTesting(false)
        }
        .frame(width: containerSize.width, height: containerSize.height)
        .allowsHitTesting(false)
        .onReceive(ticker) { now in
            let context = PetRoamContext(
                species: model.petSpecies,
                temperament: model.petTemperament,
                isRunning: model.isRunning,
                mode: model.mode,
                isHovered: model.isHovered,
                celebration: model.celebration != nil,
                remaining: model.remaining,
                presentation: presentation,
                size: containerSize,
                petPixelScale: pixelScale,
                laneInset: laneInset
            )
            engine.tick(now: now, context: context)
        }
        .onChange(of: model.petSpecies) { _, _ in
            engine.reset()
        }
    }
}

// MARK: - Sprite view

struct PetSpriteView: View {
    let frame: PetFrame
    let palette: PetPalette
    var pixelScale: CGFloat = 1

    var body: some View {
        Canvas(opaque: false, rendersAsynchronously: false) { context, _ in
            for y in 0..<frame.height {
                var x = 0
                while x < frame.width {
                    let ink = frame.ink(x: x, y: y)
                    guard let color = palette.color(for: ink) else {
                        x += 1
                        continue
                    }

                    var end = x + 1
                    while end < frame.width, frame.ink(x: end, y: y) == ink {
                        end += 1
                    }

                    let rect = CGRect(
                        x: CGFloat(x) * pixelScale,
                        y: CGFloat(y) * pixelScale,
                        width: CGFloat(end - x) * pixelScale,
                        height: pixelScale
                    )
                    context.fill(
                        Path(rect),
                        with: .color(
                            Color(
                                .sRGB,
                                red: Double(color.r) / 255,
                                green: Double(color.g) / 255,
                                blue: Double(color.b) / 255,
                                opacity: Double(color.a) / 255
                            )
                        )
                    )
                    x = end
                }
            }
        }
        .frame(width: CGFloat(frame.width) * pixelScale, height: CGFloat(frame.height) * pixelScale)
        .accessibilityHidden(true)
    }
}
