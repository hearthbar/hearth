import Foundation

/// Where the face menu sends mode, Eco and fan changes. ThermostatStore in the app.
@MainActor
protocol FaceMenuSink: AnyObject {
    func setMode(_ mode: ThermostatMode)
    func setEco(_ on: Bool)
    func setFan(minutes: Int?)
}

extension ThermostatStore: FaceMenuSink {}

extension FaceStyle {
    var title: String {
        switch self {
        case .nest2020: return "Nest Thermostat"
        case .learning: return "Learning Thermostat"
        case .e: return "Thermostat E"
        }
    }
}

/// The menu that opens on a face when it is clicked, shared by every face.
/// The main page lists FaceModel's items; Fan and Looks like open a page of their own.
struct FaceMenu {
    enum Page { case main, fan, looksLike }

    enum Choice: Equatable {
        case mode(ThermostatMode)
        case eco(Bool)
        case fan(minutes: Int?)
        case meetingCool(Bool)
        case looksLike(FaceStyle)
    }

    static let fanMinutes = [15, 30, 60, 120, 240, 480, 720]

    private(set) var isOpen = false
    private(set) var page: Page = .main

    mutating func clickFace() { isOpen = true; page = .main }
    mutating func show(_ page: Page) { self.page = page }
    mutating func escape() { close() }
    mutating func clickOutside() { close() }
    /// The popover window keeps its state across opens, so its next open starts with the menu closed.
    mutating func popoverClosed() { close() }

    private mutating func close() { isOpen = false; page = .main }

    /// The main page's items while open, nothing while closed.
    func items(for model: FaceModel) -> [FaceModel.MenuItem] {
        isOpen ? model.menu : []
    }

    /// Sends a choice to the store, or stores the face or meeting cool for the model's thermostat, then closes.
    @MainActor
    mutating func choose(_ choice: Choice, for model: FaceModel, sink: FaceMenuSink, styles: FaceStyleChoice,
                         meetingCool: MeetingCoolChoice = MeetingCoolChoice()) {
        switch choice {
        case .mode(let m): sink.setMode(m)
        case .eco(let on): sink.setEco(on)
        case .fan(let minutes): sink.setFan(minutes: minutes)
        case .meetingCool(let on): meetingCool.set(on, for: model.thermostat.id)
        case .looksLike(let style): styles.set(style, for: model.thermostat.id)
        }
        close()
    }
}
