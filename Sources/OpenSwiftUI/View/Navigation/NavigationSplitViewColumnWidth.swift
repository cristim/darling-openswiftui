// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
public import Foundation
public import OpenSwiftUICore

struct SplitColumnWidth: Equatable {
    var min: CGFloat?
    var ideal: CGFloat
    var max: CGFloat?
}

/// The width the content of a split view column asks for. The first view to ask wins.
struct SplitColumnWidthKey: PreferenceKey {
    static var defaultValue: SplitColumnWidth? { nil }

    static func reduce(value: inout SplitColumnWidth?, nextValue: () -> SplitColumnWidth?) {
        value = value ?? nextValue()
    }
}

@available(OpenSwiftUI_v4_0, *)
extension View {
    /// Fixes the width of the split view column that holds this view.
    ///
    /// See https://developer.apple.com/documentation/swiftui/view/navigationsplitviewcolumnwidth(_:)
    nonisolated public func navigationSplitViewColumnWidth(_ width: CGFloat) -> some View {
        preference(key: SplitColumnWidthKey.self, value: SplitColumnWidth(min: width, ideal: width, max: width))
    }

    /// Limits the width of the split view column that holds this view. `ideal` is
    /// used only for the sidebar.
    ///
    /// See https://developer.apple.com/documentation/swiftui/view/navigationsplitviewcolumnwidth(min:ideal:max:)
    nonisolated public func navigationSplitViewColumnWidth(
        min: CGFloat? = nil,
        ideal: CGFloat,
        max: CGFloat? = nil
    ) -> some View {
        preference(key: SplitColumnWidthKey.self, value: SplitColumnWidth(min: min, ideal: ideal, max: max))
    }
}
#endif
