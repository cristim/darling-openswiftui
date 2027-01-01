// Copyright (C) 2026 Darling contributors

// MARK: - ScrollTransitionPhase

/// The phases that a view transitions between when it scrolls among other views.
@available(OpenSwiftUI_v5_0, *)
@frozen
public enum ScrollTransitionPhase: Hashable, Sendable {
    /// The view is being inserted at the top or leading edge of the visible area.
    case topLeading

    /// The view is in the visible area and should not be transformed by the transition.
    case identity

    /// The view is being inserted at the bottom or trailing edge of the visible area.
    case bottomTrailing

    /// Returns `true` when the phase is ``identity``.
    public var isIdentity: Bool {
        self == .identity
    }

    /// A numeric representation of the phase: `-1` for `topLeading`, `0` for `identity`, `1` for `bottomTrailing`.
    public var value: Double {
        switch self {
        case .topLeading: -1.0
        case .identity: 0.0
        case .bottomTrailing: 1.0
        }
    }
}

// MARK: - ScrollTransitionConfiguration

/// The configuration of a scroll transition that is applied to a view.
@available(OpenSwiftUI_v5_0, *)
public struct ScrollTransitionConfiguration: Sendable {
    /// Describes the threshold at which a view is considered visible during a scroll transition.
    public struct Threshold: Sendable {
        package indirect enum Storage: Equatable, Sendable {
            case visible(Double)
            case centered
            case inset(Storage, Double)
            case interpolated(Double, Storage, Storage)
        }

        package let storage: Storage

        package init(_ storage: Storage) {
            self.storage = storage
        }

        /// The view is considered visible once it is completely inside the visible region (100% visible).
        public static var visible: ScrollTransitionConfiguration.Threshold {
            .visible(1.0)
        }

        /// The view is considered visible once `amount` (in `0...1`) of it intersects the visible region.
        public static func visible(_ amount: Double) -> ScrollTransitionConfiguration.Threshold {
            Threshold(.visible(amount))
        }

        /// The view is considered visible as soon as any portion enters the visible region (0% visible).
        public static var hidden: ScrollTransitionConfiguration.Threshold {
            .visible(0.0)
        }

        /// The view is considered visible once its center enters the visible region.
        public static var centered: ScrollTransitionConfiguration.Threshold {
            Threshold(.centered)
        }

        /// Offsets this threshold boundary inward by `distance` points.
        public func inset(by distance: Double) -> ScrollTransitionConfiguration.Threshold {
            Threshold(.inset(storage, distance))
        }

        /// Interpolates between this threshold and `other` by `amount`.
        public func interpolated(
            towards other: ScrollTransitionConfiguration.Threshold,
            amount: Double
        ) -> ScrollTransitionConfiguration.Threshold {
            Threshold(.interpolated(amount, storage, other.storage))
        }
    }

    package enum Kind: Equatable, Sendable {
        case interactive(timingCurve: UnitCurve)
        case animated(Animation)
        case identity
    }

    package var kind: Kind
    package var thresholdValue: Threshold
    package var customAnimation: Animation?

    package init(
        kind: Kind,
        threshold: Threshold = .visible,
        animation: Animation? = nil
    ) {
        self.kind = kind
        self.thresholdValue = threshold
        self.customAnimation = animation
    }

    /// Creates a new configuration that interactively interpolates the transition's effect as the view is scrolled.
    public static var interactive: ScrollTransitionConfiguration {
        .interactive(timingCurve: .easeInOut)
    }

    /// Creates a new configuration that interactively interpolates the transition using `timingCurve`.
    public static func interactive(timingCurve: UnitCurve = .easeInOut) -> ScrollTransitionConfiguration {
        ScrollTransitionConfiguration(kind: .interactive(timingCurve: timingCurve))
    }

    /// Creates a new configuration that animates the transition changes when the view crosses the visibility threshold.
    public static var animated: ScrollTransitionConfiguration {
        .animated(.default)
    }

    /// Creates a new configuration that animates transition changes using `animation`.
    public static func animated(_ animation: Animation = .default) -> ScrollTransitionConfiguration {
        ScrollTransitionConfiguration(kind: .animated(animation))
    }

    /// Creates a new configuration that leaves the view in the identity phase.
    public static var identity: ScrollTransitionConfiguration {
        ScrollTransitionConfiguration(kind: .identity)
    }

    /// Sets the threshold at which the view is considered fully visible.
    public func threshold(_ threshold: ScrollTransitionConfiguration.Threshold) -> ScrollTransitionConfiguration {
        var copy = self
        copy.thresholdValue = threshold
        return copy
    }

    /// Sets the animation with which the transition is applied.
    public func animation(_ animation: Animation) -> ScrollTransitionConfiguration {
        var copy = self
        if case .animated = copy.kind {
            copy.kind = .animated(animation)
        }
        copy.customAnimation = animation
        return copy
    }
}

// MARK: - View + scrollTransition

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Applies the given transition, animating between the phases of the transition as this view appears and disappears
    /// within the visible region of the containing scroll view.
    nonisolated public func scrollTransition(
        _ configuration: ScrollTransitionConfiguration = .interactive,
        axis: Axis? = nil,
        transition: @escaping @Sendable (EmptyVisualEffect, ScrollTransitionPhase) -> some VisualEffect
    ) -> some View {
        scrollTransition(
            topLeading: configuration,
            bottomTrailing: configuration,
            axis: axis,
            transition: transition
        )
    }

    /// Applies the given transition with separate configurations for top/leading and bottom/trailing edges.
    nonisolated public func scrollTransition(
        topLeading: ScrollTransitionConfiguration,
        bottomTrailing: ScrollTransitionConfiguration,
        axis: Axis? = nil,
        transition: @escaping @Sendable (EmptyVisualEffect, ScrollTransitionPhase) -> some VisualEffect
    ) -> some View {
        modifier(
            ScrollTransitionModifier(
                topLeading: topLeading,
                bottomTrailing: bottomTrailing,
                axis: axis,
                transition: transition
            )
        )
    }
}

// GUESS: the phase is always identity; scrolling a view does not change it.
@available(OpenSwiftUI_v5_0, *)
nonisolated package struct ScrollTransitionModifier<Effect: VisualEffect>: ViewModifier {
    package let topLeading: ScrollTransitionConfiguration
    package let bottomTrailing: ScrollTransitionConfiguration
    package let axis: Axis?
    package let transition: @Sendable (EmptyVisualEffect, ScrollTransitionPhase) -> Effect

    @MainActor
    package func body(content: Content) -> some View {
        let transition = self.transition
        content.visualEffect { effect, _ in
            transition(effect, .identity)
        }
    }
}
