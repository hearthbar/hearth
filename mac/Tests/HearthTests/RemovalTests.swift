import Foundation
import Testing

/// hardware-ui/07: the channel panel, the day/night theme and the Fan row are gone.
@Suite("Removed views")
struct RemovalTests {
    static let mac = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()

    /// Every Swift file under Sources and Tests, except this one.
    static func swiftFiles() -> [URL] {
        let fm = FileManager.default
        return ["Sources", "Tests"].flatMap { dir -> [URL] in
            let root = mac.appendingPathComponent(dir)
            let files = fm.enumerator(at: root, includingPropertiesForKeys: nil)?.allObjects as? [URL] ?? []
            return files.filter { $0.pathExtension == "swift" && $0.lastPathComponent != "RemovalTests.swift" }
        }
    }

    static func source(containing needle: String) -> [String] {
        swiftFiles().filter { (try? String(contentsOf: $0, encoding: .utf8))?.contains(needle) == true }
            .map(\.lastPathComponent)
    }

    @Test func channelAndThemeFilesAreGone() {
        let names = Set(Self.swiftFiles().map(\.lastPathComponent))
        #expect(!Self.swiftFiles().isEmpty)
        for gone in ["ChannelView.swift", "ThemeSchedule.swift", "ChannelTests.swift"] {
            #expect(!names.contains(gone), "\(gone) still exists")
        }
    }

    @Test func nothingReferencesChannelOrTheme() {
        for symbol in ["ChannelCard", "ChannelGeometry", "ThemeSchedule", "ThemeSettings", "ThemeMode", "ThemeSwitch"] {
            #expect(Self.source(containing: symbol).isEmpty, "\(symbol) in \(Self.source(containing: symbol))")
        }
    }

    @Test func popoverHasNoZipItems() {
        for text in ["ZIP", "ZipPrompt", "themeZip"] {
            #expect(Self.source(containing: text).isEmpty, "\(text) in \(Self.source(containing: text))")
        }
    }

    @Test func fanRowIsGone() {
        #expect(Self.source(containing: "FanRow").isEmpty)
    }

    @Test func wheelScrollStillServesTheFaces() {
        #expect(Self.source(containing: "func onWheelScroll") == ["FaceInput.swift"])
    }
}
