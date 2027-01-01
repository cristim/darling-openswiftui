//
//  TabViewStyle.swift
//  OpenSwiftUI

public import OpenSwiftUICore

// MARK: - TabViewStyle

/// A specification for the appearance and interaction of a tab view.
@available(OpenSwiftUI_v2_0, *)
public protocol TabViewStyle {}

// MARK: - DefaultTabViewStyle

/// The default tab view style.
@available(OpenSwiftUI_v2_0, *)
public struct DefaultTabViewStyle: TabViewStyle {
    /// Creates a default tab view style.
    public init() {}
}

@available(*, unavailable)
extension DefaultTabViewStyle: Sendable {}

@available(OpenSwiftUI_v2_0, *)
extension TabViewStyle where Self == DefaultTabViewStyle {
    /// The default tab view style.
    public static var automatic: DefaultTabViewStyle {
        DefaultTabViewStyle()
    }
}

// MARK: - PageTabViewStyle

/// A tab view style that implements a paged scrolling tab view.
@available(OpenSwiftUI_v2_0, *)
public struct PageTabViewStyle: TabViewStyle {
    /// A style for displaying the page index view.
    public struct IndexDisplayMode: Sendable {
        internal enum Storage: Equatable, Sendable {
            case automatic
            case always
            case never
        }

        internal let storage: Storage

        /// Displays an index view when there are more than one page.
        public static let automatic = IndexDisplayMode(storage: .automatic)

        /// Always display an index view regardless of page count.
        @available(watchOS, unavailable)
        public static let always = IndexDisplayMode(storage: .always)

        /// Never display an index view.
        @available(watchOS, unavailable)
        public static let never = IndexDisplayMode(storage: .never)
    }

    internal let indexDisplayMode: IndexDisplayMode

    /// Creates a new page tab view style with an index display mode.
    public init(indexDisplayMode: PageTabViewStyle.IndexDisplayMode = .automatic) {
        self.indexDisplayMode = indexDisplayMode
    }
}

@available(*, unavailable)
extension PageTabViewStyle: Sendable {}

@available(OpenSwiftUI_v2_0, *)
extension TabViewStyle where Self == PageTabViewStyle {
    /// A tab view style that implements a paged scrolling tab view.
    public static var page: PageTabViewStyle {
        PageTabViewStyle()
    }

    /// A tab view style that implements a paged scrolling tab view with an index display mode.
    public static func page(
        indexDisplayMode: PageTabViewStyle.IndexDisplayMode
    ) -> PageTabViewStyle {
        PageTabViewStyle(indexDisplayMode: indexDisplayMode)
    }
}

// MARK: - TabBarOnlyTabViewStyle

/// A tab view style that displays content using a tab bar only.
@available(OpenSwiftUI_v6_0, *)
@available(watchOS, unavailable)
public struct TabBarOnlyTabViewStyle: TabViewStyle {
    /// Creates a tab-bar-only tab view style.
    public init() {}
}

@available(*, unavailable)
extension TabBarOnlyTabViewStyle: Sendable {}

@available(OpenSwiftUI_v6_0, *)
@available(watchOS, unavailable)
extension TabViewStyle where Self == TabBarOnlyTabViewStyle {
    /// A tab view style that displays content using a tab bar only.
    public static var tabBarOnly: TabBarOnlyTabViewStyle {
        TabBarOnlyTabViewStyle()
    }
}

// MARK: - Environment & View Modifier

@available(OpenSwiftUI_v2_0, *)
private struct TabViewStyleKey: EnvironmentKey {
    static var defaultValue: any TabViewStyle { DefaultTabViewStyle() }
}

@available(OpenSwiftUI_v2_0, *)
extension EnvironmentValues {
    internal var tabViewStyle: any TabViewStyle {
        get { self[TabViewStyleKey.self] }
        set { self[TabViewStyleKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v2_0, *)
extension View {
    /// Sets the style for the tab view within the current environment.
    nonisolated public func tabViewStyle<S>(_ style: S) -> some View where S: TabViewStyle {
        environment(\.tabViewStyle, style)
    }
}
