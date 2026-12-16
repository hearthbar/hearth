import SwiftUI

/// The input every face shares: drag on the ring, hover and scroll, the arrow keys and the
/// accessibility adjust action, all sent through FaceControls.
struct FaceInput: ViewModifier {
    let controls: FaceControls
    let dial: Dial
    /// The setpoint under the pointer or being dragged, for faces that light it up.
    @Binding var lit: FaceModel.Handle?

    /// The setpoint the arrow keys move. In Auto it is the one last touched.
    @State private var editing: FaceModel.Handle?
    @State private var dragging: FaceModel.Handle?
    @State private var hovered: FaceModel.Handle?
    @State private var scroll = ScrollSteps()

    private var model: FaceModel { controls.model }
    private var scale: TemperatureScale { model.thermostat.scale }

    private var active: FaceModel.Handle? {
        if let editing, model.handles.contains(editing) { return editing }
        return model.handles.first
    }

    func body(content: Content) -> some View {
        content
            .contentShape(Circle())
            .gesture(drag)
            .onContinuousHover { phase in
                switch phase {
                case .active(let p): hovered = controls.handle(near: dial.value(at: p))
                case .ended: hovered = nil
                }
                lit = dragging ?? hovered
            }
            .onWheelScroll { delta in
                guard let d = scroll.add(delta), let h = hovered ?? active else { return }
                editing = h
                controls.step(d, handle: h)
            }
            .background(keyboard)
            .help(model.isAdjustable ? "Drag the ring, scroll, or use the arrow keys" : "")
            .accessibilityAdjustableAction { direction in
                controls.step(direction == .increment ? 1 : -1, handle: active)
            }
    }

    /// Dragging moves the setpoint nearest where the drag began to the point on the ring.
    private var drag: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { e in
                if dragging == nil {
                    guard let h = controls.handle(near: dial.value(at: e.startLocation)) else { return }
                    dragging = h
                    editing = h
                    lit = h
                }
                guard let h = dragging else { return }
                let v = dial.value(at: e.location)
                if let shown = h == .heat ? model.heat : model.cool, abs(shown - scale.snap(v)) < 0.01 { return }
                controls.drag(to: e.location, on: dial, handle: h)
            }
            .onEnded { _ in
                dragging = nil
                lit = hovered
            }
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

extension View {
    func faceInput(_ controls: FaceControls, dial: Dial, lit: Binding<FaceModel.Handle?> = .constant(nil)) -> some View {
        modifier(FaceInput(controls: controls, dial: dial, lit: lit))
    }
}

// MARK: - Scroll wheel support

private struct ScrollWheelModifier: ViewModifier {
    let action: (CGFloat) -> Void
    @State private var monitor: Any?
    @State private var hovering = false

    /// Follows the fingers, right or up raising, and skips momentum so a flick can't run away.
    func body(content: Content) -> some View {
        content
            .onHover { hovering = $0 }
            .onAppear {
                monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
                    guard hovering else { return event }
                    guard event.momentumPhase.isEmpty else { return nil }
                    let sign: CGFloat = event.isDirectionInvertedFromDevice ? 1 : -1
                    action((event.scrollingDeltaX - event.scrollingDeltaY) * sign)
                    return nil
                }
            }
            .onDisappear {
                if let monitor { NSEvent.removeMonitor(monitor) }
                monitor = nil
            }
    }
}

extension View {
    /// Scrolling that follows the fingers: up or right raises, without momentum.
    func onWheelScroll(_ action: @escaping (CGFloat) -> Void) -> some View {
        modifier(ScrollWheelModifier(action: action))
    }
}
