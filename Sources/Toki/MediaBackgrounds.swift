import SwiftUI
import AppKit
import AVFoundation

// MARK: - Photo background

struct PhotoBackground: View {
    let url: URL
    @State private var image: NSImage?

    var body: some View {
        GeometryReader { proxy in
            Group {
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Color(hex: 0x1B241E)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .task(id: url) {
            image = nil
            image = NSImage(contentsOf: url)
        }
    }
}

// MARK: - Video background

struct LoopingVideoBackground: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> VideoPlayerView {
        let view = VideoPlayerView()
        view.load(url: url)
        return view
    }

    func updateNSView(_ nsView: VideoPlayerView, context: Context) {
        nsView.load(url: url)
    }

    static func dismantleNSView(_ nsView: VideoPlayerView, coordinator: ()) {
        nsView.stop()
    }
}

final class VideoPlayerView: NSView {
    private let playerLayer = AVPlayerLayer()
    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var currentURL: URL?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.masksToBounds = true
        playerLayer.videoGravity = .resizeAspectFill
        layer?.addSublayer(playerLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        playerLayer.frame = bounds
        CATransaction.commit()
    }

    // The video is only a background: let clicks and drags reach SwiftUI.
    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    func load(url: URL) {
        guard url != currentURL else { return }
        currentURL = url
        stop()

        let item = AVPlayerItem(url: url)
        let queue = AVQueuePlayer()
        queue.isMuted = true
        let looper = AVPlayerLooper(player: queue, templateItem: item)
        queue.play()

        playerLayer.player = queue
        player = queue
        self.looper = looper
    }

    func stop() {
        player?.pause()
        playerLayer.player = nil
        player = nil
        looper = nil
    }

    deinit {
        player?.pause()
    }
}
