import SwiftUI
import AppKit

struct AboutView: View {
    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? AppInfo.version
    }

    var body: some View {
        VStack(spacing: 0) {
            appIcon
                .padding(.top, 36)

            Text("toki")
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .foregroundStyle(TokiColors.ink)
                .tracking(-0.4)
                .padding(.top, 14)

            Text("a calmer way to focus")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(TokiColors.mutedInk)
                .padding(.top, 2)

            Text("Version \(version)")
                .font(.system(size: 10, weight: .regular, design: .rounded))
                .foregroundStyle(TokiColors.mutedInk.opacity(0.7))
                .padding(.top, 4)

            Rectangle()
                .fill(TokiColors.line.opacity(0.4))
                .frame(height: 1)
                .padding(.vertical, 16)

            developerCard

            Text("© 2026 itsrabayadg")
                .font(.system(size: 9.5, weight: .regular, design: .rounded))
                .foregroundStyle(TokiColors.mutedInk.opacity(0.6))
                .padding(.top, 12)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 20)
        .frame(width: 380, height: 440)
        .background(TokiColors.settingsBackground)
    }

    @ViewBuilder
    private var appIcon: some View {
        if let image = NSApp.applicationIconImage {
            Image(nsImage: image)
                .resizable()
                .frame(width: 88, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: Color.black.opacity(0.18), radius: 8, x: 0, y: 4)
        } else {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(TokiColors.matcha)
                .frame(width: 88, height: 88)
                .overlay(FrogMark(height: 48))
        }
    }

    private var developerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MADE BY")
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(TokiColors.mutedInk)

            HStack(spacing: 8) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(TokiColors.accent)
                Text("@itsrabayadg")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(TokiColors.ink)
                Spacer()
            }

            linkRow(
                symbol: "globe",
                title: "itsrabayadg.com",
                url: URL(string: "https://itsrabayadg.com")!
            )

            linkRow(
                symbol: "envelope.fill",
                title: "hello@itsrabayadg.com",
                url: URL(string: "mailto:hello@itsrabayadg.com")!
            )
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(TokiColors.settingsCard)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(TokiColors.line.opacity(0.4), lineWidth: 1)
        )
    }

    private func linkRow(symbol: String, title: String, url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 10, weight: .medium))
                    .frame(width: 14)
                Text(title)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 8, weight: .bold))
                    .opacity(0.45)
            }
            .foregroundStyle(TokiColors.accent)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}
