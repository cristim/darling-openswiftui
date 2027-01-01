//
//  ConcentricRectangleTests.swift
//  OpenSwiftUITests

import Foundation
@testable import OpenSwiftUI
import OpenSwiftUICore
import Testing

@available(OpenSwiftUI_v7_0, *)
private func extractCorners<S: RoundedRectangularShape>(
    _ shape: S,
    in size: CGSize?
) -> RoundedRectangularShapeCorners? {
    shape.corners(in: size)
}

@available(OpenSwiftUI_v7_0, *)
private func acceptShape<S: Shape>(_ shape: S) -> S {
    shape
}

@available(OpenSwiftUI_v7_0, *)
@Suite("ConcentricRectangle")
struct ConcentricRectangleTests {
    @Test
    func edgeCornerCasesAndStyleLiterals() {
        #expect(Edge.Corner.allCases == [.topLeading, .topTrailing, .bottomLeading, .bottomTrailing])

        let intStyle: Edge.Corner.Style = 12
        let floatStyle: Edge.Corner.Style = 12.0
        let fixedStyle: Edge.Corner.Style = .fixed(12)
        #expect(intStyle == floatStyle)
        #expect(intStyle == fixedStyle)
        #expect(intStyle.resolvedRadius == 12)

        let concentricDefault = Edge.Corner.Style.concentric
        let concentricNil = Edge.Corner.Style.concentric(minimum: nil)
        let concentricZero = Edge.Corner.Style.concentric(minimum: 0)
        let concentricMin = Edge.Corner.Style.concentric(minimum: 8)
        let concentricNegative = Edge.Corner.Style.concentric(minimum: .fixed(-5))
        #expect(concentricDefault == concentricNil)
        #expect(concentricDefault != concentricZero)
        #expect(concentricDefault != concentricMin)
        #expect(concentricDefault.resolvedRadius == 0)
        #expect(concentricZero.resolvedRadius == 0)
        #expect(concentricMin.resolvedRadius == 8)
        #expect(concentricNegative.resolvedRadius == 0)

        #expect(Edge.Corner.Style.fixed(-5).resolvedRadius == 0)
        #expect(Edge.Corner.Style.fixed(.nan).resolvedRadius == 0)
        #expect(Edge.Corner.Style.fixed(-.infinity).resolvedRadius == 0)
        #expect(Edge.Corner.Style.fixed(.infinity).resolvedRadius == .infinity)

        let set: Set<Edge.Corner.Style> = [intStyle, concentricDefault, concentricZero, concentricMin]
        #expect(set.count == 4)
    }

    @Test
    func concentricRectangleInitializersAndShapeExtensions() {
        let defaultRect = ConcentricRectangle()
        #expect(defaultRect == ConcentricRectangle(corners: .concentric, isUniform: false))
        #expect(defaultRect.isUniform == false)
        #expect(defaultRect.resolvedCornerRadii() == RectangleCornerRadii())

        let uniformDefault = ConcentricRectangle(isUniform: true)
        #expect(uniformDefault == ConcentricRectangle(corners: .concentric, isUniform: true))
        #expect(uniformDefault.isUniform == true)

        let uniform = ConcentricRectangle(corners: .concentric(minimum: 10), isUniform: true)
        #expect(uniform.resolvedCornerRadii() == RectangleCornerRadii(
            topLeading: 10,
            bottomLeading: 10,
            bottomTrailing: 10,
            topTrailing: 10
        ))

        let perCorner = ConcentricRectangle(
            topLeadingCorner: 12,
            topTrailingCorner: .concentric(minimum: 6),
            bottomLeadingCorner: nil,
            bottomTrailingCorner: 4.5
        )
        #expect(perCorner.resolvedCornerRadii() == RectangleCornerRadii(
            topLeading: 12,
            bottomLeading: 0,
            bottomTrailing: 4.5,
            topTrailing: 6
        ))

        let topBottom = ConcentricRectangle(uniformTopCorners: 14, uniformBottomCorners: 2)
        #expect(topBottom.isUniform == true)
        #expect(topBottom.resolvedCornerRadii() == RectangleCornerRadii(
            topLeading: 14,
            bottomLeading: 2,
            bottomTrailing: 2,
            topTrailing: 14
        ))

        let leadingTrailing = ConcentricRectangle(uniformLeadingCorners: 9, uniformTrailingCorners: nil)
        #expect(leadingTrailing.isUniform == true)
        #expect(leadingTrailing.resolvedCornerRadii() == RectangleCornerRadii(
            topLeading: 9,
            bottomLeading: 9,
            bottomTrailing: 0,
            topTrailing: 0
        ))

        // Verify Shape static factory overloads and that zero-arg .rect() remains unambiguous.
        let viaCorners = acceptShape(.rect(corners: .concentric(minimum: 10), isUniform: true))
        #expect(viaCorners == uniform)
        let viaPerCorner = acceptShape(.rect(topLeadingCorner: 12, bottomTrailingCorner: 4.5))
        #expect(viaPerCorner == ConcentricRectangle(topLeadingCorner: 12, bottomTrailingCorner: 4.5))
        let zeroArgRect = acceptShape(.rect())
        #expect(type(of: zeroArgRect) == UnevenRoundedRectangle.self)
        #expect(zeroArgRect.cornerRadii == RectangleCornerRadii())
        #expect(zeroArgRect.style == .continuous)
    }

    @Test
    func uniformPathAndInsettableShapeBehavior() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 60)
        let shape = ConcentricRectangle(corners: 12)
        #expect(shape.path(in: rect) == Path(roundedRect: rect, cornerRadius: 12, style: .continuous))
        #expect(shape.path(in: .null).isEmpty)

        // Zero inset matches un-inset path.
        #expect(shape.inset(by: 0).path(in: rect) == shape.path(in: rect))

        // Single and nested insets shrink both rect and radii.
        let inset4 = shape.inset(by: 4)
        #expect(
            inset4.path(in: rect) == Path(
                roundedRect: rect.insetBy(dx: 4, dy: 4),
                cornerRadius: 8,
                style: .continuous
            )
        )
        let nested = inset4.inset(by: 3)
        #expect(
            nested.path(in: rect) == Path(
                roundedRect: rect.insetBy(dx: 7, dy: 7),
                cornerRadius: 5,
                style: .continuous
            )
        )

        // Negative inset expands rect and radii.
        let outset = shape.inset(by: -2)
        #expect(
            outset.path(in: rect) == Path(
                roundedRect: rect.insetBy(dx: -2, dy: -2),
                cornerRadius: 14,
                style: .continuous
            )
        )

        // Collapsed rect yields empty path.
        #expect(shape.inset(by: 50).path(in: CGRect(x: 0, y: 0, width: 20, height: 20)).isEmpty)

        // Infinite radius stays positive (clamped by rounded-rect geometry rather than 0).
        let infiniteShape = ConcentricRectangle(corners: .fixed(.infinity))
        #expect(
            infiniteShape.path(in: rect) == Path(
                roundedRect: rect,
                cornerRadius: .infinity,
                style: .continuous
            )
        )
    }

    #if canImport(CoreGraphics)
    @Test
    func unevenCornersPath() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 60)
        let uneven = ConcentricRectangle(
            topLeadingCorner: 12,
            topTrailingCorner: 6,
            bottomLeadingCorner: 0,
            bottomTrailingCorner: 4
        )
        let expected = Path(
            roundedRect: rect,
            cornerRadii: RectangleCornerRadii(
                topLeading: 12,
                bottomLeading: 0,
                bottomTrailing: 4,
                topTrailing: 6
            ),
            style: .continuous
        )
        #expect(uneven.path(in: rect) == expected)
    }
    #endif

    @Test
    func roundedRectangularShapeConformances() {
        let size = CGSize(width: 80, height: 40)
        #expect(extractCorners(RoundedRectangle(cornerRadius: 8), in: size) != nil)
        #expect(extractCorners(UnevenRoundedRectangle(topLeadingRadius: 4), in: size) != nil)
        #expect(extractCorners(ConcentricRectangle(corners: .concentric(minimum: 6)), in: size) != nil)
    }
}
