// Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)

#if os(macOS)
public import OpenSwiftUICore

/// Whether a row of a list or table can be selected.
@available(OpenSwiftUI_v5_0, *)
@usableFromInline
struct IsSelectionEnabledTraitKey: _ViewTraitKey {
    @usableFromInline
    static let defaultValue: Bool = true
}

@available(*, unavailable)
extension IsSelectionEnabledTraitKey: Sendable {}

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Keeps the row that holds this view from being selected.
    @_alwaysEmitIntoClient
    nonisolated public func selectionDisabled(_ isDisabled: Bool = true) -> some View {
        _trait(IsSelectionEnabledTraitKey.self, !isDisabled)
    }
}
#endif
