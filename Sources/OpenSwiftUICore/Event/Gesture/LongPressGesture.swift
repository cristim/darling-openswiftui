// Copyright (C) 2026 Lubos Dolezel

public import Foundation

/// A gesture that ends once the user has pressed for long enough without moving far.
///
/// Its value is true from the start of the press.
@available(OpenSwiftUI_v1_0, *)
public struct LongPressGesture: PrimitiveGesture, PubliclyPrimitiveGesture, Gesture {
    public typealias Value = Bool

    public typealias Body = Never

    /// The time in seconds that the press must last.
    public var minimumDuration: Double

    /// The distance in points at which a moving press fails.
    public var maximumDistance: CGFloat

    public init(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10) {
        self.minimumDuration = minimumDuration
        self.maximumDistance = maximumDistance
    }

    nonisolated public static func _makeGesture(
        gesture: _GraphValue<LongPressGesture>,
        inputs: _GestureInputs
    ) -> _GestureOutputs<Bool> {
        makeGesture(gesture: gesture, inputs: inputs)
    }

    package var internalBody: some Gesture<Bool> {
        PressState.gesture(
            content: EventListener<TappableEvent>()
                .duration(minimum: minimumDuration)
                .gated(by: DistanceGesture(maximumDistance: maximumDistance).coordinateSpace(.global))
                .eventFilter(forType: MouseEvent.self) { $0.button == .primary }
        ) { (_: inout PressState, phase: GesturePhase<Double>) -> GesturePhase<Bool> in
            switch phase {
            // Active before the time is up, because only active gestures reach `updating` and `onChanged`.
            case let .possible(elapsed): elapsed == nil ? .possible(nil) : .active(true)
            case .active, .ended: .ended(true)
            case .failed: .failed
            }
        }
        // GUESS: like a drag, waits for the gestures inside the view, which come first. Until those fail, `updating`
        // and `onChanged` do not start either.
        .dependency(.pausedUntilFailed)
        .category(.longPress)
    }

    private struct PressState: GestureStateProtocol {}
}

@available(*, unavailable)
extension LongPressGesture: Sendable {}

// MARK: - View + onLongPressGesture

internal struct LongPressCallbacks: GestureCallbacks {
    typealias Value = Bool

    struct StateType: GestureStateProtocol {
        var isPressing = false
    }

    var pressing: ((Bool) -> Void)?
    var action: () -> Void

    func dispatch(phase: GesturePhase<Bool>, state: inout StateType) -> (() -> Void)? {
        switch phase {
        case .possible:
            return nil
        case .active:
            guard !state.isPressing else { return nil }
            state.isPressing = true
            guard let pressing else { return nil }
            return { pressing(true) }
        case .ended:
            let wasPressing = state.isPressing
            state.isPressing = false
            return {
                if wasPressing {
                    pressing?(false)
                }
                action()
            }
        case .failed:
            guard state.isPressing else { return nil }
            state.isPressing = false
            guard let pressing else { return nil }
            return { pressing(false) }
        }
    }

    func cancel(state: StateType) -> (() -> Void)? {
        guard state.isPressing, let pressing else { return nil }
        return { pressing(false) }
    }
}

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Adds an action to perform when this view recognizes a long press gesture.
    @_disfavoredOverload
    nonisolated public func onLongPressGesture(
        minimumDuration: Double = 0.5,
        maximumDistance: CGFloat = 10,
        pressing: ((Bool) -> Void)? = nil,
        perform action: @escaping () -> Void
    ) -> some View {
        gesture(
            LongPressGesture(
                minimumDuration: minimumDuration,
                maximumDistance: maximumDistance
            ).callbacks(LongPressCallbacks(pressing: pressing, action: action)),
            including: .all
        )
    }

    /// Adds an action to perform when this view recognizes a long press gesture.
    @available(OpenSwiftUI_v3_0, *)
    nonisolated public func onLongPressGesture(
        minimumDuration: Double = 0.5,
        maximumDistance: CGFloat = 10,
        perform action: @escaping () -> Void,
        onPressingChanged: ((Bool) -> Void)? = nil
    ) -> some View {
        onLongPressGesture(
            minimumDuration: minimumDuration,
            maximumDistance: maximumDistance,
            pressing: onPressingChanged,
            perform: action
        )
    }
}
