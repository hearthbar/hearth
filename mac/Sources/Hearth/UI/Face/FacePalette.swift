import SwiftUI

/// Face colors, shared by every face so the mode reads the same on each.
enum FacePalette {
    static func ring(_ ring: FaceModel.Ring) -> Color {
        switch ring {
        case .heat: return Theme.heat
        case .cool: return Theme.cool
        case .heatCool: return Theme.accent(for: .heatCool)
        case .eco: return Theme.eco
        case .off: return Color(white: 0.55)
        case .offline: return Color(white: 0.3)
        }
    }

    /// The menu bar's state word color: the running or Eco color, gray when idle, off or offline.
    static func status(_ status: FaceModel.Status) -> Color {
        switch status {
        case .heating: return Theme.heat
        case .cooling: return Theme.cool
        case .eco: return Theme.eco
        case .idle, .off, .offline: return Color(white: 0.55)
        }
    }

    static let display = Color(red: 0.03, green: 0.03, blue: 0.04)
    static let ink = Color(white: 0.97)
    static let dim = Color(white: 0.6)
}
