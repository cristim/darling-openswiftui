// Copyright (C) 2026 Lubos Dolezel

public import OpenSwiftUICore

/// How large the rows of a sidebar are.
@available(OpenSwiftUI_v4_0, *)
public enum SidebarRowSize: Sendable {
    case small
    case medium
    case large
}

@available(OpenSwiftUI_v4_0, *)
private struct SidebarRowSizeKey: EnvironmentKey {
    static var defaultValue: SidebarRowSize { .medium }
}

@available(OpenSwiftUI_v4_0, *)
extension EnvironmentValues {
    /// The row size of sidebars in this environment, `.medium` unless set.
    // No effect yet: sidebar lists do not size their rows by it.
    public var sidebarRowSize: SidebarRowSize {
        get { self[SidebarRowSizeKey.self] }
        set { self[SidebarRowSizeKey.self] = newValue }
    }
}
