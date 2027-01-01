//
//  ListSectionModifiers.swift
//  OpenSwiftUI

public import OpenCoreGraphicsShims
public import OpenSwiftUICore

// MARK: - Trait Keys

@available(OpenSwiftUI_v4_0, *)
internal struct ListSectionSeparatorTraitKey: _ViewTraitKey {
    struct Value: Equatable {
        var top: Visibility = .automatic
        var bottom: Visibility = .automatic
    }

    static var defaultValue: Value { Value() }
}

@available(OpenSwiftUI_v4_0, *)
internal struct ListRowSeparatorTintTraitKey: _ViewTraitKey {
    struct Value: Equatable {
        var top: Color?
        var bottom: Color?
    }

    static var defaultValue: Value { Value() }
}

@available(OpenSwiftUI_v7_0, *)
internal struct ListEdgeLengthValues: Equatable {
    var top: CGFloat?
    var leading: CGFloat?
    var bottom: CGFloat?
    var trailing: CGFloat?

    mutating func set(_ length: CGFloat?, for edges: Edge.Set) {
        if edges.contains(.top) { top = length }
        if edges.contains(.leading) { leading = length }
        if edges.contains(.bottom) { bottom = length }
        if edges.contains(.trailing) { trailing = length }
    }
}

@available(OpenSwiftUI_v7_0, *)
internal struct ListSectionMarginsTraitKey: _ViewTraitKey {
    static var defaultValue: ListEdgeLengthValues { ListEdgeLengthValues() }
}

@available(OpenSwiftUI_v7_0, *)
internal struct ListRowEdgeInsetsTraitKey: _ViewTraitKey {
    static var defaultValue: ListEdgeLengthValues { ListEdgeLengthValues() }
}

// MARK: - View Modifiers

@available(OpenSwiftUI_v4_0, *)
extension View {
    /// Sets the visibility of the separators at the given edges of this list section.
    nonisolated public func listSectionSeparator(
        _ visibility: Visibility,
        edges: VerticalEdge.Set = .all
    ) -> some View {
        transformTrait(ListSectionSeparatorTraitKey.self) { value in
            if edges.contains(.top) { value.top = visibility }
            if edges.contains(.bottom) { value.bottom = visibility }
        }
    }

    /// Sets the tint color of the separators at the given edges of this list row.
    nonisolated public func listRowSeparatorTint(
        _ color: Color?,
        edges: VerticalEdge.Set = .all
    ) -> some View {
        transformTrait(ListRowSeparatorTintTraitKey.self) { value in
            if edges.contains(.top) { value.top = color }
            if edges.contains(.bottom) { value.bottom = color }
        }
    }
}

@available(OpenSwiftUI_v7_0, *)
extension View {
    /// Sets the margins for the given edges of this list section.
    nonisolated public func listSectionMargins(
        _ edges: Edge.Set = .all,
        _ length: CGFloat?
    ) -> some View {
        transformTrait(ListSectionMarginsTraitKey.self) { value in
            value.set(length, for: edges)
        }
    }

    /// Sets the insets for the given edges of this list row.
    @_disfavoredOverload
    nonisolated public func listRowInsets(
        _ edges: Edge.Set = .all,
        _ length: CGFloat?
    ) -> some View {
        transformTrait(ListRowEdgeInsetsTraitKey.self) { value in
            value.set(length, for: edges)
        }
    }
}
