import SwiftUI
import AppKit

struct FrogMark: View {
    var height: CGFloat = 24

    private static let image: NSImage? = {
        if let image = NSImage(named: "Frog") {
            return image
        }
        if let url = Bundle.main.url(forResource: "Frog", withExtension: "png") {
            return NSImage(contentsOf: url)
        }
        return nil
    }()

    var body: some View {
        Group {
            if let image = Self.image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .frame(
                        width: height * (image.size.width / max(image.size.height, 1)),
                        height: height
                    )
            } else {
                ZStack {
                    Circle()
                        .fill(Color(hex: 0x7E9C4B))
                    Circle()
                        .fill(Color(hex: 0xF2ECDD))
                        .frame(width: height * 0.34, height: height * 0.34)
                }
                .frame(width: height * 0.9, height: height)
            }
        }
        .accessibilityHidden(true)
    }
}
