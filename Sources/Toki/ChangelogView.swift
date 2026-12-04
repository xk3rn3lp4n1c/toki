import SwiftUI

// MARK: - App metadata

enum AppInfo {
    static let version = "2.0.0"
    static let releaseDate = "2026-12-05"
    static let build = "2"

    static let releases: [AppRelease] = [
        AppRelease(
            id: "2.0.0",
            version: "2.0.0",
            date: "December 5, 2026",
            headline: "Pixel companions, circular progress, and a calmer layout",
            summary: "Ten tiny animals move into the widget, color control gets a wheel and hex input, and the interface gets quieter.",
            details: [
                "Added ten pixel companions: cat, corgi, frog, capybara, penguin, fox, duck, axolotl, raccoon, and hamster.",
                "Every companion has 32 unique hand-drawn frames, its own gait and signature trick, plus happy, sad, angry, tired, sleepy, and curious moods.",
                "Companions react to the timer: they celebrate completions, look up on hover, get sad after a quiet pause, and doze off when you are away.",
                "Added companion settings for species, temperament, separate full and mini pet sizes, and per-animal coat colors.",
                "Added a More colors popover with an interactive hue/saturation wheel, a brightness slider, and a hex color input with 3- or 6-digit support.",
                "Replaced the full and mini linear progress bars with a circular progress ring around the play/pause button.",
                "Reduced the full widget height now that the progress bar no longer needs its own row.",
                "Added independent countdown size sliders for the full and mini layouts.",
                "Settings now scrolls without a visible scrollbar, keeps the footer fixed, and opens as a normal window instead of floating above other apps.",
                "Removed the Settings sprite-sheet preview to keep the companion controls compact.",
                "Pets stay behind the clock, buttons, and controls, so they never steal clicks or push the interface around.",
                "Aligned toggle switches to the trailing edge of their Settings cards.",
                "Updated the Mood check stage to follow light and dark appearance, with a pixel sky and clouds.",
            ],
            isCurrent: true
        ),
        AppRelease(
            id: "1.0.0",
            version: "1.0.0",
            date: "December 3, 2026",
            headline: "The first quiet toki release",
            summary: "A small, focused Pomodoro widget for macOS with full and mini layouts.",
            details: [
                "Introduced the floating, draggable toki widget with full and mini layouts.",
                "Added Pomodoro focus sessions, short and long breaks, four-session cycles, and optional auto-starting breaks.",
                "Added custom timer lengths, a session menu, and a live countdown in the menu bar.",
                "Added the adaptive matcha theme, custom colors, photo and looping-video backgrounds, and idle opacity controls.",
                "Added generated focus ambience, completion chimes, custom sounds, and haptic feedback.",
                "Added the installer, About window, and persistent position, size, timer, appearance, and sound settings.",
            ],
            isCurrent: false
        )
    ]
}

struct AppRelease: Identifiable {
    let id: String
    let version: String
    let date: String
    let headline: String
    let summary: String
    let details: [String]
    let isCurrent: Bool
}

// MARK: - Version history

struct ChangelogView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var expandedVersions: Set<String> = []

    var body: some View {
        VStack(spacing: 0) {
            header

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(AppInfo.releases) { release in
                        releaseCard(release)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
            }
            .scrollIndicators(.never)

            footer
        }
        .frame(width: 420, height: 560)
        .background(TokiColors.settingsBackground)
    }

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(TokiColors.accent)
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(TokiColors.settingsCard)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text("Version history")
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(TokiColors.ink)
                Text("toki \(AppInfo.version) · \(AppInfo.releaseDate)")
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(TokiColors.mutedInk)
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(TokiColors.mutedInk)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(TokiColors.ink.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("Close version history")
            .accessibilityLabel("Close version history")
        }
        .padding(.horizontal, 22)
        .padding(.top, 22)
        .padding(.bottom, 14)
    }

    private func releaseCard(_ release: AppRelease) -> some View {
        let expanded = expandedVersions.contains(release.id)

        return VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    if expanded {
                        expandedVersions.remove(release.id)
                    } else {
                        expandedVersions.insert(release.id)
                    }
                }
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 7) {
                            Text(release.version)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(TokiColors.ink)

                            if release.isCurrent {
                                Text("CURRENT")
                                    .font(.system(size: 7.5, weight: .bold, design: .rounded))
                                    .tracking(0.7)
                                    .foregroundStyle(TokiColors.settingsCard)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(TokiColors.accent))
                            }

                            Spacer(minLength: 4)

                            Text(release.date)
                                .font(.system(size: 9.5, weight: .regular, design: .rounded))
                                .foregroundStyle(TokiColors.mutedInk)
                        }

                        Text(release.headline)
                            .font(.system(size: 11.5, weight: .medium, design: .rounded))
                            .foregroundStyle(TokiColors.ink.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)

                        Text(release.summary)
                            .font(.system(size: 10.5, weight: .regular, design: .rounded))
                            .foregroundStyle(TokiColors.mutedInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Image(systemName: "chevron.right")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(TokiColors.accentSoft)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                        .padding(.top, 3)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(release.version), \(release.headline)")
            .accessibilityHint(expanded ? "Collapse release notes" : "Show release notes")

            if expanded {
                Rectangle()
                    .fill(TokiColors.line.opacity(0.45))
                    .frame(height: 1)
                    .padding(.vertical, 12)

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(release.details.enumerated()), id: \.offset) { _, detail in
                        HStack(alignment: .top, spacing: 7) {
                            Circle()
                                .fill(TokiColors.accentSoft)
                                .frame(width: 3, height: 3)
                                .padding(.top, 5)

                            Text(detail)
                                .font(.system(size: 10.5, weight: .regular, design: .rounded))
                                .foregroundStyle(TokiColors.ink.opacity(0.8))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(TokiColors.settingsCard)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(
                    release.isCurrent ? TokiColors.accent.opacity(0.35) : TokiColors.line.opacity(0.4),
                    lineWidth: 1
                )
        )
        .animation(.easeInOut(duration: 0.18), value: expanded)
    }

    private var footer: some View {
        HStack {
            Text("Click a version to read the full release notes.")
                .font(.system(size: 10, weight: .regular, design: .rounded))
                .foregroundStyle(TokiColors.mutedInk)

            Spacer()

            Button("Done") {
                dismiss()
            }
            .buttonStyle(ChangelogButtonStyle())
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(TokiColors.line.opacity(0.4))
                .frame(height: 1)
        }
    }
}

private struct ChangelogButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(TokiColors.settingsCard)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(
                Capsule().fill(TokiColors.accent.opacity(configuration.isPressed ? 0.8 : 1))
            )
            .contentShape(Capsule())
    }
}
