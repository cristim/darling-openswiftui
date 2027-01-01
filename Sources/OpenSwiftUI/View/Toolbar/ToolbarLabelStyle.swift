// Copyright (C) 2026 Lubos Dolezel

public import OpenSwiftUICore

/// Which parts of its labels a window's toolbar shows.
@available(OpenSwiftUI_v6_0, *)
public struct ToolbarLabelStyle: Sendable, Equatable {
    enum Parts {
        case automatic
        case titleAndIcon
        case iconOnly
        case titleOnly
    }

    var parts: Parts

    /// What the toolbar shows without being asked.
    public static var automatic: ToolbarLabelStyle { .init(parts: .automatic) }

    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static var titleAndIcon: ToolbarLabelStyle { .init(parts: .titleAndIcon) }

    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static var iconOnly: ToolbarLabelStyle { .init(parts: .iconOnly) }

    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public static var titleOnly: ToolbarLabelStyle { .init(parts: .titleOnly) }
}

@available(OpenSwiftUI_v6_0, *)
private struct ToolbarLabelPartsKey: EnvironmentKey {
    static var defaultValue: ToolbarLabelStyle.Parts? { nil }
}

@available(OpenSwiftUI_v6_0, *)
extension EnvironmentValues {
    var toolbarLabelParts: ToolbarLabelStyle.Parts? {
        get { self[ToolbarLabelPartsKey.self] }
        set { self[ToolbarLabelPartsKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v6_0, *)
extension Scene {
    /// Shows these parts of the labels in the toolbars of this scene's windows.
    nonisolated public func windowToolbarLabelStyle(fixed: ToolbarLabelStyle) -> some Scene {
        // Not environment(_:_:): an optimized build cannot link a call of it from its own module.
        modifier(_EnvironmentKeyWritingModifier(keyPath: \.toolbarLabelParts, value: fixed.parts))
    }
}
