// Copyright (C) 2026 Lubos Dolezel

public import OpenCoreGraphicsShims
public import OpenSwiftUICore

// MARK: - ScrollPhase

/// The phases that a scrollable view can be in.
@available(OpenSwiftUI_v6_0, *)
public enum ScrollPhase: Equatable, Hashable, Sendable {
    /// The scroll view is not currently scrolling.
    case idle

    /// The scroll view is tracking a potential scroll event, such as a touch
    /// down before movement begins.
    case tracking

    /// The user is actively scrolling the scroll view.
    case interacting

    /// The scroll view is decelerating after user interaction ended.
    case decelerating

    /// The scroll view is performing a programmatic scroll animation.
    case animating

    /// Whether the scroll view is currently scrolling.
    public var isScrolling: Bool {
        self != .idle
    }

    public static func == (lhs: ScrollPhase, rhs: ScrollPhase) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle),
             (.tracking, .tracking),
             (.interacting, .interacting),
             (.decelerating, .decelerating),
             (.animating, .animating):
            return true
        default:
            return false
        }
    }
}

// MARK: - ScrollPhaseChangeContext

/// Contextual information about a scroll phase transition.
@available(OpenSwiftUI_v6_0, *)
public struct ScrollPhaseChangeContext: Equatable, Sendable {
    /// The geometry of the scroll view at the time of the phase change.
    public private(set) var geometry: ScrollGeometry

    /// The current velocity of the scroll view, if available.
    public private(set) var velocity: CGVector?

    package init(geometry: ScrollGeometry, velocity: CGVector? = nil) {
        self.geometry = geometry
        self.velocity = velocity
    }
}

// MARK: - Trackers

@available(OpenSwiftUI_v6_0, *)
package final class ScrollPhaseTracker {
    package private(set) var phase: ScrollPhase = .idle

    package init() {}

    package func transition(
        to newPhase: ScrollPhase,
        geometry: ScrollGeometry,
        velocity: CGVector? = nil
    ) -> (old: ScrollPhase, new: ScrollPhase, context: ScrollPhaseChangeContext)? {
        guard newPhase != phase else { return nil }
        let old = phase
        phase = newPhase
        return (old, newPhase, ScrollPhaseChangeContext(geometry: geometry, velocity: velocity))
    }
}

@available(OpenSwiftUI_v6_0, *)
package final class ScrollVisibilityTracker {
    package let threshold: Double
    package private(set) var isVisible: Bool?

    package init(threshold: Double) {
        self.threshold = Self.clampedThreshold(threshold)
    }

    package static func clampedThreshold(_ value: Double) -> Double {
        guard value.isFinite else { return 0.5 }
        return min(max(value, 0.0), 1.0)
    }

    private static func hasNoNaN(_ rect: CGRect) -> Bool {
        !rect.origin.x.isNaN && !rect.origin.y.isNaN && !rect.size.width.isNaN && !rect.size.height.isNaN
    }

    package static func isRectVisible(_ itemRect: CGRect, in visibleRect: CGRect, threshold: Double) -> Bool {
        let clamped = clampedThreshold(threshold)
        guard !itemRect.isNull, !visibleRect.isNull, hasNoNaN(itemRect), hasNoNaN(visibleRect) else {
            return false
        }
        let item = itemRect.standardized
        let visible = visibleRect.standardized
        guard item.origin.x.isFinite, item.origin.y.isFinite,
              item.size.width.isFinite, item.size.height.isFinite,
              item.size.width > 0, item.size.height > 0,
              visible.size.width > 0, visible.size.height > 0
        else {
            return false
        }
        if visible.contains(item) {
            return true
        }
        let intersection = item.intersection(visible)
        guard !intersection.isNull, intersection.size.width > 0, intersection.size.height > 0 else {
            return false
        }
        if clamped <= 0 {
            return true
        }
        let widthRatio = Double(intersection.size.width) / Double(item.size.width)
        let heightRatio = Double(intersection.size.height) / Double(item.size.height)
        return (widthRatio * heightRatio) >= clamped
    }

    package func update(itemRect: CGRect, visibleRect: CGRect) -> Bool? {
        let nowVisible = Self.isRectVisible(itemRect, in: visibleRect, threshold: threshold)
        guard nowVisible != isVisible else { return nil }
        isVisible = nowVisible
        return nowVisible
    }
}

@available(OpenSwiftUI_v6_0, *)
package final class ScrollTargetVisibilityTracker<ID: Hashable> {
    package let threshold: Double
    package private(set) var visibleIDs: [ID]?

    package init(threshold: Double) {
        self.threshold = ScrollVisibilityTracker.clampedThreshold(threshold)
    }

    package func update(targets: [(ID, CGRect)], visibleRect: CGRect) -> [ID]? {
        var next: [ID] = []
        var seen: Set<ID> = []
        for (id, rect) in targets {
            if ScrollVisibilityTracker.isRectVisible(rect, in: visibleRect, threshold: threshold),
               seen.insert(id).inserted {
                next.append(id)
            }
        }
        guard next != visibleIDs else { return nil }
        visibleIDs = next
        return next
    }
}

// GUESS: nothing reports scrolling to these modifiers, so their actions are never called.
// MARK: - View Modifiers

@available(OpenSwiftUI_v6_0, *)
private nonisolated struct ScrollPhaseChangeModifier: ViewModifier {
    let action: (ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void

    nonisolated init(action: @escaping (ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void) {
        self.action = action
    }

    @MainActor
    func body(content: Content) -> some View {
        content
    }
}

@available(OpenSwiftUI_v6_0, *)
private nonisolated struct ScrollVisibilityChangeModifier: ViewModifier {
    let threshold: Double
    let action: (Bool) -> Void

    nonisolated init(threshold: Double, action: @escaping (Bool) -> Void) {
        self.threshold = ScrollVisibilityTracker.clampedThreshold(threshold)
        self.action = action
    }

    @MainActor
    func body(content: Content) -> some View {
        content
    }
}

@available(OpenSwiftUI_v6_0, *)
private nonisolated struct ScrollTargetVisibilityChangeModifier<ID: Hashable>: ViewModifier {
    let threshold: Double
    let action: ([ID]) -> Void

    nonisolated init(threshold: Double, action: @escaping ([ID]) -> Void) {
        self.threshold = ScrollVisibilityTracker.clampedThreshold(threshold)
        self.action = action
    }

    @MainActor
    func body(content: Content) -> some View {
        content
    }
}

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Adds an action to perform when the scroll phase of the first scroll
    /// view in the hierarchy changes.
    nonisolated public func onScrollPhaseChange(
        _ action: @escaping (_ oldPhase: ScrollPhase, _ newPhase: ScrollPhase) -> Void
    ) -> some View {
        modifier(ScrollPhaseChangeModifier { oldPhase, newPhase, _ in
            action(oldPhase, newPhase)
        })
    }

    /// Adds an action to perform when the scroll phase of the first scroll
    /// view in the hierarchy changes, providing contextual geometry and velocity.
    nonisolated public func onScrollPhaseChange(
        _ action: @escaping (
            _ oldPhase: ScrollPhase,
            _ newPhase: ScrollPhase,
            _ context: ScrollPhaseChangeContext
        ) -> Void
    ) -> some View {
        modifier(ScrollPhaseChangeModifier(action: action))
    }

    /// Adds an action to perform when this view's visibility within a scroll
    /// view crosses the given threshold.
    nonisolated public func onScrollVisibilityChange(
        threshold: Double = 0.5,
        _ action: @escaping (Bool) -> Void
    ) -> some View {
        modifier(ScrollVisibilityChangeModifier(threshold: threshold, action: action))
    }

    /// Adds an action to perform when the set of visible scroll target
    /// identifiers within a scroll view changes.
    nonisolated public func onScrollTargetVisibilityChange<ID>(
        idType: ID.Type,
        threshold: Double = 0.5,
        _ action: @escaping ([ID]) -> Void
    ) -> some View where ID: Hashable {
        modifier(ScrollTargetVisibilityChangeModifier<ID>(threshold: threshold, action: action))
    }
}
