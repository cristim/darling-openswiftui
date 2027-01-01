// Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)

#if os(macOS)
import AppKit
public import OpenSwiftUICore

/// The style of a link.
@available(OpenSwiftUI_v5_0, *)
public struct LinkShapeStyle: ShapeStyle {
    public init() {}

    public typealias Resolved = Never
}

@available(OpenSwiftUI_v5_0, *)
extension LinkShapeStyle {
    public func _apply(to shape: inout _ShapeStyle_Shape) {
        Color(NSColor.linkColor)._apply(to: &shape)
    }

    public static func _apply(to type: inout _ShapeStyle_ShapeType) {
        type.result = .bool(true)
    }
}

@available(OpenSwiftUI_v5_0, *)
extension ShapeStyle where Self == LinkShapeStyle {
    @_alwaysEmitIntoClient
    public static var link: LinkShapeStyle { .init() }
}
#endif
