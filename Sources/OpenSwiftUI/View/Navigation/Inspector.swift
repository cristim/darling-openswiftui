// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
public import Foundation
public import OpenSwiftUICore

/// The width the content of an inspector asks for. The first view to ask wins.
struct InspectorColumnWidthKey: PreferenceKey {
    static var defaultValue: SplitColumnWidth? { nil }

    static func reduce(value: inout SplitColumnWidth?, nextValue: () -> SplitColumnWidth?) {
        value = value ?? nextValue()
    }
}

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Shows a view in a column on the trailing side of this view while `isPresented` is true.
    nonisolated public func inspector<V>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: () -> V
    ) -> some View where V: View {
        AppKitInspector(content: self, inspector: content(), isPresented: isPresented)
    }

    /// The width limits of the inspector column that holds this view, and the width it starts at.
    nonisolated public func inspectorColumnWidth(
        min: CGFloat? = nil,
        ideal: CGFloat,
        max: CGFloat? = nil
    ) -> some View {
        preference(key: InspectorColumnWidthKey.self, value: SplitColumnWidth(min: min, ideal: ideal, max: max))
    }
}
#endif
