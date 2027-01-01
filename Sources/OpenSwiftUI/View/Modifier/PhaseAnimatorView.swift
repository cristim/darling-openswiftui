// Copyright (C) 2026 Lubos Dolezel

import Dispatch
@_spi(ForSwiftChartsOnly)
public import OpenSwiftUICore

// MARK: - PhaseAnimatorTriggerBox & PhaseStepper

@available(OpenSwiftUI_v5_0, *)
package struct PhaseAnimatorTriggerBox: Equatable {
    private let value: Any
    private let isEqual: (Any) -> Bool

    package init<T: Equatable>(_ value: T) {
        self.value = value
        self.isEqual = { ($0 as? T) == value }
    }

    package static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.isEqual(rhs.value)
    }
}

@available(OpenSwiftUI_v5_0, *)
package struct PhaseStepper: Equatable {
    package private(set) var currentIndex: Int = 0
    package private(set) var isAnimating: Bool = false

    package init() {}

    package func currentPhase<Phase>(in phases: [Phase]) -> Phase? {
        guard !phases.isEmpty else { return nil }
        return phases[currentIndex % phases.count]
    }

    package func targetIndex(phaseCount: Int, starting: Bool) -> Int {
        guard phaseCount > 1 else { return 0 }
        return starting ? 1 : (currentIndex + 1) % phaseCount
    }

    /// Starts (or restarts) a triggered cycle at the first active phase.
    /// Returns `true` if there are more steps to animate toward before returning to index 0.
    @discardableResult
    package mutating func beginCycle(phaseCount: Int) -> Bool {
        guard phaseCount > 1 else {
            currentIndex = 0
            isAnimating = false
            return false
        }
        currentIndex = 1
        isAnimating = true
        return true
    }

    /// Advances to the next phase in an active triggered cycle.
    /// Returns `true` if additional steps remain before returning to the initial phase.
    @discardableResult
    package mutating func advanceStep(phaseCount: Int) -> Bool {
        guard isAnimating, phaseCount > 1 else {
            currentIndex = 0
            isAnimating = false
            return false
        }
        let next = (currentIndex + 1) % phaseCount
        currentIndex = next
        if next == 0 {
            isAnimating = false
            return false
        }
        return true
    }

    /// Advances by one phase in continuous mode, wrapping around `phaseCount`.
    package mutating func advanceContinuous(phaseCount: Int) {
        guard phaseCount > 1 else {
            currentIndex = 0
            isAnimating = false
            return
        }
        isAnimating = true
        currentIndex = (currentIndex + 1) % phaseCount
    }

    package mutating func cancel() {
        currentIndex = 0
        isAnimating = false
    }
}

// MARK: - PhaseAnimator View

// As in PhaseAnimator.swift.
private let phaseMinimumDuration = 0.003

/// A container view that animates its content by stepping through a sequence of phases.
@available(OpenSwiftUI_v5_0, *)
nonisolated public struct PhaseAnimator<Phase, Content>: View where Phase: Equatable, Content: View {
    package let phases: [Phase]
    package let trigger: PhaseAnimatorTriggerBox?
    package let content: (Phase) -> Content
    package let animation: (Phase) -> Animation?

    /// Creates a phase animator that continuously cycles through `phases`.
    public init<S>(
        _ phases: S,
        @ViewBuilder content: @escaping (Phase) -> Content,
        animation: @escaping (Phase) -> Animation? = { _ in .default }
    ) where S: Sequence, S.Element == Phase {
        self.phases = Array(phases)
        self.trigger = nil
        self.content = content
        self.animation = animation
    }

    /// Creates a phase animator that cycles once through `phases` whenever `trigger` changes.
    public init<S, T>(
        _ phases: S,
        trigger: T,
        @ViewBuilder content: @escaping (Phase) -> Content,
        animation: @escaping (Phase) -> Animation? = { _ in .default }
    ) where S: Sequence, S.Element == Phase, T: Equatable {
        self.phases = Array(phases)
        self.trigger = PhaseAnimatorTriggerBox(trigger)
        self.content = content
        self.animation = animation
    }

    @MainActor
    @ViewBuilder
    public var body: some View {
        if let trigger {
            TriggeredPhaseAnimatorView(
                phases: phases,
                trigger: trigger,
                content: content,
                animation: animation
            )
        } else {
            ContinuousPhaseAnimatorView(
                phases: phases,
                content: content,
                animation: animation
            )
        }
    }
}

@available(OpenSwiftUI_v5_0, *)
private struct ContinuousPhaseAnimatorView<Phase: Equatable, Content: View>: View {
    let phases: [Phase]
    let content: (Phase) -> Content
    let animation: (Phase) -> Animation?

    @State private var stepper = PhaseStepper()
    @State private var generation = 0

    @ViewBuilder
    var body: some View {
        if let phase = stepper.currentPhase(in: phases) {
            content(phase)
                .onAppear {
                    generation &+= 1
                    advance(expected: generation)
                }
                .onDisappear {
                    generation &+= 1
                    stepper.cancel()
                }
        } else {
            EmptyView()
        }
    }

    private func advance(expected: Int) {
        guard phases.count > 1 else {
            stepper.cancel()
            return
        }
        DispatchQueue.main.async {
            guard generation == expected, phases.count > 1 else { return }
            let nextIndex = stepper.targetIndex(phaseCount: phases.count, starting: false)
            let targetPhase = phases[nextIndex]
            let start = DispatchTime.now()
            withAnimation(animation(targetPhase), completionCriteria: .logicallyComplete) {
                stepper.advanceContinuous(phaseCount: phases.count)
            } completion: {
                guard generation == expected else { return }
                DispatchQueue.main.asyncAfter(deadline: start + phaseMinimumDuration) {
                    advance(expected: expected)
                }
            }
        }
    }
}

@available(OpenSwiftUI_v5_0, *)
private struct TriggeredPhaseAnimatorView<Phase: Equatable, Content: View>: View {
    let phases: [Phase]
    let trigger: PhaseAnimatorTriggerBox
    let content: (Phase) -> Content
    let animation: (Phase) -> Animation?

    @State private var stepper = PhaseStepper()
    @State private var generation = 0

    @ViewBuilder
    var body: some View {
        if let phase = stepper.currentPhase(in: phases) {
            content(phase)
                .onChange(of: trigger) {
                    generation &+= 1
                    runCycle(expected: generation, starting: true)
                }
                .onDisappear {
                    generation &+= 1
                    stepper.cancel()
                }
        } else {
            EmptyView()
        }
    }

    private func runCycle(expected: Int, starting: Bool) {
        guard phases.count > 1 else {
            stepper.cancel()
            return
        }
        DispatchQueue.main.async {
            guard generation == expected, phases.count > 1 else { return }
            let nextIndex = stepper.targetIndex(phaseCount: phases.count, starting: starting)
            let targetPhase = phases[nextIndex]
            let start = DispatchTime.now()
            var hasMore = false
            withAnimation(animation(targetPhase), completionCriteria: .logicallyComplete) {
                hasMore = starting
                    ? stepper.beginCycle(phaseCount: phases.count)
                    : stepper.advanceStep(phaseCount: phases.count)
            } completion: {
                guard hasMore, generation == expected else { return }
                DispatchQueue.main.asyncAfter(deadline: start + phaseMinimumDuration) {
                    runCycle(expected: expected, starting: false)
                }
            }
        }
    }
}

// MARK: - View.phaseAnimator(_:trigger:content:animation:)

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Animates effects on this view across `phases` whenever `trigger` changes.
    nonisolated public func phaseAnimator<Phase, Phases, Trigger, Content>(
        _ phases: Phases,
        trigger: Trigger,
        @ViewBuilder content: @escaping (PlaceholderContentView<Self>, Phase) -> Content,
        animation: @escaping (Phase) -> Animation? = { _ in .default }
    ) -> some View where Phase: Equatable, Phases: Sequence, Trigger: Equatable, Content: View, Phases.Element == Phase {
        modifier(
            TriggeredPhaseAnimatorModifier<Phase, Self, Content>(
                phases: Array(phases),
                trigger: PhaseAnimatorTriggerBox(trigger),
                content: content,
                animation: animation
            )
        )
    }
}

@available(OpenSwiftUI_v5_0, *)
nonisolated package struct TriggeredPhaseAnimatorModifier<Phase: Equatable, Base: View, Result: View>: ViewModifier {
    package let phases: [Phase]
    package let trigger: PhaseAnimatorTriggerBox
    package let content: (PlaceholderContentView<Base>, Phase) -> Result
    package let animation: (Phase) -> Animation?

    @MainActor
    @ViewBuilder
    package func body(content base: Content) -> some View {
        if phases.isEmpty {
            base
        } else {
            PhaseAnimator(phases, trigger: trigger, content: { phase in
                base.modifier(PlaceholderContentView<Base>.withPlaceholderContent { placeholder in
                    content(placeholder, phase)
                })
            }, animation: animation)
        }
    }
}
