// Copyright (C) 2026 Lubos Dolezel

public import OpenSwiftUICore

// The styles are accepted and have no effect: the split view does not call
// makeBody, so every style looks the same.

/// A type that names a look for navigation split views.
///
/// See https://developer.apple.com/documentation/swiftui/navigationsplitviewstyle
@available(OpenSwiftUI_v4_0, *)
@preconcurrency
@MainActor
public protocol NavigationSplitViewStyle {
    /// The type of view that `makeBody` returns.
    associatedtype Body: View

    /// Builds a split view in this style. Not called by this implementation.
    @ViewBuilder
    @MainActor
    @preconcurrency
    func makeBody(configuration: Self.Configuration) -> Self.Body

    /// The type passed to `makeBody`.
    typealias Configuration = NavigationSplitViewStyleConfiguration
}

/// What `makeBody` is given. It has no contents here.
///
/// See https://developer.apple.com/documentation/swiftui/navigationsplitviewstyleconfiguration
@available(OpenSwiftUI_v4_0, *)
public struct NavigationSplitViewStyleConfiguration {}

@available(*, unavailable)
extension NavigationSplitViewStyleConfiguration: Sendable {}

/// The balanced style. It has no effect here.
///
/// See https://developer.apple.com/documentation/swiftui/balancednavigationsplitviewstyle
@available(OpenSwiftUI_v4_0, *)
@preconcurrency
@MainActor
public struct BalancedNavigationSplitViewStyle: NavigationSplitViewStyle {
    @preconcurrency
    @MainActor
    public init() {}

    @preconcurrency
    @MainActor
    public func makeBody(configuration: Configuration) -> some View {
        EmptyView()
    }
}

@available(*, unavailable)
extension BalancedNavigationSplitViewStyle: Sendable {}

/// The prominent detail style. It has no effect here.
///
/// See https://developer.apple.com/documentation/swiftui/prominentdetailnavigationsplitviewstyle
@available(OpenSwiftUI_v4_0, *)
@preconcurrency
@MainActor
public struct ProminentDetailNavigationSplitViewStyle: NavigationSplitViewStyle {
    @preconcurrency
    @MainActor
    public init() {}

    @preconcurrency
    @MainActor
    public func makeBody(configuration: Configuration) -> some View {
        EmptyView()
    }
}

@available(*, unavailable)
extension ProminentDetailNavigationSplitViewStyle: Sendable {}

@available(OpenSwiftUI_v4_0, *)
extension NavigationSplitViewStyle where Self == BalancedNavigationSplitViewStyle {
    /// The ``BalancedNavigationSplitViewStyle`` style.
    @preconcurrency
    @MainActor
    public static var balanced: BalancedNavigationSplitViewStyle {
        BalancedNavigationSplitViewStyle()
    }
}

@available(OpenSwiftUI_v4_0, *)
extension NavigationSplitViewStyle where Self == ProminentDetailNavigationSplitViewStyle {
    /// The ``ProminentDetailNavigationSplitViewStyle`` style.
    @preconcurrency
    @MainActor
    public static var prominentDetail: ProminentDetailNavigationSplitViewStyle {
        ProminentDetailNavigationSplitViewStyle()
    }
}

@available(OpenSwiftUI_v4_0, *)
extension View {
    /// Accepts a style for split views below this view. The style is ignored.
    ///
    /// See https://developer.apple.com/documentation/swiftui/view/navigationsplitviewstyle(_:)
    nonisolated public func navigationSplitViewStyle<S>(_ style: S) -> some View where S: NavigationSplitViewStyle {
        self
    }
}
