//
//  ScrollPhaseAndTargetTests.swift
//  OpenSwiftUITests

import OpenCoreGraphicsShims
@testable import OpenSwiftUI
import OpenSwiftUICore
import Testing

struct ScrollPhaseAndTargetTests {
    @Test
    func scrollPhaseCasesAndContextEquality() {
        let all: [ScrollPhase] = [.idle, .tracking, .interacting, .decelerating, .animating]
        #expect(Set(all).count == 5)
        #expect(!ScrollPhase.idle.isScrolling)
        #expect(ScrollPhase.tracking.isScrolling && ScrollPhase.interacting.isScrolling)
        #expect(ScrollPhase.decelerating.isScrolling && ScrollPhase.animating.isScrolling)
        #expect(ScrollPhase.interacting == .interacting && ScrollPhase.interacting != .decelerating)

        let g = ScrollGeometry(
            contentOffset: CGPoint(x: 0, y: 20),
            contentSize: CGSize(width: 300, height: 1200),
            contentInsets: .zero,
            containerSize: CGSize(width: 300, height: 400)
        )
        let c1 = ScrollPhaseChangeContext(geometry: g, velocity: CGVector(dx: 0, dy: 2.5))
        let c2 = ScrollPhaseChangeContext(geometry: g, velocity: CGVector(dx: 0, dy: 2.5))
        let c3 = ScrollPhaseChangeContext(geometry: g, velocity: nil)
        #expect(c1 == c2 && c1 != c3)
    }

    @Test
    func scrollPhaseTrackerTransitionsAndDeduplicates() {
        let tracker = ScrollPhaseTracker()
        let g1 = ScrollGeometry(
            contentOffset: CGPoint(x: 0, y: 20),
            contentSize: CGSize(width: 300, height: 1200),
            contentInsets: .zero,
            containerSize: CGSize(width: 300, height: 400)
        )
        #expect(tracker.transition(to: .idle, geometry: g1) == nil)
        let t1 = tracker.transition(to: .interacting, geometry: g1, velocity: CGVector(dx: 0, dy: 2.5))
        #expect(t1?.old == .idle && t1?.new == .interacting && t1?.context.geometry == g1)
        #expect(tracker.transition(to: .interacting, geometry: g1) == nil)
        #expect(tracker.transition(to: .decelerating, geometry: g1)?.new == .decelerating)
        #expect(tracker.transition(to: .idle, geometry: g1)?.old == .decelerating)
    }

    @Test
    func scrollVisibilityTrackerThresholdsAndEdgeCases() {
        let visibleRect = CGRect(x: 0, y: 0, width: 100, height: 100)
        let tracker = ScrollVisibilityTracker(threshold: 0.5)

        #expect(tracker.update(itemRect: CGRect(x: 0, y: 50, width: 100, height: 100), visibleRect: visibleRect) == true)
        #expect(tracker.update(itemRect: CGRect(x: 0, y: 20, width: 100, height: 100), visibleRect: visibleRect) == nil)
        #expect(tracker.update(itemRect: CGRect(x: 0, y: 60, width: 100, height: 100), visibleRect: visibleRect) == false)
        #expect(tracker.update(itemRect: .zero, visibleRect: visibleRect) == nil)

        // Exact full containment at threshold == 1.0 even with fractional IEEE-754 coords
        #expect(ScrollVisibilityTracker.isRectVisible(
            CGRect(x: 100.1, y: 100.1, width: 0.3, height: 0.3),
            in: CGRect(x: 0, y: 0, width: 200, height: 200),
            threshold: 1.0
        ))
        // Unstandardized negative-size rect
        #expect(ScrollVisibilityTracker.isRectVisible(
            CGRect(x: 50, y: 50, width: -50, height: -50),
            in: visibleRect,
            threshold: 1.0
        ))
        // NaN rect must never report visible
        #expect(!ScrollVisibilityTracker.isRectVisible(
            CGRect(x: 0, y: 0, width: 50, height: 50),
            in: CGRect(x: CGFloat.nan, y: 0, width: 100, height: 100),
            threshold: 0.5
        ))
        // Extreme area without overflow
        #expect(ScrollVisibilityTracker.isRectVisible(
            CGRect(x: 0, y: 0, width: 1e200, height: 1e200),
            in: CGRect(x: 0, y: 0, width: 1e200, height: 1e200),
            threshold: 1.0
        ))
        // Threshold 0 means any non-empty intersection
        #expect(ScrollVisibilityTracker.isRectVisible(CGRect(x: 99, y: 99, width: 100, height: 100), in: visibleRect, threshold: 0))
        #expect(!ScrollVisibilityTracker.isRectVisible(CGRect(x: 100, y: 0, width: 100, height: 100), in: visibleRect, threshold: 0))
        #expect(ScrollVisibilityTracker.clampedThreshold(.nan) == 0.5)
        #expect(ScrollVisibilityTracker.clampedThreshold(-1) == 0.0 && ScrollVisibilityTracker.clampedThreshold(2) == 1.0)
    }

    @Test
    func scrollTargetVisibilityTrackerDeduplicatesAndPreservesOrder() {
        let visibleRect = CGRect(x: 0, y: 0, width: 100, height: 200)
        let tracker = ScrollTargetVisibilityTracker<String>(threshold: 0.5)
        let targets: [(String, CGRect)] = [
            ("a", CGRect(x: 0, y: 0, width: 100, height: 100)),
            ("a", CGRect(x: 0, y: 10, width: 100, height: 100)),
            ("b", CGRect(x: 0, y: 150, width: 100, height: 100)),
            ("c", CGRect(x: 0, y: 180, width: 100, height: 100)),
        ]
        #expect(tracker.update(targets: targets, visibleRect: visibleRect) == ["a", "b"])
        #expect(tracker.update(targets: targets, visibleRect: visibleRect) == nil)
        #expect(tracker.update(targets: [], visibleRect: visibleRect) == [])
        let shifted = CGRect(x: 0, y: 120, width: 100, height: 200)
        #expect(tracker.update(targets: targets, visibleRect: shifted) == ["b", "c"])
    }

    @Test
    func pagingScrollTargetBehaviorSnapsAndHandlesEdgeCases() {
        let behavior: PagingScrollTargetBehavior = .paging
        let pageSize = CGSize(width: 200, height: 400)
        let orig = ScrollTarget(rect: CGRect(x: 200, y: 0, width: 200, height: 400))

        // Nearest page snap
        var t1 = ScrollTarget(rect: CGRect(x: 330, y: 50, width: 200, height: 400))
        let ctx1 = ScrollTargetBehaviorContext(originalTarget: orig, velocity: .zero, containerSize: pageSize, axes: [.horizontal, .vertical])
        #expect(ctx1.debugDescription.contains("ScrollTargetBehaviorContext"))
        behavior.updateTarget(&t1, context: ctx1)
        #expect(t1.rect.origin == CGPoint(x: 400, y: 0))

        // Positive velocity steps forward; negative velocity steps back; deadzone stays put
        var tFwd = ScrollTarget(rect: CGRect(x: 220, y: 10, width: 200, height: 400))
        behavior.updateTarget(&tFwd, context: ScrollTargetBehaviorContext(originalTarget: orig, velocity: CGVector(dx: 1.0, dy: 0), containerSize: pageSize, axes: [.horizontal]))
        #expect(tFwd.rect.origin == CGPoint(x: 400, y: 10))

        var tBack = ScrollTarget(rect: CGRect(x: 190, y: 0, width: 200, height: 400))
        behavior.updateTarget(&tBack, context: ScrollTargetBehaviorContext(originalTarget: orig, velocity: CGVector(dx: -1.0, dy: 0), containerSize: pageSize, axes: [.horizontal]))
        #expect(tBack.rect.origin == CGPoint(x: 0, y: 0))

        var tZeroClamp = ScrollTarget(rect: CGRect(x: 0, y: 0, width: 200, height: 400))
        behavior.updateTarget(&tZeroClamp, context: ScrollTargetBehaviorContext(originalTarget: tZeroClamp, velocity: CGVector(dx: -2.0, dy: 0), containerSize: pageSize, axes: [.horizontal]))
        #expect(tZeroClamp.rect.origin.x == 0)

        var tDeadzone = ScrollTarget(rect: CGRect(x: 210, y: 0, width: 200, height: 400))
        behavior.updateTarget(&tDeadzone, context: ScrollTargetBehaviorContext(originalTarget: orig, velocity: CGVector(dx: 0.2, dy: 0), containerSize: pageSize, axes: [.horizontal]))
        #expect(tDeadzone.rect.origin.x == 200)

        // Non-finite proposed, zero containerSize, subnormal pageLength
        var tNan = ScrollTarget(rect: CGRect(x: CGFloat.nan, y: 50, width: 200, height: 400))
        behavior.updateTarget(&tNan, context: ScrollTargetBehaviorContext(originalTarget: orig, velocity: CGVector(dx: 1.0, dy: 0), containerSize: pageSize, axes: [.horizontal]))
        #expect(tNan.rect.origin.x.isNaN)

        var tZeroSize = ScrollTarget(rect: CGRect(x: 123, y: 45, width: 200, height: 400))
        behavior.updateTarget(&tZeroSize, context: ScrollTargetBehaviorContext(originalTarget: orig, velocity: .zero, containerSize: .zero, axes: [.horizontal, .vertical]))
        #expect(tZeroSize.rect.origin == CGPoint(x: 123, y: 45))

        var tSubnormal = ScrollTarget(rect: CGRect(x: 10, y: 0, width: 200, height: 400))
        behavior.updateTarget(&tSubnormal, context: ScrollTargetBehaviorContext(originalTarget: orig, velocity: .zero, containerSize: CGSize(width: 1e-320, height: 400), axes: [.horizontal]))
        #expect(tSubnormal.rect.origin.x == 10)
    }

    @Test
    func viewAlignedBehaviorEnvironmentAndModifiers() {
        let limits: [ViewAlignedScrollTargetBehavior.LimitBehavior] = [
            .automatic, .always, .alwaysByOne, .alwaysByFew, .never,
        ]
        #expect(Set(limits).count == 5)
        let b = ViewAlignedScrollTargetBehavior.viewAligned(limitBehavior: .alwaysByOne)
        #expect(b.limitBehavior == .alwaysByOne)

        var target = ScrollTarget(rect: CGRect(x: -10, y: -25, width: 100, height: 100))
        b.updateTarget(&target, context: ScrollTargetBehaviorContext(originalTarget: target, velocity: .zero, containerSize: CGSize(width: 100, height: 100), axes: [.horizontal]))
        #expect(target.rect.origin == CGPoint(x: 0, y: -25))

        var positive = ScrollTarget(rect: CGRect(x: 30, y: CGFloat.nan, width: 100, height: 100))
        b.updateTarget(&positive, context: ScrollTargetBehaviorContext(originalTarget: positive, velocity: .zero, containerSize: CGSize(width: 100, height: 100), axes: [.horizontal, .vertical]))
        #expect(positive.rect.origin.x == 30 && positive.rect.origin.y.isNaN)

        var env = EnvironmentValues()
        #expect(env.scrollTargetBehavior == nil && !env.isScrollTargetLayoutEnabled)
        env.scrollTargetBehavior = b
        env.isScrollTargetLayoutEnabled = true
        #expect(env.scrollTargetBehavior is ViewAlignedScrollTargetBehavior && env.isScrollTargetLayoutEnabled)

        let composed = Color.red
            .scrollTargetLayout()
            .scrollTargetBehavior(.paging)
            .onScrollPhaseChange { _, _ in }
            .onScrollPhaseChange { _, _, _ in }
            .onScrollVisibilityChange(threshold: 0.5) { _ in }
            .onScrollTargetVisibilityChange(idType: String.self) { _ in }
        _ = composed
    }
}
