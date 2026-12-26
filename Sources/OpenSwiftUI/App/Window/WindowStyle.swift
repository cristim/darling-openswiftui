//
//  WindowStyle.swift
//  OpenSwiftUI
//
//  Status: WIP

import OpenSwiftUICore

// MARK: - WindowStyle

/// A type that names a look for windows.
///
/// See https://developer.apple.com/documentation/swiftui/windowstyle
@available(OpenSwiftUI_v2_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public protocol WindowStyle {
    associatedtype _Body: View
}

/// Hides the window title and makes the titlebar transparent, with the content
/// extending under it.
///
/// See https://developer.apple.com/documentation/swiftui/hiddentitlebarwindowstyle
@available(OpenSwiftUI_v2_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct HiddenTitleBarWindowStyle: WindowStyle {
    public typealias _Body = Never

    public init() {}
}

@available(*, unavailable)
extension HiddenTitleBarWindowStyle: Sendable {}

@available(OpenSwiftUI_v2_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension WindowStyle where Self == HiddenTitleBarWindowStyle {
    /// The ``HiddenTitleBarWindowStyle`` style.
    ///
    /// See https://developer.apple.com/documentation/swiftui/windowstyle/hiddentitlebar
    @_alwaysEmitIntoClient
    public static var hiddenTitleBar: HiddenTitleBarWindowStyle {
        .init()
    }
}

// MARK: - Scene + windowStyle

@available(OpenSwiftUI_v2_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension Scene {
    /// Chooses the ``WindowStyle`` of this scene's windows.
    ///
    /// See https://developer.apple.com/documentation/swiftui/scene/windowstyle(_:)
    nonisolated public func windowStyle<S>(_ style: S) -> some Scene where S: WindowStyle {
        #if os(visionOS)
        let hidesTitleBar = false
        #else
        let hidesTitleBar = style is HiddenTitleBarWindowStyle
        #endif
        return modifier(WindowDefaultsPropertyModifier(property: .hidesTitleBar(hidesTitleBar)))
    }
}

// MARK: - WindowToolbarStyle

/// A type that names a look for window toolbars.
///
/// See https://developer.apple.com/documentation/swiftui/windowtoolbarstyle
@available(OpenSwiftUI_v2_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public protocol WindowToolbarStyle {
    associatedtype _Body: View
}

/// A window toolbar style in which the title and the toolbar share one row.
///
/// Darling's AppKit stores the style but does not lay the toolbar out by it, so
/// the only visible effect is that of `showsTitle`.
@available(OpenSwiftUI_v2_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct UnifiedWindowToolbarStyle: WindowToolbarStyle {
    public typealias _Body = Never

    var showsTitle: Bool

    public init() {
        showsTitle = true
    }

    /// Creates a unified window toolbar style.
    ///
    /// - Parameter showsTitle: Whether the window shows its title.
    public init(showsTitle: Bool) {
        self.showsTitle = showsTitle
    }
}

@available(*, unavailable)
extension UnifiedWindowToolbarStyle: Sendable {}

@available(OpenSwiftUI_v2_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension WindowToolbarStyle where Self == UnifiedWindowToolbarStyle {
    /// A window toolbar style in which the title and the toolbar share one row.
    @_alwaysEmitIntoClient
    public static var unified: UnifiedWindowToolbarStyle {
        .init()
    }

    /// A unified window toolbar style that shows or hides the window's title.
    @_alwaysEmitIntoClient
    public static func unified(showsTitle: Bool) -> UnifiedWindowToolbarStyle {
        .init(showsTitle: showsTitle)
    }
}

// MARK: - Scene + windowToolbarStyle

@available(OpenSwiftUI_v2_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension Scene {
    /// Chooses the ``WindowToolbarStyle`` of this scene's windows.
    ///
    /// See https://developer.apple.com/documentation/swiftui/scene/windowtoolbarstyle(_:)
    nonisolated public func windowToolbarStyle<S>(_ style: S) -> some Scene where S: WindowToolbarStyle {
        modifier(WindowDefaultsPropertyModifier(
            property: .unifiedToolbarShowsTitle((style as? UnifiedWindowToolbarStyle)?.showsTitle)
        ))
    }
}
