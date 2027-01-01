//
//  ConcentricRectangle.swift
//  OpenSwiftUI

public import Foundation
public import OpenSwiftUICore

// MARK: - Edge.Corner & Edge.Corner.Style

@available(OpenSwiftUI_v7_0, *)
extension Edge {
    /// A corner of a rectangular shape.
    public enum Corner: Sendable, Hashable, CaseIterable {
        case topLeading
        case topTrailing
        case bottomLeading
        case bottomTrailing

        /// A style describing how a corner of a rectangular shape is rounded.
        public struct Style: Sendable, Hashable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
            package enum Storage: Sendable, Hashable {
                case fixed(CGFloat)
                case concentric(minimum: CGFloat?)
            }

            package let storage: Storage

            package init(storage: Storage) {
                self.storage = storage
            }

            /// A rounded corner style with a fixed radius.
            public static func fixed(_ radius: CGFloat) -> Edge.Corner.Style {
                Style(storage: .fixed(radius))
            }

            /// A rounded corner style that stays concentric with its container.
            public static var concentric: Edge.Corner.Style {
                .concentric(minimum: nil)
            }

            /// A concentric rounded corner style with an optional minimum radius.
            public static func concentric(minimum: Edge.Corner.Style?) -> Edge.Corner.Style {
                Style(storage: .concentric(minimum: minimum?.resolvedRadius))
            }

            /// Creates a fixed corner style from an integer literal radius.
            public init(integerLiteral value: Int) {
                self.storage = .fixed(CGFloat(value))
            }

            /// Creates a fixed corner style from a floating-point literal radius.
            public init(floatLiteral value: Double) {
                self.storage = .fixed(CGFloat(value))
            }

            package var resolvedRadius: CGFloat {
                let raw: CGFloat
                switch storage {
                case .fixed(let radius):
                    raw = radius
                case .concentric(let minimum):
                    raw = minimum ?? 0
                }
                guard !raw.isNaN, raw > 0 else {
                    return 0
                }
                return raw
            }
        }
    }
}

// MARK: - ConcentricRectangle

/// A rectangular shape whose corners can be fixed, square, or concentric with
/// an enclosing container shape.
@available(OpenSwiftUI_v7_0, *)
public struct ConcentricRectangle: Shape, Sendable, Equatable {
    package var topLeadingCorner: Edge.Corner.Style
    package var topTrailingCorner: Edge.Corner.Style
    package var bottomLeadingCorner: Edge.Corner.Style
    package var bottomTrailingCorner: Edge.Corner.Style
    package var isUniform: Bool

    /// Creates a concentric rectangle applying the same corner style to all
    /// four corners.
    public init(corners: Edge.Corner.Style = .concentric, isUniform: Bool = false) {
        self.topLeadingCorner = corners
        self.topTrailingCorner = corners
        self.bottomLeadingCorner = corners
        self.bottomTrailingCorner = corners
        self.isUniform = isUniform
    }

    /// Creates a concentric rectangle with individually configured corners.
    @_disfavoredOverload
    public init(
        topLeadingCorner: Edge.Corner.Style? = nil,
        topTrailingCorner: Edge.Corner.Style? = nil,
        bottomLeadingCorner: Edge.Corner.Style? = nil,
        bottomTrailingCorner: Edge.Corner.Style? = nil,
        isUniform: Bool = false
    ) {
        self.topLeadingCorner = topLeadingCorner ?? .fixed(0)
        self.topTrailingCorner = topTrailingCorner ?? .fixed(0)
        self.bottomLeadingCorner = bottomLeadingCorner ?? .fixed(0)
        self.bottomTrailingCorner = bottomTrailingCorner ?? .fixed(0)
        self.isUniform = isUniform
    }

    /// Creates a concentric rectangle with uniform top and bottom corner styles.
    @_disfavoredOverload
    public init(
        uniformTopCorners: Edge.Corner.Style? = nil,
        uniformBottomCorners: Edge.Corner.Style? = nil
    ) {
        let top = uniformTopCorners ?? .fixed(0)
        let bottom = uniformBottomCorners ?? .fixed(0)
        self.topLeadingCorner = top
        self.topTrailingCorner = top
        self.bottomLeadingCorner = bottom
        self.bottomTrailingCorner = bottom
        self.isUniform = true
    }

    /// Creates a concentric rectangle with uniform leading and trailing corner styles.
    @_disfavoredOverload
    public init(
        uniformLeadingCorners: Edge.Corner.Style? = nil,
        uniformTrailingCorners: Edge.Corner.Style? = nil
    ) {
        let leading = uniformLeadingCorners ?? .fixed(0)
        let trailing = uniformTrailingCorners ?? .fixed(0)
        self.topLeadingCorner = leading
        self.bottomLeadingCorner = leading
        self.topTrailingCorner = trailing
        self.bottomTrailingCorner = trailing
        self.isUniform = true
    }

    package func resolvedCornerRadii(insetBy amount: CGFloat = 0) -> RectangleCornerRadii {
        func adjust(_ radius: CGFloat) -> CGFloat {
            guard !radius.isNaN else { return 0 }
            let adjusted = radius - amount
            guard !adjusted.isNaN, adjusted > 0 else { return 0 }
            return adjusted
        }
        return RectangleCornerRadii(
            topLeading: adjust(topLeadingCorner.resolvedRadius),
            bottomLeading: adjust(bottomLeadingCorner.resolvedRadius),
            bottomTrailing: adjust(bottomTrailingCorner.resolvedRadius),
            topTrailing: adjust(topTrailingCorner.resolvedRadius)
        )
    }

    package func makePath(in rect: CGRect, insetBy amount: CGFloat = 0) -> Path {
        let target = amount == 0 ? rect : rect.insetBy(dx: amount, dy: amount)
        guard !target.isNull else {
            return Path()
        }
        let radii = resolvedCornerRadii(insetBy: amount)
        if radii.topLeading == radii.bottomLeading,
           radii.topLeading == radii.bottomTrailing,
           radii.topLeading == radii.topTrailing {
            return Path(roundedRect: target, cornerRadius: radii.topLeading, style: .continuous)
        }
        return Path(roundedRect: target, cornerRadii: radii, style: .continuous)
    }

    nonisolated public func path(in rect: CGRect) -> Path {
        makePath(in: rect)
    }
}

// MARK: - ConcentricRectangle + InsettableShape & RoundedRectangularShape

@available(OpenSwiftUI_v7_0, *)
extension ConcentricRectangle: InsettableShape {
    nonisolated public func inset(by amount: CGFloat) -> some InsettableShape {
        _Inset(base: self, amount: amount)
    }

    private struct _Inset: InsettableShape {
        var base: ConcentricRectangle
        var amount: CGFloat

        nonisolated func path(in rect: CGRect) -> Path {
            base.makePath(in: rect, insetBy: amount)
        }

        var animatableData: CGFloat {
            get { amount }
            set { amount = newValue }
        }

        nonisolated func inset(by amount: CGFloat) -> Self {
            var copy = self
            copy.amount += amount
            return copy
        }
    }
}

@available(OpenSwiftUI_v7_0, *)
extension ConcentricRectangle: RoundedRectangularShape {
    nonisolated public func corners(in size: CGSize?) -> Corners? {
        Corners.square
    }
}

// MARK: - Shape + ConcentricRectangle

@available(OpenSwiftUI_v7_0, *)
extension Shape where Self == ConcentricRectangle {
    /// A concentric rectangular shape with the given corner style.
    @_alwaysEmitIntoClient
    public static func rect(
        corners: Edge.Corner.Style,
        isUniform: Bool = false
    ) -> Self {
        .init(corners: corners, isUniform: isUniform)
    }

    /// A concentric rectangular shape with individually configured corners.
    @_disfavoredOverload
    @_alwaysEmitIntoClient
    public static func rect(
        topLeadingCorner: Edge.Corner.Style? = nil,
        topTrailingCorner: Edge.Corner.Style? = nil,
        bottomLeadingCorner: Edge.Corner.Style? = nil,
        bottomTrailingCorner: Edge.Corner.Style? = nil,
        isUniform: Bool = false
    ) -> Self {
        .init(
            topLeadingCorner: topLeadingCorner,
            topTrailingCorner: topTrailingCorner,
            bottomLeadingCorner: bottomLeadingCorner,
            bottomTrailingCorner: bottomTrailingCorner,
            isUniform: isUniform
        )
    }
}
