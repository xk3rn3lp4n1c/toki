import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct InstallerView: View {
    @ObservedObject var model: InstallerModel
    @State private var isDropTargeted = false

    private let cream = Color(red: 0.949, green: 0.918, blue: 0.855)
    private let matcha = Color(red: 0.105, green: 0.188, blue: 0.137)
    private let mutedCream = Color(red: 0.949, green: 0.918, blue: 0.855).opacity(0.72)

    var body: some View {
        ZStack {
            background

            appTarget
                .position(x: 185, y: 260)

            applicationsTarget
                .position(x: 335, y: 260)

            installButton
                .position(x: 360, y: 438)

            if model.isFinished {
                Text("toki is in Applications")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(mutedCream)
                    .position(x: 360, y: 407)
                    .transition(.opacity)
            }
        }
        .frame(width: 520, height: 520)
        .background(matcha)
        .alert(
            "Couldn’t install toki",
            isPresented: Binding(
                get: { model.errorMessage != nil },
                set: { if !$0 { model.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { model.errorMessage = nil }
        } message: {
            Text(model.errorMessage ?? "")
        }
        .animation(.easeOut(duration: 0.18), value: model.isFinished)
    }

    private var background: some View {
        Group {
            if let url = Bundle.main.url(forResource: "installer-background", withExtension: "png"),
               let image = NSImage(contentsOf: url) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 520, height: 520)
            } else {
                LinearGradient(
                    colors: [
                        Color(red: 0.16, green: 0.25, blue: 0.19),
                        Color(red: 0.09, green: 0.16, blue: 0.12)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
    }

    private var appTarget: some View {
        VStack(spacing: 8) {
            Image(nsImage: appIcon)
                .resizable()
                .interpolation(.high)
                .frame(width: 88, height: 88)
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .onDrag { model.dragProvider() }
                .onTapGesture(count: 2) {
                    model.performPrimaryAction()
                }
                .help("Drag toki onto Applications, or double-click to install.")
                .opacity(model.isBusy ? 0.62 : 1)

            Text("toki")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(cream)
        }
    }

    private var applicationsTarget: some View {
        VStack(spacing: 8) {
            Image(nsImage: applicationsIcon)
                .resizable()
                .interpolation(.high)
                .frame(width: 88, height: 88)
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(cream, lineWidth: isDropTargeted ? 2 : 0)
                        .padding(-7)
                }
                .scaleEffect(isDropTargeted ? 1.045 : 1)
                .animation(.easeOut(duration: 0.15), value: isDropTargeted)

            Text("Applications")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(cream)
        }
        .frame(width: 132, height: 124)
        .contentShape(Rectangle())
        .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted) { providers in
            model.handleDrop(providers: providers)
        }
        .help("Drop toki here to install it.")
    }

    private var installButton: some View {
        Button {
            model.performPrimaryAction()
        } label: {
            HStack(spacing: 7) {
                if model.isBusy {
                    ProgressView()
                        .controlSize(.small)
                        .tint(matcha)
                }
                Text(model.buttonTitle)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(matcha)
            .padding(.horizontal, 17)
            .frame(height: 36)
            .background(Capsule().fill(cream))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(model.isBusy)
        .opacity(model.isBusy ? 0.82 : 1)
        .shadow(color: .black.opacity(0.18), radius: 7, y: 2)
        .help(model.isFinished ? "Open toki" : "Install toki in Applications")
    }

    private var appIcon: NSImage {
        let icon = NSWorkspace.shared.icon(forFile: model.embeddedAppURL.path)
        icon.size = NSSize(width: 176, height: 176)
        return icon
    }

    private var applicationsIcon: NSImage {
        let icon = NSWorkspace.shared.icon(forFile: "/Applications")
        icon.size = NSSize(width: 176, height: 176)
        return icon
    }
}
