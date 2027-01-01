//
//  TransformShapeTests.swift
//  OpenSwiftUICoreTests

import Foundation
import OpenCoreGraphicsShims
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@Suite(.tags(.aigc))
struct TransformShapeTests {
    private struct CustomMetaShape: Shape {
        var amount: CGFloat

        nonisolated static var role: ShapeRole { .stroke }
        nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }

        nonisolated func path(in rect: CGRect) -> Path {
            Path(rect)
        }

        nonisolated func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
            CGSize(width: (proposal.width ?? 10) + amount, height: (proposal.height ?? 20) + amount)
        }

        var animatableData: CGFloat {
            get { amount }
            set { amount = newValue }
        }
    }

    @Test
    func offsetShapePathInsetAndAnimatableData() {
        let base = CGRect(x: 10, y: 20, width: 100, height: 50)
        let bySize: OffsetShape<Rectangle> = Rectangle().offset(CGSize(width: 5, height: -10))
        #expect(bySize.path(in: base).boundingRect == CGRect(x: 15, y: 10, width: 100, height: 50))

        let byPoint: OffsetShape<Rectangle> = Rectangle().offset(CGPoint(x: 3, y: 7))
        #expect(byPoint.path(in: base).boundingRect == CGRect(x: 13, y: 27, width: 100, height: 50))

        let byXY: OffsetShape<Rectangle> = Rectangle().offset(x: -4, y: 6)
        #expect(byXY.path(in: base).boundingRect == CGRect(x: 6, y: 26, width: 100, height: 50))

        let defaultOffset: OffsetShape<Rectangle> = Rectangle().offset()
        #expect(defaultOffset.offset == .zero)
        #expect(defaultOffset.path(in: base).boundingRect == base)

        let inset = bySize.inset(by: 5)
        #expect(inset.path(in: base).boundingRect == CGRect(x: 20, y: 15, width: 90, height: 40))

        var animatable = CustomMetaShape(amount: 2).offset(x: 4, y: 8)
        #expect(type(of: animatable).role == .stroke)
        #expect(animatable.layoutDirectionBehavior == .fixed)
        #expect(animatable.sizeThatFits(ProposedViewSize(width: 50, height: 60)) == CGSize(width: 52, height: 62))
        #expect(animatable.animatableData == AnimatablePair(2, CGSize(width: 4, height: 8).animatableData))
        animatable.animatableData = AnimatablePair(7, CGSize(width: 12, height: 18).animatableData)
        #expect(animatable.shape.amount == 7)
        #expect(animatable.offset == CGSize(width: 12, height: 18))
    }

    @Test
    func scaledShapeAnchorsEdgeCasesAndAnimatableData() {
        let base = CGRect(x: 10, y: 20, width: 100, height: 50)
        let centered = Rectangle().scale(0.5)
        #expect(centered.path(in: base).boundingRect == CGRect(x: 35, y: 32.5, width: 50, height: 25))

        let topLeading = Rectangle().scale(x: 0.5, y: 2.0, anchor: .topLeading)
        #expect(topLeading.path(in: base).boundingRect == CGRect(x: 10, y: 20, width: 50, height: 100))

        let zeroScale = Rectangle().scale(0)
        #expect(zeroScale.path(in: base).boundingRect == CGRect(x: 60, y: 45, width: 0, height: 0))

        let flipped = Rectangle().scale(x: -1, y: 1, anchor: .center)
        #expect(flipped.path(in: base).boundingRect.standardized == base)

        var animatable = CustomMetaShape(amount: 3).scale(x: 2, y: 4, anchor: .bottomTrailing)
        #expect(type(of: animatable).role == .stroke)
        #expect(animatable.layoutDirectionBehavior == .fixed)
        #expect(animatable.sizeThatFits(ProposedViewSize(width: 30, height: 40)) == CGSize(width: 33, height: 43))
        #expect(animatable.animatableData == AnimatablePair(
            3,
            AnimatablePair(CGSize(width: 2, height: 4).animatableData, UnitPoint.bottomTrailing.animatableData)
        ))
        let newAnchor = UnitPoint(x: 0.25, y: 0.75)
        animatable.animatableData = AnimatablePair(
            9,
            AnimatablePair(CGSize(width: 1.5, height: 2.5).animatableData, newAnchor.animatableData)
        )
        #expect(animatable.shape.amount == 9)
        #expect(animatable.scale == CGSize(width: 1.5, height: 2.5))
        #expect(abs(animatable.anchor.x - 0.25) < 1e-6)
        #expect(abs(animatable.anchor.y - 0.75) < 1e-6)
    }

    @Test
    func rotatedShapePathInsetAndAnimatableData() {
        let base = CGRect(x: 10, y: 20, width: 100, height: 40)
        let zero = Rectangle().rotation(.zero, anchor: .center)
        #expect(zero.path(in: base).boundingRect == base)
        #expect(zero.inset(by: 5).path(in: base).boundingRect == CGRect(x: 15, y: 25, width: 90, height: 30))

        #if canImport(CoreGraphics)
        let quarter = Rectangle().rotation(.degrees(90), anchor: .center)
        let rotatedRect = quarter.path(in: base).boundingRect
        #expect(abs(rotatedRect.minX - 40) < 1e-4)
        #expect(abs(rotatedRect.minY - (-10)) < 1e-4)
        #expect(abs(rotatedRect.width - 40) < 1e-4)
        #expect(abs(rotatedRect.height - 100) < 1e-4)

        let insetRect = quarter.inset(by: 5).path(in: base).boundingRect
        #expect(abs(insetRect.width - 30) < 1e-4)
        #expect(abs(insetRect.height - 90) < 1e-4)

        let fullTurn = Rectangle().rotation(.degrees(360), anchor: .topLeading).path(in: base).boundingRect
        #expect(abs(fullTurn.minX - base.minX) < 1e-4)
        #expect(abs(fullTurn.minY - base.minY) < 1e-4)
        #expect(abs(fullTurn.width - base.width) < 1e-4)
        #expect(abs(fullTurn.height - base.height) < 1e-4)

        let negativeTurn = Rectangle().rotation(.degrees(-90), anchor: .topLeading).path(in: base).boundingRect
        #expect(abs(negativeTurn.minX - 10) < 1e-4)
        #expect(abs(negativeTurn.minY - (-80)) < 1e-4)
        #expect(abs(negativeTurn.width - 40) < 1e-4)
        #expect(abs(negativeTurn.height - 100) < 1e-4)

        let square = CGRect(x: 0, y: 0, width: 100, height: 100)
        let diagonal = Rectangle().rotation(.degrees(45), anchor: .center).path(in: square).boundingRect
        let expectedSide = 100 * sqrt(2.0)
        #expect(abs(diagonal.width - expectedSide) < 1e-3)
        #expect(abs(diagonal.height - expectedSide) < 1e-3)
        #endif

        var animatable = CustomMetaShape(amount: 1).rotation(.radians(0.5), anchor: .topLeading)
        #expect(type(of: animatable).role == .stroke)
        #expect(animatable.layoutDirectionBehavior == .fixed)
        #expect(animatable.sizeThatFits(ProposedViewSize(width: 20, height: 20)) == CGSize(width: 21, height: 21))
        #expect(animatable.animatableData == AnimatablePair(
            1,
            AnimatablePair(Angle.radians(0.5).animatableData, UnitPoint.topLeading.animatableData)
        ))
        animatable.animatableData = AnimatablePair(
            5,
            AnimatablePair(Angle.radians(1.25).animatableData, UnitPoint(x: 0.5, y: 1.0).animatableData)
        )
        #expect(animatable.shape.amount == 5)
        #expect(abs(animatable.angle.radians - 1.25) < 1e-6)
        #expect(abs(animatable.anchor.x - 0.5) < 1e-6)
        #expect(abs(animatable.anchor.y - 1.0) < 1e-6)
    }

    @Test
    func transformedShapeAppliesAffineTransformAndForwardsMetadataAndAnimatableData() {
        let base = CGRect(x: 10, y: 20, width: 40, height: 20)
        let t = CGAffineTransform(scaleX: 2, y: 3).translatedBy(x: 5, y: 10)
        let transformed = Rectangle().transform(t)
        let expected = base.applying(t)
        let actual = transformed.path(in: base).boundingRect
        #expect(abs(actual.minX - expected.minX) < 1e-4)
        #expect(abs(actual.minY - expected.minY) < 1e-4)
        #expect(abs(actual.width - expected.width) < 1e-4)
        #expect(abs(actual.height - expected.height) < 1e-4)

        #if canImport(CoreGraphics)
        let shear = CGAffineTransform(a: 1, b: 0, c: 0.5, d: 1, tx: 0, ty: 0)
        let sheared = Rectangle().transform(shear).path(in: CGRect(x: 0, y: 0, width: 20, height: 10)).boundingRect
        #expect(abs(sheared.width - 25) < 1e-4)
        #expect(abs(sheared.height - 10) < 1e-4)
        #endif

        var custom = CustomMetaShape(amount: 4).transform(.identity)
        #expect(type(of: custom).role == .stroke)
        #expect(custom.layoutDirectionBehavior == .fixed)
        #expect(custom.sizeThatFits(ProposedViewSize(width: 10, height: 15)) == CGSize(width: 14, height: 19))
        #expect(custom.animatableData == 4)
        custom.animatableData = 11
        #expect(custom.shape.amount == 11)
    }
}
