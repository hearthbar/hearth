import CoreGraphics
import Foundation

/// Where the face sends setpoint changes. ThermostatStore in the app.
@MainActor
protocol SetpointSink: AnyObject {
    func setTargets(heatC: Double?, coolC: Double?)
}

extension ThermostatStore: SetpointSink {}

/// The round dial shared by the faces: a 270° ring, colder at lower left, warmer at lower right,
/// with a gap at the bottom. Angles are in degrees, 0° east, clockwise, as SwiftUI draws them.
struct Dial {
    let scale: TemperatureScale
    let size: CGSize

    static let start = 135.0
    static let sweep = 270.0

    var center: CGPoint { CGPoint(x: size.width / 2, y: size.height / 2) }
    var radius: CGFloat { min(size.width, size.height) / 2 }

    private var range: ClosedRange<Double> { scale.range }

    func angle(for value: Double) -> Double {
        let v = min(max(value, range.lowerBound), range.upperBound)
        return Self.start + (v - range.lowerBound) / (range.upperBound - range.lowerBound) * Self.sweep
    }

    /// The temperature under a point. In the gap at the bottom it reads the nearer end.
    func value(at p: CGPoint) -> Double {
        var a = atan2(Double(p.y - center.y), Double(p.x - center.x)) * 180 / .pi
        if a < Self.start { a += 360 }
        let end = Self.start + Self.sweep
        if a > end { return a < end + (360 - Self.sweep) / 2 ? range.upperBound : range.lowerBound }
        return range.lowerBound + (a - Self.start) / Self.sweep * (range.upperBound - range.lowerBound)
    }

    func point(for value: Double, radius r: CGFloat) -> CGPoint {
        let a = angle(for: value) * .pi / 180
        return CGPoint(x: center.x + r * CGFloat(cos(a)), y: center.y + r * CGFloat(sin(a)))
    }
}

/// Turns arrow keys, scrolling and dragging on the ring into setpoints for the store.
@MainActor
struct FaceControls {
    let model: FaceModel
    let sink: SetpointSink
    /// While the face menu is open the setpoint holds, as the device's dial works the menu instead.
    var menuOpen = false

    /// Moves `handle`, or the first one in use, one display step.
    func step(_ direction: Double, handle: FaceModel.Handle? = nil) {
        guard !menuOpen, let h = handle ?? model.handles.first, let next = model.stepped(h, by: direction) else { return }
        sink.setTargets(heatC: next.heatC, coolC: next.coolC)
    }

    /// Moves `handle` to the temperature under `point` on the dial.
    func drag(to point: CGPoint, on dial: Dial, handle: FaceModel.Handle) {
        guard !menuOpen, let next = model.dragged(handle, to: dial.value(at: point)) else { return }
        sink.setTargets(heatC: next.heatC, coolC: next.coolC)
    }

    /// The setpoint in use nearest a display temperature.
    func handle(near value: Double) -> FaceModel.Handle? {
        func shown(_ h: FaceModel.Handle) -> Double { (h == .heat ? model.heat : model.cool) ?? .infinity }
        return model.handles.min { abs(shown($0) - value) < abs(shown($1) - value) }
    }
}

/// Adds up small trackpad scrolls until they make one step.
struct ScrollSteps {
    static let threshold: CGFloat = 6
    private var total: CGFloat = 0

    /// One step up (1) or down (-1) once enough has been scrolled, else nil.
    mutating func add(_ delta: CGFloat) -> Double? {
        total += delta
        guard abs(total) >= Self.threshold else { return nil }
        defer { total = 0 }
        return total > 0 ? 1 : -1
    }
}
