import SwiftUI

/// Hearth's drawing of the Nest Thermostat E: a matte white body around a frosted white display,
/// a ring of soft ticks with a long tick at each setpoint and the room's number beside its own tick,
/// the setpoint large in the middle. The frost takes on the mode color while the system heats or
/// cools. Drag on the ring, hover and scroll, or use the arrow keys to change it.
struct EFace: View {
    @Environment(ThermostatStore.self) private var store
    let model: FaceModel
    /// The face menu is open on top: input leaves the setpoint alone.
    var menuOpen = false

    static let size: CGFloat = 236
    private static let rim: CGFloat = 16
    /// The round frosted display inside the white body, where the face menu opens.
    static let display = size - rim * 2

    /// The frost and the ink drawn on it.
    static let frost = Color(white: 0.9)
    static let ink = Color(white: 0.2)
    static let dim = Color(white: 0.48)
    static let menu = FaceMenuLook(fill: frost, ink: ink, dim: dim)

    private var t: Thermostat { model.thermostat }
    private var scale: TemperatureScale { t.scale }
    private var controls: FaceControls { FaceControls(model: model, sink: store, menuOpen: menuOpen) }
    private var dial: Dial { Dial(scale: scale, size: CGSize(width: Self.size, height: Self.size)) }
    private var color: Color { FacePalette.ring(model.ring) }

    /// The system is running in the direction the face is set for, so the frost glows.
    private var glowing: Bool {
        switch (model.ring, t.hvac) {
        case (.heat, .heating), (.cool, .cooling), (.heatCool, .heating), (.heatCool, .cooling): return true
        default: return false
        }
    }

    private var glow: Color { t.hvac == .cooling ? Theme.cool : Theme.heat }
    private var ink: Color { glowing ? .white : Self.ink }
    private var dim: Color { glowing ? .white.opacity(0.85) : Self.dim }

    var body: some View {
        ZStack {
            shell
            frost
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

    /// The white body: matte, lit from the top, with a soft edge where it meets the frost.
    private var shell: some View {
        Circle()
            .fill(LinearGradient(colors: [Color(white: 0.99), Color(white: 0.9)], startPoint: .top, endPoint: .bottom))
            .overlay(Circle().strokeBorder(Color.black.opacity(0.12), lineWidth: 1))
            .overlay(Circle().strokeBorder(Color.black.opacity(0.1), lineWidth: 1.5).padding(Self.rim - 1.5))
            .shadow(color: .black.opacity(0.22), radius: 6, y: 3)
    }

    /// The frosted display: milky white, the mode color diffused through it while the system runs.
    private var frost: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [Color(white: 0.95), Self.frost, Color(white: 0.84)],
                                         center: .init(x: 0.5, y: 0.4), startRadius: 0, endRadius: Self.display * 0.55))
            Circle()
                .fill(RadialGradient(colors: [glow.opacity(0.95), glow.opacity(0.7)], center: .init(x: 0.5, y: 0.45),
                                     startRadius: 0, endRadius: Self.display * 0.6))
                .opacity(glowing ? 1 : 0)
            // The frost's inner edge, a little shade where the lens curves away.
            Circle().strokeBorder(Color.black.opacity(0.08), lineWidth: 6).blur(radius: 4)
        }
        .clipShape(Circle())
        .padding(Self.rim)
    }

    private var ticks: some View {
        let dial = dial, model = model, scale = scale, room = model.room
        let ink = ink, mark = glowing ? Color.white : color
        let roomLabel = room.map { format(scale.snap($0)) }
        return Canvas { ctx, _ in
            let outer = Self.display / 2 - 7
            let inner = outer - 12
            let lo = scale.range.lowerBound, hi = scale.range.upperBound
            // Ticks between the room and the setpoint, or across the Auto band, are drawn darker.
            let set = [model.heat, model.cool].compactMap { $0 }
            let span: ClosedRange<Double>? = {
                if model.ring == .heatCool, let h = model.heat, let c = model.cool { return h...c }
                guard let room, let s = set.first, model.isAdjustable else { return nil }
                return min(room, s)...max(room, s)
            }()
            let count = 72
            for i in 0...count {
                let v = lo + (hi - lo) * Double(i) / Double(count)
                let strong = span?.contains(v) ?? false
                var p = Path()
                p.move(to: dial.point(for: v, radius: inner))
                p.addLine(to: dial.point(for: v, radius: outer))
                ctx.stroke(p, with: .color(ink.opacity(strong ? 0.7 : 0.2)), lineWidth: 1.4)
            }
            // The room: a short tick with its number just inside the ring.
            if let room, let roomLabel {
                var p = Path()
                p.move(to: dial.point(for: room, radius: inner + 2))
                p.addLine(to: dial.point(for: room, radius: outer))
                ctx.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                let label = Text(roomLabel).font(.system(size: 11, weight: .semibold)).foregroundColor(ink)
                ctx.draw(label, at: dial.point(for: room, radius: inner - 11))
            }
            // Each setpoint: a long tick reaching in from the edge, in the mode color on the frost.
            for (h, value) in [(FaceModel.Handle.heat, model.heat), (.cool, model.cool)] {
                guard let value, model.ring != .eco else { continue }
                let c = model.ring == .heatCool && !glowing ? (h == .heat ? Theme.heat : Theme.cool) : mark
                var p = Path()
                p.move(to: dial.point(for: value, radius: inner - 6))
                p.addLine(to: dial.point(for: value, radius: outer + 2))
                ctx.stroke(p, with: .color(c), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            }
        }
        // The frost softens everything drawn behind it.
        .blur(radius: 0.5)
        .allowsHitTesting(false)
    }

    private var readout: some View {
        VStack(spacing: 0) {
            Text(caption)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(dim)
                .frame(height: 14)
            big
        }
        .foregroundStyle(ink)
        .blur(radius: 0.3)
        .offset(y: -4)
    }

    @ViewBuilder private var big: some View {
        switch model.ring {
        case .heatCool:
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                number(model.heat, size: 46)
                Circle().fill(dim).frame(width: 5, height: 5).alignmentGuide(.firstTextBaseline) { $0[.bottom] + 14 }
                number(model.cool, size: 46)
            }
        case .eco:
            VStack(spacing: 2) {
                Image(systemName: "leaf.fill").font(.system(size: 30)).foregroundStyle(Theme.eco)
                Text(ecoRange).font(.system(size: 13, weight: .medium)).foregroundStyle(dim).monospacedDigit()
            }
        case .off:
            Text("OFF").font(.system(size: 40, weight: .light, design: .rounded)).tracking(2)
        case .offline:
            Image(systemName: "wifi.slash").font(.system(size: 34, weight: .light)).foregroundStyle(dim)
        case .heat, .cool:
            number(model.heat ?? model.cool, size: 72)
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
