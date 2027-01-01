//
//  MagnifyGestureTests.swift
//  OpenSwiftUITests

#if os(macOS)
import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
@testable import OpenSwiftUICore
import Testing

@MainActor
@Suite(.disabled(if: attributeGraphVendor == .oag))
struct MagnifyGestureTests {
    @Test
    func changesAccumulateWithVelocityAndStartLocation() throws {
        try withFixture(MagnifyGesture(minimumScaleDelta: 0.2)) { fixture in
            let start = CGPoint(x: 12, y: 34)
            fixture.send(.began, time: 1.0, location: start, initialScale: 1, scaleDelta: 0.0)
            #expect(fixture.phase == .possible(nil))

            fixture.send(.active, time: 1.5, location: CGPoint(x: 20, y: 40), initialScale: 1, scaleDelta: 0.5)
            guard case let .active(v1) = fixture.phase else {
                Issue.record("expected .active, got \(fixture.phase)")
                return
            }
            #expect(v1.magnification == 1.5)
            #expect(v1.startLocation == start)
            #expect(v1.velocity > 0)

            fixture.send(.ended, time: 2.0, location: CGPoint(x: 20, y: 40), initialScale: 1.5, scaleDelta: 0)
            guard case let .ended(v2) = fixture.phase else {
                Issue.record("expected .ended, got \(fixture.phase)")
                return
            }
            #expect(v2.magnification == 1.5)
            #expect(v2.startLocation == start)
        }
    }

    @Test
    func nothingFiresBelowTheThreshold() {
        withFixture(MagnifyGesture(minimumScaleDelta: 0.5)) { fixture in
            fixture.send(.began, time: 1.0, location: .zero, initialScale: 1, scaleDelta: 0.25)
            #expect(fixture.phase == .possible(nil))
            fixture.send(.ended, time: 1.2, location: .zero, initialScale: 1.25, scaleDelta: 0)
            #expect(fixture.phase == .failed)
        }
    }

    @Test
    func cancellingARecognizedPinchFails() {
        withFixture(MagnifyGesture()) { fixture in
            fixture.send(.began, time: 1.0, location: .zero, initialScale: 1, scaleDelta: 0.25)
            if case .active = fixture.phase {} else {
                Issue.record("expected .active")
            }
            fixture.send(.failed, time: 1.1, location: .zero, initialScale: 1.25, scaleDelta: 0)
            #expect(fixture.phase == .failed)
        }
    }

    private func withFixture(_ gesture: MagnifyGesture, _ body: (MagnifyFixture) throws -> Void) rethrows {
        let graph = ViewGraph(rootViewType: EmptyView.self)
        try graph.rootSubgraph.apply {
            try body(MagnifyFixture(graph: graph, gesture: gesture))
        }
    }
}

@MainActor
private final class MagnifyFixture {
    let events = Attribute(value: [EventID: any EventType]())
    let binding = EventBinding(responder: ViewResponder())
    let outputs: _GestureOutputs<MagnifyGesture.Value>

    var phase: GesturePhase<MagnifyGesture.Value> { outputs.phase.value }

    init(graph: ViewGraph, gesture: MagnifyGesture) {
        var viewInputs = _ViewInputs(withoutGeometry: graph.graphInputs)
        viewInputs.position = Attribute(value: CGPoint.zero)
        viewInputs.transform = Attribute(value: ViewTransform())
        var inputs = _GestureInputs(
            viewInputs,
            viewSubgraph: graph.rootSubgraph,
            events: events,
            time: Attribute(value: Time.zero),
            resetSeed: Attribute(value: UInt32.zero),
            inheritedPhase: Attribute(value: .failed),
            gesturePreferenceKeys: Attribute(value: PreferenceKeys())
        )
        inputs.options.setValue(true, for: .preconvertedEventLocations)
        outputs = MagnifyGesture._makeGesture(
            gesture: _GraphValue(Attribute(value: gesture)),
            inputs: inputs
        )
    }

    func send(_ phase: EventPhase, time: Double, location: CGPoint, initialScale: CGFloat, scaleDelta: CGFloat) {
        events.value = [
            EventID(type: MagnifyEvent.self, serial: 0): MagnifyEvent(
                timestamp: Time(seconds: time),
                phase: phase,
                binding: binding,
                globalLocation: location,
                scaleDelta: scaleDelta,
                initialScale: initialScale
            )
        ]
    }
}
#endif
