import AppKit
import SwiftUI

/// The menu bar's state word, in its state color.
struct StatusWord: View {
    let status: FaceModel.Status

    var body: some View {
        Text(status.word)
            .font(Font(NSFont.menuBarFont(ofSize: 0)))
            .foregroundStyle(FacePalette.status(status))
            .fixedSize()
    }

    /// The word as a full-color image. The menu bar drops color from plain text, but not from this.
    @MainActor static func image(_ status: FaceModel.Status) -> NSImage {
        let renderer = ImageRenderer(content: StatusWord(status: status))
        renderer.scale = 2
        let image = renderer.nsImage ?? NSImage()
        image.isTemplate = false
        return image
    }
}
