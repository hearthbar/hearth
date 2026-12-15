import SwiftUI

/// Hearth's drawing of the Nest Learning Thermostat: a wide brushed steel ring around a round glass
/// display, a full ring of fine ticks with a long tick at each setpoint and the room's number beside
/// its own tick, the setpoint large in the middle. The display fills with the mode color while the
/// system heats or cools. Drag on the ring, hover and scroll, or use the arrow keys to change it.
struct LearningFace: View {
    @Environment(ThermostatStore.self) private var store
    let model: FaceModel
    /// The face menu is open on top: input leaves the setpoint alone.
    var menuOpen = false

    static let size: CGFloat = 236
    private static let steel: CGFloat = 20
    /// The round glass display inside the steel ring, where the face menu opens.
    static let display = size - steel * 2

    private var t: Thermostat { model.thermostat }
    private var scale: TemperatureScale { t.scale }
    private var controls: FaceControls { FaceControls(model: model, sink: store, menuOpen: menuOpen) }
    private var dial: Dial { Dial(scale: scale, size: CGSize(width: Self.size, height: Self.size)) }
    private var color: Color { FacePalette.ring(model.ring) }

    /// The system is running in the direction the face is set for, so the display glows.
    private var glowing: Bool {
        switch (model.ring, t.hvac) {
        case (.heat, .heating), (.cool, .cooling), (.heatCool, .heating), (.heatCool, .cooling): return true
        default: return false
        }
    }

    private var glow: Color { t.hvac == .cooling ? Theme.cool : Theme.heat }

    var body: some View {
        ZStack {
            steel
            glass
            ticks
            readout
        }
        .frame(width: Self.size, height: Self.size)
        .animation(.easeInOut(duration: 0.4), value: glowing)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: model.heat)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: model.cool)
        .accessibilityElement()
        .accessibilityLabel("\(t.name) thermostat")
        .accessibilityValue(accessibilityValue)
        .faceInput(controls, dial: dial)
    }

    // MARK: Drawing

    /// The steel ring: a brushed sweep with fine circular grain, a dark bevel on the inside edge.
    private var steel: some View {
        Circle()
            .fill(AngularGradient(colors: [Color(white: 0.82), Color(white: 0.55), Color(white: 0.88),
                                           Color(white: 0.5), Color(white: 0.78), Color(white: 0.6),
                                           Color(white: 0.82)],
                                  center: .center, angle: .degrees(-30)))
            .overlay {
                Canvas { ctx, size in
                    let c = CGPoint(x: size.width / 2, y: size.height / 2)
                    var r = Self.display / 2 + 1
                    while r < size.width / 2 {
                        let ring = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
                        ctx.stroke(ring, with: .color(.white.opacity(0.07)), lineWidth: 0.5)
                        r += 1.5
                    }
                }
            }
            .overlay(Circle().strokeBorder(Color.black.opacity(0.25), lineWidth: 1))
            .overlay(Circle().strokeBorder(Color.black.opacity(0.55), lineWidth: 2).padding(Self.steel - 2))
            .shadow(color: .black.opacity(0.3), radius: 7, y: 3)
    }

    /// The glass display: black, or the mode color while the system runs, lit from the top.
    private var glass: some View {
        ZStack {
            Circle().fill(FacePalette.display)
            Circle()
                .fill(RadialGradient(colors: [glow, glow.opacity(0.82)], center: .init(x: 0.5, y: 0.35),
                                     startRadius: 0, endRadius: Self.display * 0.6))
                .opacity(glowing ? 1 : 0)
            Circle()
                .fill(LinearGradient(colors: [.white.opacity(0.08), .clear], startPoint: .top, endPoint: .center))
        }
        .padding(Self.steel)
    }

    private var ticks: some View {
        let dial = dial, model = model, scale = scale, room = model.room
        let mark = glowing ? FacePalette.ink : color
        let roomLabel = room.map { format(scale.snap($0)) }
        return Canvas { ctx, _ in
            let outer = Self.display / 2 - 6
            let inner = outer - 14
            let lo = scale.range.lowerBound, hi = scale.range.upperBound
            // Ticks between the room and the setpoint, or across the Auto band, are drawn bright.
            let set = [model.heat, model.cool].compactMap { $0 }
            let span: ClosedRange<Double>? = {
                if model.ring == .heatCool, let h = model.heat, let c = model.cool { return h...c }
                guard let room, let s = set.first, model.isAdjustable else { return nil }
                return min(room, s)...max(room, s)
            }()
            let count = 90
            for i in 0...count {
                let v = lo + (hi - lo) * Double(i) / Double(count)
                let bright = span?.contains(v) ?? false
                var p = Path()
                p.move(to: dial.point(for: v, radius: inner))
                p.addLine(to: dial.point(for: v, radius: outer))
                ctx.stroke(p, with: .color(.white.opacity(bright ? 0.85 : 0.22)), lineWidth: 1.2)
            }
            // The room: a short bright tick with its number just inside the ring.
            if let room, let roomLabel {
                var p = Path()
                p.move(to: dial.point(for: room, radius: inner + 2))
                p.addLine(to: dial.point(for: room, radius: outer))
                ctx.stroke(p, with: .color(FacePalette.ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                let label = Text(roomLabel).font(.system(size: 11, weight: .semibold)).foregroundColor(FacePalette.ink)
                ctx.draw(label, at: dial.point(for: room, radius: inner - 11))
            }
            // Each setpoint: a long tick reaching in from the edge, in the mode color on black.
            for (h, value) in [(FaceModel.Handle.heat, model.heat), (.cool, model.cool)] {
                guard let value, model.ring != .eco else { continue }
                let c = model.ring == .heatCool && !glowing ? (h == .heat ? Theme.heat : Theme.cool) : mark
                var p = Path()
                p.move(to: dial.point(for: value, radius: inner - 6))
                p.addLine(to: dial.point(for: value, radius: outer + 2))
                ctx.stroke(p, with: .color(c), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            }
        }
        .allowsHitTesting(false)
    }

    private var readout: some View {
        VStack(spacing: 0) {
            Text(caption)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(glowing ? FacePalette.ink.opacity(0.85) : FacePalette.dim)
                .frame(height: 14)
            big
        }
        .foregroundStyle(FacePalette.ink)
        .offset(y: -4)
    }

    @ViewBuilder private var big: some View {
        switch model.ring {
        case .heatCool:
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                number(model.heat, size: 46)
                Circle().fill(FacePalette.dim).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 14 }
                number(model.cool, size: 46)
            }
        case .eco:
            VStack(spacing: 2) {
                Image(systemName: "leaf.fill").font(.system(size: 30)).foregroundStyle(Theme.eco)
                Text(ecoRange).font(.system(size: 13, weight: .medium)).foregroundStyle(FacePalette.dim).monospacedDigit()
            }
        case .off:
            Text("OFF").font(.system(size: 40, weight: .ultraLight, design: .rounded)).tracking(2)
        case .offline:
            Image(systemName: "wifi.slash").font(.system(size: 34, weight: .light)).foregroundStyle(FacePalette.dim)
        case .heat, .cool:
            number(model.heat ?? model.cool, size: 72)
        }
    }

    private func number(_ value: Double?, size: CGFloat) -> some View {
        Text(value.map(format) ?? "--")
            .font(.system(size: size, weight: .ultraLight, design: .rounded))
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
        case .eco: return "ECO"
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

    private var ecoRange: String {
        [model.heat, model.cool].compactMap { $0.map { format(scale.snap($0)) } }.joined(separator: " · ")
    }

    private var accessibilityValue: String {
        let set = [model.heat, model.cool].compactMap { $0.map { format($0) } }.joined(separator: " to ")
        let room = model.room.map { "inside \(format(scale.snap($0)))" } ?? ""
        return [caption.capitalized, set, room].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}
