import SwiftUI

/// The face menu drawn on the face's display: a short list in the face's own ink, opened by
/// clicking the face. Every face shows it the same way, sized to its display.
struct FaceMenuOverlay: View {
    @Environment(ThermostatStore.self) private var store
    @Binding var menu: FaceMenu
    let model: FaceModel
    /// The diameter of the face's round display.
    let display: CGFloat
    var styles = FaceStyleChoice()
    var meetingCool = MeetingCoolChoice()
    /// The display's own colors, so the menu reads as part of the face it opens on.
    var look = FaceMenuLook.dark
    /// Called after a Looks like choice so the card redraws with the new face.
    var onStyle: (FaceStyle) -> Void = { _ in }

    private var t: Thermostat { model.thermostat }

    var body: some View {
        ZStack {
            // Clicks anywhere off the list close it, inside the popover as well as on the face.
            Color.black.opacity(0.001)
                .frame(width: 2000, height: 2000)
                .contentShape(Rectangle())
                .onTapGesture { menu.clickOutside() }
            Circle()
                .fill(look.fill)
                .frame(width: display, height: display)
                .onTapGesture { menu.clickOutside() }
            page
                // Looks like has no icons and longer names, so it takes more of the display.
                .frame(width: display * (menu.page == .looksLike ? 0.86 : 0.76))
            Button("") { menu.escape() }
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .foregroundStyle(look.ink)
        .transition(.opacity.combined(with: .scale(scale: 0.96)))
    }

    @ViewBuilder private var page: some View {
        switch menu.page {
        case .main: main
        case .fan: fan
        case .looksLike: looksLike
        }
    }

    // MARK: Pages

    private var main: some View {
        VStack(spacing: 1) {
            ForEach(Array(menu.items(for: model).enumerated()), id: \.offset) { _, item in
                row(item)
            }
        }
    }

    @ViewBuilder private func row(_ item: FaceModel.MenuItem) -> some View {
        switch item {
        case .mode(let m, let selected):
            MenuRow(look: look, symbol: Self.symbol(m), tint: Self.tint(m), title: Self.title(m), selected: selected) {
                choose(.mode(m))
            }
        case .eco(let on):
            MenuRow(look: look, symbol: "leaf.fill", tint: Theme.eco, title: "Eco", selected: on) { choose(.eco(!on)) }
        case .fan(let running):
            MenuRow(look: look, symbol: "fan.fill", tint: look.dim, title: "Fan", detail: running ? "On" : nil, more: true) {
                menu.show(.fan)
            }
        case .meetingCool(let on):
            MenuRow(look: look, symbol: "person.wave.2.fill", tint: FacePalette.ring(.cool), title: "Cool during meetings",
                    selected: on) { choose(.meetingCool(!on)) }
        case .looksLike:
            MenuRow(look: look, symbol: "circle.circle", tint: look.dim, title: "Looks like", more: true) {
                menu.show(.looksLike)
            }
        }
    }

    private var fan: some View {
        VStack(spacing: 4) {
            back("Fan")
            if t.fanRunning {
                MenuRow(look: look, symbol: "stop.fill", tint: look.dim, title: "Stop") { choose(.fan(minutes: nil)) }
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 4), GridItem(.flexible(), spacing: 4)], spacing: 4) {
                ForEach(FaceMenu.fanMinutes, id: \.self) { m in
                    Button { choose(.fan(minutes: m)) } label: {
                        Text(Self.duration(m))
                            .font(.system(size: 12, weight: .medium))
                            .frame(maxWidth: .infinity, minHeight: 22)
                            .background(look.ink.opacity(0.08), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var looksLike: some View {
        VStack(spacing: 1) {
            back("Looks like")
            ForEach(FaceStyle.allCases) { s in
                MenuRow(look: look, symbol: nil, tint: look.ink, title: s.title, selected: s == model.style) {
                    choose(.looksLike(s))
                }
            }
        }
    }

    private func back(_ title: String) -> some View {
        Button { menu.show(.main) } label: {
            HStack(spacing: 4) {
                Image(systemName: "chevron.left").font(.system(size: 9, weight: .bold))
                Text(title.uppercased()).tracking(1.2)
                Spacer()
            }
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(look.dim)
            .frame(minHeight: 22)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func choose(_ choice: FaceMenu.Choice) {
        withAnimation(.easeOut(duration: 0.15)) {
            menu.choose(choice, for: model, sink: store, styles: styles, meetingCool: meetingCool)
        }
        if case .looksLike(let s) = choice { onStyle(s) }
    }

    // MARK: Words

    private static func title(_ m: ThermostatMode) -> String {
        m == .heatCool ? "Heat · Cool" : m.title
    }

    private static func symbol(_ m: ThermostatMode) -> String {
        switch m {
        case .heat: return "flame.fill"
        case .cool: return "snowflake"
        case .heatCool: return "arrow.up.arrow.down"
        case .off: return "power"
        }
    }

    private static func tint(_ m: ThermostatMode) -> Color {
        switch m {
        case .heat: return FacePalette.ring(.heat)
        case .cool: return FacePalette.ring(.cool)
        case .heatCool: return FacePalette.ring(.heatCool)
        case .off: return FacePalette.dim
        }
    }

    private static func duration(_ minutes: Int) -> String {
        minutes < 60 ? "\(minutes) min" : "\(minutes / 60) hr"
    }
}

/// One line in the face menu: an icon, a title, and a check, a value or a chevron at the end.
private struct MenuRow: View {
    let look: FaceMenuLook
    let symbol: String?
    let tint: Color
    let title: String
    var detail: String?
    var selected = false
    var more = false
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(tint)
                        .frame(width: 14)
                }
                Text(title).font(.system(size: 13, weight: selected ? .semibold : .regular)).lineLimit(1).layoutPriority(1)
                Spacer(minLength: 2)
                if let detail {
                    Text(detail).font(.system(size: 11)).foregroundStyle(look.dim).fixedSize()
                }
                if selected {
                    Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(tint)
                } else if more {
                    Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)).foregroundStyle(look.dim)
                }
            }
            .padding(.horizontal, 8)
            .frame(minHeight: 22)
            .background(look.ink.opacity(hovered ? 0.1 : 0), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

/// The colors of the display a face menu opens on.
struct FaceMenuLook {
    let fill: Color
    let ink: Color
    let dim: Color

    static let dark = FaceMenuLook(fill: FacePalette.display, ink: FacePalette.ink, dim: FacePalette.dim)
}
