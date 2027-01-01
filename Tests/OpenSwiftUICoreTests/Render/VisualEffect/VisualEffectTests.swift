// Copyright (C) 2026 Darling contributors

import OpenCoreGraphicsShims
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct VisualEffectTests {
    private typealias OffsetData = AnimatablePair<EmptyAnimatableData, AnimatablePair<CGFloat, CGFloat>>
    private typealias ScaleData = AnimatablePair<
        EmptyAnimatableData,
        AnimatablePair<CGSize.AnimatableData, UnitPoint.AnimatableData>
    >
    private typealias RotationData = AnimatablePair<
        EmptyAnimatableData,
        AnimatablePair<Angle.AnimatableData, UnitPoint.AnimatableData>
    >
    private typealias RoundedClipData = AnimatablePair<EmptyAnimatableData, CGSize.AnimatableData>

    @Test
    func offsetAnimatesBothDistances() throws {
        let data = try #require(EmptyVisualEffect().offset(x: 10, y: 25).animatableData as? OffsetData)
        #expect(data.second == CGSize(width: 10, height: 25).animatableData)

        let bySize = try #require(
            EmptyVisualEffect().offset(CGSize(width: -4, height: 12)).animatableData as? OffsetData
        )
        #expect(bySize.second == CGSize(width: -4, height: 12).animatableData)
    }

    @Test
    func offsetDistancesDefaultToZero() throws {
        let data = try #require(EmptyVisualEffect().offset().animatableData as? OffsetData)
        #expect(data.second == .zero)
    }

    @Test
    func opacityAnimatesItsAmount() throws {
        let data = try #require(
            EmptyVisualEffect().opacity(0.25).animatableData as? AnimatablePair<EmptyAnimatableData, Double>
        )
        #expect(data.second == 0.25)
    }

    @Test
    func scaleEffectOverloadsAnimateScaleAndAnchor() throws {
        let bySize = try #require(
            EmptyVisualEffect().scaleEffect(CGSize(width: 0.8, height: 1.2), anchor: .topLeading).animatableData as? ScaleData
        )
        #expect(bySize.second.first == CGSize(width: 0.8, height: 1.2).animatableData)
        #expect(bySize.second.second == UnitPoint.topLeading.animatableData)

        let uniform = try #require(
            EmptyVisualEffect().scaleEffect(1.5, anchor: .bottomTrailing).animatableData as? ScaleData
        )
        #expect(uniform.second.first == CGSize(width: 1.5, height: 1.5).animatableData)
        #expect(uniform.second.second == UnitPoint.bottomTrailing.animatableData)

        let byXY = try #require(
            EmptyVisualEffect().scaleEffect(x: 2.0, y: 0.5).animatableData as? ScaleData
        )
        #expect(byXY.second.first == CGSize(width: 2.0, height: 0.5).animatableData)
        #expect(byXY.second.second == UnitPoint.center.animatableData)
    }

    @Test
    func rotationEffectAndClipShapeComposeAsVisualEffect() throws {
        let rotated = try #require(
            EmptyVisualEffect().rotationEffect(.degrees(45), anchor: .leading).animatableData as? RotationData
        )
        #expect(rotated.second.first == Angle.degrees(45).animatableData)
        #expect(rotated.second.second == UnitPoint.leading.animatableData)

        let clipped = try #require(
            EmptyVisualEffect().clipShape(RoundedRectangle(cornerRadius: 8), style: FillStyle(eoFill: true))
                .animatableData as? RoundedClipData
        )
        #expect(clipped.second == CGSize(width: 8, height: 8).animatableData)
    }

    @Test
    func laterEffectsFollowEarlierOnes() throws {
        let data = try #require(
            EmptyVisualEffect().offset(x: 10, y: 25).opacity(0.5).animatableData as? AnimatablePair<OffsetData, Double>
        )
        #expect(data.first.second == CGSize(width: 10, height: 25).animatableData)
        #expect(data.second == 0.5)
    }

    @Test
    func modifiedContentWritesAnimatableDataToBothParts() {
        var content = ModifiedContent(
            content: _OffsetEffect(offset: .zero),
            modifier: _OpacityEffect(opacity: 1)
        )
        content.animatableData = .init(CGSize(width: 3, height: 4).animatableData, 0.5)
        #expect(content.content.offset == CGSize(width: 3, height: 4))
        #expect(content.modifier.opacity == 0.5)
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func scrollTransitionPhaseConfigurationAndViewModifier() throws {
        #expect(ScrollTransitionPhase.topLeading.isIdentity == false)
        #expect(ScrollTransitionPhase.topLeading.value == -1.0)
        #expect(ScrollTransitionPhase.identity.isIdentity == true)
        #expect(ScrollTransitionPhase.identity.value == 0.0)
        #expect(ScrollTransitionPhase.bottomTrailing.isIdentity == false)
        #expect(ScrollTransitionPhase.bottomTrailing.value == 1.0)

        #expect(ScrollTransitionConfiguration.Threshold.hidden.storage == .visible(0.0))
        #expect(ScrollTransitionConfiguration.Threshold.visible.storage == .visible(1.0))
        #expect(ScrollTransitionConfiguration.interactive.thresholdValue.storage == .visible(1.0))

        let hiddenInset = ScrollTransitionConfiguration.Threshold.hidden.inset(by: 12)
        let centeredInset = ScrollTransitionConfiguration.Threshold.centered.inset(by: 12)
        #expect(hiddenInset.storage == .inset(.visible(0.0), 12))
        #expect(centeredInset.storage == .inset(.centered, 12))
        #expect(hiddenInset.storage != centeredInset.storage)

        let interp = ScrollTransitionConfiguration.Threshold.hidden.interpolated(towards: .centered, amount: 0.25)
        #expect(interp.storage == .interpolated(0.25, .visible(0.0), .centered))

        let config = ScrollTransitionConfiguration.interactive(timingCurve: .linear)
            .threshold(.visible(0.5))
            .animation(.default)
        #expect(config.kind == .interactive(timingCurve: .linear))
        #expect(config.thresholdValue.storage == .visible(0.5))
        #expect(config.customAnimation == .default)

        let animated = ScrollTransitionConfiguration.animated.threshold(.centered).animation(.linear)
        #expect(animated.kind == .animated(.linear))
        #expect(animated.thresholdValue.storage == .centered)
        #expect(ScrollTransitionConfiguration.identity.kind == .identity)

        let view = Color.red.scrollTransition(.interactive, axis: .vertical) { content, phase in
            content.scaleEffect(phase.isIdentity ? 1.0 : 0.85).opacity(phase.isIdentity ? 1.0 : 0.5)
        }
        let mirror = Mirror(reflecting: view)
        let modifier = try #require(mirror.descendant("modifier"))
        let modMirror = Mirror(reflecting: modifier)
        #expect(modMirror.descendant("axis") as? Axis == .vertical)
        let topLeading = try #require(modMirror.descendant("topLeading") as? ScrollTransitionConfiguration)
        let bottomTrailing = try #require(modMirror.descendant("bottomTrailing") as? ScrollTransitionConfiguration)
        #expect(topLeading.kind == .interactive(timingCurve: .easeInOut))
        #expect(bottomTrailing.kind == .interactive(timingCurve: .easeInOut))

        let split = Color.blue.scrollTransition(
            topLeading: .animated,
            bottomTrailing: .identity,
            axis: .horizontal
        ) { content, phase in
            content.opacity(phase.isIdentity ? 1.0 : 0.2)
        }
        let splitMod = try #require(Mirror(reflecting: split).descendant("modifier"))
        let splitMirror = Mirror(reflecting: splitMod)
        #expect(splitMirror.descendant("axis") as? Axis == .horizontal)
        #expect((splitMirror.descendant("topLeading") as? ScrollTransitionConfiguration)?.kind == .animated(.default))
        #expect((splitMirror.descendant("bottomTrailing") as? ScrollTransitionConfiguration)?.kind == .identity)
    }
}
