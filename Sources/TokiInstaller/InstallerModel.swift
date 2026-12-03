import AppKit
import Combine
import Foundation
import UniformTypeIdentifiers

enum InstallerPhase: Equatable {
    case idle
    case installing
    case installed
}

enum InstallerError: LocalizedError {
    case notToki
    case missingPayload
    case cannotWriteApplications(String)

    var errorDescription: String? {
        switch self {
        case .notToki:
            return "That app isn’t toki. Drag the toki app onto Applications to install it."
        case .missingPayload:
            return "The toki app is missing from this installer. Please download the disk image again."
        case .cannotWriteApplications(let detail):
            return "Couldn’t write to Applications. \(detail)"
        }
    }
}

@MainActor
final class InstallerModel: ObservableObject {
    @Published private(set) var phase: InstallerPhase = .idle
    @Published var errorMessage: String?

    let embeddedAppURL: URL
    let tempAppURL: URL
    let destinationURL = URL(fileURLWithPath: "/Applications/toki.app")

    private let tempDirectory: URL

    init() {
        let resourceRoot = Bundle.main.resourceURL ?? Bundle.main.bundleURL
        let embedded = resourceRoot.appendingPathComponent("toki.app", isDirectory: true)
        let tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("toki-installer-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)

        embeddedAppURL = embedded
        tempDirectory = tempRoot
        tempAppURL = tempRoot.appendingPathComponent("toki.app", isDirectory: true)

        try? FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: embedded.path) {
            try? FileManager.default.copyItem(at: embedded, to: tempAppURL)
        }
    }

    deinit {
        try? FileManager.default.removeItem(at: tempDirectory)
    }

    var isInstalled: Bool {
        FileManager.default.fileExists(atPath: destinationURL.path)
    }

    var isBusy: Bool {
        phase == .installing
    }

    var isFinished: Bool {
        phase == .installed
    }

    var buttonTitle: String {
        switch phase {
        case .installing:
            return "Installing…"
        case .installed:
            return "Open toki"
        case .idle:
            return isInstalled ? "Reinstall toki" : "Install toki"
        }
    }

    /// The item provider used when the app icon is dragged. Pointing at a
    /// temporary copy means the drag also works if the user drops the app in
    /// Finder instead of on the Applications target.
    func dragProvider() -> NSItemProvider {
        NSItemProvider(item: tempAppURL as NSURL, typeIdentifier: UTType.fileURL.identifier)
    }

    func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }

        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { [weak self] item, error in
            var url: URL?
            if let data = item as? Data {
                url = URL(dataRepresentation: data, relativeTo: nil)
            } else if let itemURL = item as? URL {
                url = itemURL
            } else if let nsURL = item as? NSURL {
                url = nsURL as URL
            }

            Task { @MainActor [weak self] in
                guard let self else { return }
                if let url {
                    self.install(from: url)
                } else {
                    self.errorMessage = error?.localizedDescription ?? "That item can’t be installed."
                }
            }
        }

        return true
    }

    func performPrimaryAction() {
        switch phase {
        case .installed:
            openInstalledApp()
        case .installing:
            break
        case .idle:
            install(from: FileManager.default.fileExists(atPath: tempAppURL.path) ? tempAppURL : embeddedAppURL)
        }
    }

    func install(from originalSource: URL) {
        guard !isBusy else { return }

        let source = originalSource.standardizedFileURL
        guard source.pathExtension.lowercased() == "app" else {
            errorMessage = InstallerError.notToki.localizedDescription
            return
        }

        if source != tempAppURL.standardizedFileURL && source != embeddedAppURL.standardizedFileURL {
            guard let bundle = Bundle(url: source), bundle.bundleIdentifier == "com.local.toki" else {
                errorMessage = InstallerError.notToki.localizedDescription
                return
            }
        }

        guard FileManager.default.fileExists(atPath: source.path) else {
            errorMessage = InstallerError.missingPayload.localizedDescription
            return
        }

        phase = .installing
        let destination = destinationURL

        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try InstallerModel.installSync(from: source, to: destination)
                }.value
                phase = .installed
            } catch {
                phase = .idle
                let nsError = error as NSError
                if nsError.domain == NSCocoaErrorDomain &&
                    (nsError.code == NSFileWriteNoPermissionError || nsError.code == NSFileWriteUnknownError) {
                    errorMessage = InstallerError.cannotWriteApplications(nsError.localizedDescription).localizedDescription
                } else {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    func openInstalledApp() {
        NSWorkspace.shared.open(destinationURL)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            NSApp.terminate(nil)
        }
    }

    private nonisolated static func installSync(from source: URL, to destination: URL) throws {
        let fileManager = FileManager.default

        // Quit the installed copy if it is running, so replacing it is clean.
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: "com.local.toki")
        let installedRunning = running.filter {
            $0.bundleURL?.standardizedFileURL == destination.standardizedFileURL
        }
        for app in installedRunning {
            app.terminate()
        }
        if !installedRunning.isEmpty {
            let deadline = Date().addingTimeInterval(1.0)
            while Date() < deadline && installedRunning.contains(where: { !$0.isTerminated }) {
                Thread.sleep(forTimeInterval: 0.1)
            }
            for app in installedRunning where !app.isTerminated {
                app.forceTerminate()
            }
            Thread.sleep(forTimeInterval: 0.2)
        }

        if fileManager.fileExists(atPath: destination.path) {
            try fileManager.removeItem(at: destination)
        }

        do {
            try fileManager.copyItem(at: source, to: destination)
        } catch {
            // A retry handles the brief window while an old copy is still
            // releasing its files after termination.
            Thread.sleep(forTimeInterval: 0.4)
            if fileManager.fileExists(atPath: destination.path) {
                try fileManager.removeItem(at: destination)
            }
            try fileManager.copyItem(at: source, to: destination)
        }

        // A downloaded disk image quarantines the embedded app. Remove the
        // quarantine flag from the installed copy so it opens normally.
        let xattr = Process()
        xattr.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
        xattr.arguments = ["-dr", "com.apple.quarantine", destination.path]
        try? xattr.run()
        xattr.waitUntilExit()
    }
}
