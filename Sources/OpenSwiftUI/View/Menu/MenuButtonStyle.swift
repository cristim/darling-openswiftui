//
//  MenuButtonStyle.swift
//  OpenSwiftUI

#if os(macOS)
public import OpenSwiftUICore

/// Chooses how menu buttons look and are operated.
@available(OpenSwiftUI_v1_0, *)
@available(macOS, deprecated: 100000.0, message: "Use `MenuStyle` instead.")
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public protocol MenuButtonStyle {}

/// The style in effect when a view sets none.
///
/// Stored in the environment; deprecated `MenuButton` renders through `Menu` using its active menu style.
@available(OpenSwiftUI_v1_0, *)
@available(macOS, deprecated: 100000.0, message: "Use `DefaultMenuStyle` instead.")
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct DefaultMenuButtonStyle: MenuButtonStyle {
    public init() {}
}

@available(*, unavailable)
extension DefaultMenuButtonStyle: Sendable {}

/// Shows a button that pulls a menu down.
///
/// Stored in the environment; deprecated `MenuButton` renders through `Menu` using its active menu style.
@available(OpenSwiftUI_v1_0, *)
@available(macOS, deprecated: 100000.0, message: "Use `MenuStyle` instead.")
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct PullDownMenuButtonStyle: MenuButtonStyle {
    public init() {}
}

@available(*, unavailable)
extension PullDownMenuButtonStyle: Sendable {}

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
// GUESS: how a menu button looks with each of these styles.
private struct MenuButtonStyleKey: EnvironmentKey {
    static var defaultValue: any MenuButtonStyle { DefaultMenuButtonStyle() }
}

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension EnvironmentValues {
    var menuButtonStyle: any MenuButtonStyle {
        get { self[MenuButtonStyleKey.self] }
        set { self[MenuButtonStyleKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v1_0, *)
@available(macOS, deprecated: 100000.0, message: "Use `menuStyle(_:)` instead.")
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    /// Uses `style` for this view and the menu buttons inside it.
    nonisolated public func menuButtonStyle<S: MenuButtonStyle>(_ style: S) -> some View {
        environment(\.menuButtonStyle, style)
    }
}
#endif
