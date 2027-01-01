//
//  ScaledShape.swift
//  OpenSwiftUICore

public import OpenCoreGraphicsShims

// MARK: - ScaledShape

/// A shape with a scale transform applied to it.
@available(OpenSwiftUI_v1_0, *)
@frozen
public struct ScaledShape<Content>: Shape where Content: Shape {
    /// The source shape.
    public var shape: Content

    /// The scale factors applied to `shape`.
    public var scale: CGSize

    /// The anchor point around which `shape` is scaled.
    public var anchor: UnitPoint

    @inlinable
    public init(shape: Content, scale: CGSize, anchor: UnitPoint = .center) {
        self.shape = shape
        self.scale = scale
        self.anchor = anchor
    }

    nonisolated public func path(in rect: CGRect) -> Path {
        let anchorX = rect.minX + anchor.x * rect.width
        let anchorY = rect.minY + anchor.y * rect.height
        let transform = CGAffineTransform(
            a: scale.width,
            b: 0,
            c: 0,
            d: scale.height,
            tx: anchorX - scale.width * anchorX,
            ty: anchorY - scale.height * anchorY
        )
        return shape.path(in: rect).applying(transform)
    }

    @available(OpenSwiftUI_v3_0, *)
    nonisolated public static var role: ShapeRole {
        Content.role
    }

    @available(OpenSwiftUI_v5_0, *)
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior {
        shape.layoutDirectionBehavior
    }

    @available(OpenSwiftUI_v4_0, *)
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        shape.sizeThatFits(proposal)
    }

    public typealias AnimatableData = AnimatablePair<
        Content.AnimatableData,
        AnimatablePair<CGSize.AnimatableData, UnitPoint.AnimatableData>
    >

    public var animatableData: AnimatableData {
        get {
            AnimatablePair(
                shape.animatableData,
                AnimatablePair(scale.animatableData, anchor.animatableData)
            )
        }
        set {
            shape.animatableData = newValue.first
            scale.animatableData = newValue.second.first
            anchor.animatableData = newValue.second.second
        }
    }
}

// MARK: - Shape + Scale

@available(OpenSwiftUI_v1_0, *)
extension Shape {
    /// Scales this shape without changing its bounding frame.
    @inlinable
    nonisolated public func scale(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> ScaledShape<Self> {
        ScaledShape(shape: self, scale: CGSize(width: x, height: y), anchor: anchor)
    }

    /// Scales this shape uniformly without changing its bounding frame.
    @inlinable
    nonisolated public func scale(_ scale: CGFloat, anchor: UnitPoint = .center) -> ScaledShape<Self> {
        ScaledShape(shape: self, scale: CGSize(width: scale, height: scale), anchor: anchor)
    }
}
