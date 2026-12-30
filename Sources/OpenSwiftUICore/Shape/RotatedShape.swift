//
//  RotatedShape.swift
//  OpenSwiftUICore

public import OpenCoreGraphicsShims

// MARK: - RotatedShape

/// A shape with a rotation transform applied to it.
@available(OpenSwiftUI_v1_0, *)
@frozen
public struct RotatedShape<Content>: Shape where Content: Shape {
    /// The source shape.
    public var shape: Content

    /// The rotation angle applied to `shape`.
    public var angle: Angle

    /// The anchor point around which `shape` is rotated.
    public var anchor: UnitPoint

    @inlinable
    public init(shape: Content, angle: Angle, anchor: UnitPoint = .center) {
        self.shape = shape
        self.angle = angle
        self.anchor = anchor
    }

    nonisolated public func path(in rect: CGRect) -> Path {
        let anchorX = rect.minX + anchor.x * rect.width
        let anchorY = rect.minY + anchor.y * rect.height
        let transform = CGAffineTransform(translationX: anchorX, y: anchorY)
            .rotated(by: angle)
            .translatedBy(x: -anchorX, y: -anchorY)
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
        AnimatablePair<Angle.AnimatableData, UnitPoint.AnimatableData>
    >

    public var animatableData: AnimatableData {
        get {
            AnimatablePair(
                shape.animatableData,
                AnimatablePair(angle.animatableData, anchor.animatableData)
            )
        }
        set {
            shape.animatableData = newValue.first
            angle.animatableData = newValue.second.first
            anchor.animatableData = newValue.second.second
        }
    }
}

@available(OpenSwiftUI_v1_0, *)
extension RotatedShape: InsettableShape where Content: InsettableShape {
    public typealias InsetShape = RotatedShape<Content.InsetShape>

    @inlinable
    nonisolated public func inset(by amount: CGFloat) -> RotatedShape<Content.InsetShape> {
        RotatedShape<Content.InsetShape>(shape: shape.inset(by: amount), angle: angle, anchor: anchor)
    }
}

// MARK: - Shape + Rotation

@available(OpenSwiftUI_v1_0, *)
extension Shape {
    /// Rotates this shape around an anchor point.
    @inlinable
    nonisolated public func rotation(_ angle: Angle, anchor: UnitPoint = .center) -> RotatedShape<Self> {
        RotatedShape(shape: self, angle: angle, anchor: anchor)
    }
}
