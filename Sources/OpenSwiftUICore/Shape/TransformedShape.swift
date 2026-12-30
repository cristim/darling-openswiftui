//
//  TransformedShape.swift
//  OpenSwiftUICore

public import OpenCoreGraphicsShims

// MARK: - TransformedShape

/// A shape with an affine transform applied to it.
@available(OpenSwiftUI_v1_0, *)
@frozen
public struct TransformedShape<Content>: Shape where Content: Shape {
    /// The source shape.
    public var shape: Content

    /// The affine transform applied to `shape`.
    public var transform: CGAffineTransform

    @inlinable
    public init(shape: Content, transform: CGAffineTransform) {
        self.shape = shape
        self.transform = transform
    }

    nonisolated public func path(in rect: CGRect) -> Path {
        shape.path(in: rect).applying(transform)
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

    public typealias AnimatableData = Content.AnimatableData

    public var animatableData: AnimatableData {
        get { shape.animatableData }
        set { shape.animatableData = newValue }
    }
}

// MARK: - Shape + Transform

@available(OpenSwiftUI_v1_0, *)
extension Shape {
    /// Applies an affine transform to this shape.
    @inlinable
    nonisolated public func transform(_ transform: CGAffineTransform) -> TransformedShape<Self> {
        TransformedShape(shape: self, transform: transform)
    }
}
