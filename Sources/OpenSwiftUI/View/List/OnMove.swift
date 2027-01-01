//
//  OnMove.swift
//  OpenSwiftUI
//
//  Status: Partial (trait keys and modifiers; list drag-reorder UI not wired)

public import Foundation
public import OpenSwiftUICore
#if canImport(UniformTypeIdentifiers)
public import UniformTypeIdentifiers
#endif

@available(OpenSwiftUI_v1_0, *)
@usableFromInline
struct OnMoveTraitKey: _ViewTraitKey {
    @inlinable
    static var defaultValue: ((IndexSet, Int) -> Void)? { nil }

    @usableFromInline
    typealias Value = ((IndexSet, Int) -> Void)?
}

@available(*, unavailable)
extension OnMoveTraitKey: Sendable {}

@available(OpenSwiftUI_v1_0, *)
extension DynamicViewContent {
    /// Sets the move action for the dynamic view.
    @inlinable
    nonisolated public func onMove(
        perform action: ((IndexSet, Int) -> Void)?
    ) -> some DynamicViewContent {
        modifier(_TraitWritingModifier<OnMoveTraitKey>(value: action))
    }
}

@available(OpenSwiftUI_v1_0, *)
@usableFromInline
struct IsMoveDisabledTraitKey: _ViewTraitKey {
    @inlinable
    static var defaultValue: Bool { false }

    @usableFromInline
    typealias Value = Bool
}

@available(*, unavailable)
extension IsMoveDisabledTraitKey: Sendable {}

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Disables moving this view within its dynamic content.
    @inlinable
    nonisolated public func moveDisabled(_ isDisabled: Bool) -> some View {
        _trait(IsMoveDisabledTraitKey.self, isDisabled)
    }
}

#if canImport(UniformTypeIdentifiers)
@available(OpenSwiftUI_v2_0, *)
struct OnInsertTraitKey: _ViewTraitKey {
    static var defaultValue: ([UTType], (Int, [NSItemProvider]) -> Void)? { nil }
    typealias Value = ([UTType], (Int, [NSItemProvider]) -> Void)?
}

@available(*, unavailable)
extension OnInsertTraitKey: Sendable {}

@available(OpenSwiftUI_v2_0, *)
extension DynamicViewContent {
    /// Sets the insert action for the dynamic view.
    nonisolated public func onInsert(
        of supportedContentTypes: [UTType],
        perform action: @escaping (Int, [NSItemProvider]) -> Void
    ) -> some DynamicViewContent {
        modifier(_TraitWritingModifier<OnInsertTraitKey>(value: (supportedContentTypes, action)))
    }
}
#endif
