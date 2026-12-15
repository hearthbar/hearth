import SwiftUI

/// Hearth's drawing of the Nest Thermostat (2020): a mirrored lens around a black round display,
/// a ring of ticks with the setpoint on it in the mode color, the setpoint large in the middle and
/// the room below. Drag on the ring, hover and scroll, or use the arrow keys to change it.
struct Nest2020Face: View {
    @Environment(ThermostatStore.self) private var store
    let model: FaceModel
    /// The face menu is open on top: input leaves the setpoint alone.
    var menuOpen = false

    /// The setpoint the arrow keys move. In Auto it is the one last touched.
    @State private var editing: FaceModel.Handle?
    @State private var dragging: FaceModel.Handle?
    @State private var hovered: FaceModel.Handle?
    @State private var scroll = ScrollSteps()

    static let size: CGFloat = 236
    private static let lens: CGFloat = 12
    /// The black round display inside the lens, where the face menu opens.
    static let display = size - lens * 2

    private var t: Thermostat { model.thermostat }
    private var scale: TemperatureScale { t.scale }
    private var controls: FaceControls { FaceControls(model: model, sink: store, menuOpen: menuOpen) }
    private var dial: Dial { Dial(scale: scale, size: CGSize(width: Self.size, height: Self.size)) }
    private var color: Color { FacePalette.ring(model.ring) }

    private var active: FaceModel.Handle? {
        if let editing, model.handles.contains(editing) { return editing }
        return model.handles.first
    }

    var body: some View {
        ZStack {
            lens
            Circle().fill(FacePalette.display).padding(Self.lens)
            ring
            readout
        }
        .frame(width: Self.size, height: Self.size)
        .contentShape(Circle())
        .gesture(drag)
        .onContinuousHover { phase in
            switch phase {
            case .active(let p): hovered = controls.handle(near: dial.value(at: p))
            case .ended: hovered = nil
            }
        }
        .onWheelScroll { delta in
            guard let d = scroll.add(delta), let h = hovered ?? active else { return }
            editing = h
            controls.step(d, handle: h)
        }
        .background(keyboard)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: model.heat)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: model.cool)
        .help(model.isAdjustable ? "Drag the ring, scroll, or use the arrow keys" : "")
        .accessibilityElement()
        .accessibilityLabel("\(t.name) thermostat")
        .accessibilityValue(accessibilityValue)
        .accessibilityAdjustableAction { direction in
            controls.step(direction == .increment ? 1 : -1, handle: active)
        }
    }

    // MARK: Drawing

    /// The mirrored lens around the display: a soft silver sweep, lit from the top.
    private var lens: some View {
        Circle()
            .fill(AngularGradient(colors: [Color(white: 0.92), Color(white: 0.7), Color(white: 0.96),
                                           Color(white: 0.66), Color(white: 0.92)],
                                  center: .center, angle: .degrees(-60)))
            .overlay(Circle().strokeBorder(Color.black.opacity(0.18), lineWidth: 1))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.6), lineWidth: 1).padding(Self.lens - 1))
            .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
    }

    private var ring: some View {
        let dial = dial, model = model, color = color, room = model.room
        let lit = dragging ?? hovered
        return Canvas { ctx, _ in
            let outer = dial.radius - Self.lens - 8
            let inner = outer - 12
            // Ticks across the sweep, dim.
            let lo = scale.range.lowerBound, hi = scale.range.upperBound
            var v = lo
            while v <= hi + 0.001 {
                var p = Path()
                p.move(to: dial.point(for: v, radius: inner))
                p.addLine(to: dial.point(for: v, radius: outer))
                ctx.stroke(p, with: .color(Color.white.opacity(0.16)), lineWidth: 1.5)
                v += (hi - lo) / 60
            }
            // The ring itself, a thin track in the mode color just outside the ticks.
            var track = Path()
            track.addArc(center: dial.center, radius: outer + 5, startAngle: .degrees(Dial.start),
                         endAngle: .degrees(Dial.start + Dial.sweep), clockwise: false)
            ctx.stroke(track, with: .color(color.opacity(0.7)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            // In Auto, the comfort band between the two setpoints.
            if let h = model.heat, let c = model.cool, model.ring == .heatCool {
                var band = Path()
                band.addArc(center: dial.center, radius: outer - 6, startAngle: .degrees(dial.angle(for: h)),
                            endAngle: .degrees(dial.angle(for: c)), clockwise: false)
                ctx.stroke(band, with: .linearGradient(Gradient(colors: [Theme.heat, Theme.cool]),
                                                       startPoint: dial.point(for: h, radius: outer),
                                                       endPoint: dial.point(for: c, radius: outer)),
                           style: StrokeStyle(lineWidth: 12, lineCap: .round))
            }
            // The room, a short bright tick.
            if let room {
                var p = Path()
                p.move(to: dial.point(for: room, radius: inner - 2))
                p.addLine(to: dial.point(for: room, radius: outer + 2))
                ctx.stroke(p, with: .color(FacePalette.ink), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
            // Each setpoint, a dot on the ring in the mode color.
            for (h, value) in [(FaceModel.Handle.heat, model.heat), (.cool, model.cool)] {
                guard let value else { continue }
                let c = model.ring == .heatCool ? (h == .heat ? Theme.heat : Theme.cool) : color
                let r: CGFloat = lit == h ? 9 : 7
                let at = dial.point(for: value, radius: outer - 6)
                let dot = Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: r * 2, height: r * 2))
                ctx.fill(dot, with: .color(c))
                ctx.stroke(dot, with: .color(FacePalette.display), lineWidth: 2)
            }
        }
        .allowsHitTesting(false)
    }

    private var readout: some View {
        VStack(spacing: 2) {
            Text(caption)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(captionColor)
            big
            Text(roomLine)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(FacePalette.dim)
                .monospacedDigit()
        }
        .foregroundStyle(FacePalette.ink)
    }

    @ViewBuilder private var big: some View {
        switch model.ring {
        case .heatCool:
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                number(model.heat, size: 44)
                Circle().fill(FacePalette.dim).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 12 }
                number(model.cool, size: 44)
            }
        case .eco:
            HStack(spacing: 6) {
                Image(systemName: "leaf.fill").font(.system(size: 26)).foregroundStyle(Theme.eco)
                Text("ECO").font(.system(size: 40, weight: .light, design: .rounded))
            }
        case .off:
            Text("OFF").font(.system(size: 44, weight: .light, design: .rounded))
        case .offline:
            Image(systemName: "wifi.slash").font(.system(size: 34, weight: .light)).foregroundStyle(FacePalette.dim)
        case .heat, .cool:
            number(model.heat ?? model.cool, size: 64)
        }
    }

    private func number(_ value: Double?, size: CGFloat) -> some View {
        Text(value.map(format) ?? "--")
            .font(.system(size: size, weight: .light, design: .rounded))
            .monospacedDigit()
            .contentTransition(.numericText())
    }

    private func format(_ display: Double) -> String {
        scale == .fahrenheit || display.rounded() == display ? String(format: "%.0f", display) : String(format: "%.1f", display)
    }

    // MARK: Words

    private var caption: String {
        switch model.ring {
        case .offline: return "OFFLINE"
        case .off: return ""
        case .eco: return ecoRange
        case .heatCool:
            switch t.hvac {
            case .heating: return "HEATING"
            case .cooling: return "COOLING"
            case .off: return "HEAT · COOL"
            }
        case .heat: return t.hvac == .heating ? "HEATING" : "HEAT SET TO"
        case .cool: return t.hvac == .cooling ? "COOLING" : "COOL SET TO"
        }
    }

    private var captionColor: Color {
        switch t.hvac {
        case .heating where model.ring == .heat || model.ring == .heatCool: return Theme.heat
        case .cooling where model.ring == .cool || model.ring == .heatCool: return Theme.cool
        default: return FacePalette.dim
        }
    }

    private var ecoRange: String {
        [model.heat, model.cool].compactMap { $0.map { format(scale.snap($0)) } }.joined(separator: " · ")
    }

    private var roomLine: String {
        guard let room = model.room else { return t.isOnline ? "Inside --" : "" }
        return "Inside \(format(scale.snap(room)))°"
    }

    private var accessibilityValue: String {
        let set = [model.heat, model.cool].compactMap { $0.map { format($0) } }.joined(separator: " to ")
        let room = model.room.map { "inside \(format(scale.snap($0)))" } ?? ""
        return [caption.capitalized, set, room].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    // MARK: Input

    /// Dragging moves the setpoint nearest where the drag began to the point on the ring.
    private var drag: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { e in
                if dragging == nil {
                    guard let h = controls.handle(near: dial.value(at: e.startLocation)) else { return }
                    dragging = h
                    editing = h
                }
                guard let h = dragging else { return }
                let v = dial.value(at: e.location)
                if let shown = h == .heat ? model.heat : model.cool, abs(shown - scale.snap(v)) < 0.01 { return }
                controls.drag(to: e.location, on: dial, handle: h)
            }
            .onEnded { _ in dragging = nil }
    }

    /// Up and down arrows step the setpoint while the panel is open.
    private var keyboard: some View {
        ZStack {
            Button("") { controls.step(1, handle: active) }.keyboardShortcut(.upArrow, modifiers: [])
            Button("") { controls.step(-1, handle: active) }.keyboardShortcut(.downArrow, modifiers: [])
        }
        .opacity(0)
        .allowsHitTesting(false)
        .disabled(!model.isAdjustable)
        .accessibilityHidden(true)
    }
}

/// The face card in the popover: the thermostat name menu above the chosen face.
struct FaceCard: View {
    @Environment(ThermostatStore.self) private var store
    let t: Thermostat
    var choice = FaceStyleChoice()

    @State private var menu = FaceMenu()
    /// Styles picked while the panel is open, so the face redraws without waiting on UserDefaults.
    @State private var picked: [String: FaceStyle] = [:]

    private var model: FaceModel { FaceModel(thermostat: t, style: picked[t.id] ?? choice.style(for: t.id)) }

    var body: some View {
        VStack(spacing: 10) {
            header
            // Only the 2020 face is drawn so far; the others fall back to it until theirs land.
            Nest2020Face(model: model, menuOpen: menu.isOpen)
                .onTapGesture { withAnimation(.easeOut(duration: 0.15)) { menu.clickFace() } }
                .accessibilityAction(named: "Menu") { menu.clickFace() }
                .overlay {
                    if menu.isOpen {
                        FaceMenuOverlay(menu: $menu, model: model, display: Nest2020Face.display, styles: choice) {
                            picked[t.id] = $0
                        }
                    }
                }
                .frame(maxWidth: .infinity)
        }
        .onChange(of: t.id) { menu.clickOutside() }
        .padding(.vertical, 6)
        .opacity(store.isStale ? 0.75 : 1)
        .saturation(store.isStale ? 0.4 : 1)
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
