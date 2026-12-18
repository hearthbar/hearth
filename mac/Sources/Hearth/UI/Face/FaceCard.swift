import SwiftUI

/// The face card in the popover: the thermostat name menu above the chosen face.
struct FaceCard: View {
    @Environment(ThermostatStore.self) private var store
    let t: Thermostat
    var choice = FaceStyleChoice()
    var meetingCool = MeetingCoolChoice()

    @State private var menu = FaceMenu()
    /// Styles picked while the panel is open, so the face redraws without waiting on UserDefaults.
    @State private var picked: [String: FaceStyle] = [:]

    private var model: FaceModel {
        FaceModel(thermostat: t, style: picked[t.id] ?? choice.style(for: t.id), meetingCool: meetingCool.isOn(for: t.id))
    }

    var body: some View {
        VStack(spacing: 10) {
            header
            face
                .onTapGesture { withAnimation(.easeOut(duration: 0.15)) { menu.clickFace() } }
                .accessibilityAction(named: "Menu") { menu.clickFace() }
                .overlay {
                    if menu.isOpen {
                        FaceMenuOverlay(menu: $menu, model: model, display: Self.display(for: model.style), styles: choice,
                                        meetingCool: meetingCool,
                                        look: model.style.drawn == .e ? EFace.menu : .dark) {
                            picked[t.id] = $0
                        }
                    }
                }
                .frame(maxWidth: .infinity)
        }
        .onChange(of: t.id) { menu.clickOutside() }
        // The popover window resigns key each time it closes.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            menu.popoverClosed()
        }
        .padding(.vertical, 6)
        .opacity(store.isStale ? 0.75 : 1)
        .saturation(store.isStale ? 0.4 : 1)
    }

    @ViewBuilder private var face: some View {
        switch model.style.drawn {
        case .learning: LearningFace(model: model, menuOpen: menu.isOpen)
        case .e: EFace(model: model, menuOpen: menu.isOpen)
        case .nest2020: Nest2020Face(model: model, menuOpen: menu.isOpen)
        }
    }

    /// The diameter of the round display the face menu opens on, for the face drawn for `style`.
    static func display(for style: FaceStyle) -> CGFloat {
        switch style.drawn {
        case .learning: return LearningFace.display
        case .e: return EFace.display
        case .nest2020: return Nest2020Face.display
        }
    }

    private var header: some View {
        HStack(spacing: 3) {
            if store.thermostats.count > 1 {
                Menu {
                    ForEach(store.thermostats) { th in
                        Button(th.name) { store.selectedID = th.id }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(t.name.uppercased())
                        Image(systemName: "chevron.down").font(.system(size: 7, weight: .heavy))
                    }
                    .contentShape(Rectangle())
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .fixedSize()
            } else {
                Text(t.name.uppercased())
            }
        }
        .font(.system(size: 11, weight: .medium))
        .tracking(0.6)
        .foregroundStyle(.secondary)
    }
}
