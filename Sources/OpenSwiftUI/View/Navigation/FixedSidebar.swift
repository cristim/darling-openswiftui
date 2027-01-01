// Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)

#if os(macOS)
public import OpenSwiftUICore

// What `fixedSidebar(_:)` does on macOS is not documented. Here a fixed sidebar is one the user cannot
// collapse by dragging the divider. The modifier may sit on the split view (environment) or inside its
// sidebar (preference).
struct FixedSidebarKey: PreferenceKey {
    static var defaultValue: Bool { false }

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

private struct SidebarIsFixedKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    var isSidebarFixed: Bool {
        get { self[SidebarIsFixedKey.self] }
        set { self[SidebarIsFixedKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Keeps the sidebar of a navigation split view from being collapsed with its divider.
    public nonisolated func fixedSidebar(_ fixed: Bool) -> some View {
        environment(\.isSidebarFixed, fixed)
            .preference(key: FixedSidebarKey.self, value: fixed)
    }
}
#endif
