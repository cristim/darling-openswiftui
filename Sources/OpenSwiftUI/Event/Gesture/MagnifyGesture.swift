//
//  MagnifyGesture.swift
//  OpenSwiftUI

public import Foundation
@_spi(ForOpenSwiftUIOnly)
public import OpenSwiftUICore

// MARK: - MagnifyGesture

/// Tracks the scale of a pinch.
@available(OpenSwiftUI_v5_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct MagnifyGesture: PrimitiveGesture, PubliclyPrimitiveGesture, Gesture {
    /// The state of the pinch.
    public struct Value: Equatable, Sendable {
        /// When the latest event happened.
        public var time: Date

        /// The scale, starting at 1.
        public var magnification: CGFloat

        /// How fast the scale changes per second.
        public var velocity: CGFloat

        /// The start point as a unit point; always the center for now.
        public var startAnchor: UnitPoint

        /// Where the pinch began.
        public var startLocation: CGPoint

        internal init(
            time: Date,
            magnification: CGFloat,
            velocity: CGFloat,
            startAnchor: UnitPoint,
            startLocation: CGPoint
        ) {
            self.time = time
            self.magnification = magnification
            self.velocity = velocity
            self.startAnchor = startAnchor
            self.startLocation = startLocation
        }
    }

    /// How far the scale must move from 1 to be recognized.
    public var minimumScaleDelta: CGFloat

    /// Creates a gesture with that threshold.
    public init(minimumScaleDelta: CGFloat = 0.01) {
        self.minimumScaleDelta = minimumScaleDelta
    }

    private struct StateType: GestureStateProtocol {
        var isRecognized = false
        var startLocation: CGPoint?
        var velocitySampler = VelocitySampler<CGFloat>()
    }

    nonisolated public static func _makeGesture(
        gesture: _GraphValue<MagnifyGesture>,
        inputs: _GestureInputs
    ) -> _GestureOutputs<Value> {
        makeGesture(gesture: gesture, inputs: inputs)
    }

    package var internalBody: some Gesture<Value> {
        let minimumScaleDelta = minimumScaleDelta
        let listener = EventListener<MagnifyEvent>(ignoresOtherEvents: true)
        return StateType.gesture(content: listener) { state, phase in
            switch phase {
            case .possible:
                return .possible(nil)
            case let .active(event), let .ended(event):
                let scale = event.initialScale + event.scaleDelta
                if state.startLocation == nil {
                    state.startLocation = event.location
                }
                state.velocitySampler.addSample(scale, time: event.timestamp)
                state.isRecognized = state.isRecognized || abs(scale - 1) >= minimumScaleDelta
                guard state.isRecognized else {
                    return phase.isEnded ? .failed : .possible(nil)
                }
                let value = Value(
                    time: Date(timeIntervalSinceReferenceDate: event.timestamp.seconds),
                    magnification: scale,
                    velocity: state.velocitySampler.velocity.valuePerSecond,
                    // EventListener<MagnifyEvent> does not carry view bounds; default startAnchor to .center.
                    startAnchor: .center,
                    startLocation: state.startLocation ?? event.location
                )
                return phase.withValue(value)
            case .failed:
                return .failed
            }
        }
    }

    public typealias Body = Never
}

@available(*, unavailable)
extension MagnifyGesture: Sendable {}
