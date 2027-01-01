//
//  NavigationTransition.swift
//  OpenSwiftUI

public import OpenSwiftUICore

// MARK: - NavigationTransition

/// A type that represents a navigation transition between views.
@available(OpenSwiftUI_v6_0, *)
public protocol NavigationTransition {}

/// The default navigation transition for the current context.
@available(OpenSwiftUI_v6_0, *)
public struct AutomaticNavigationTransition: NavigationTransition {
    internal init() {}
}

@available(*, unavailable)
extension AutomaticNavigationTransition: Sendable {}

/// A navigation transition that zooms from a matched transition source view.
@available(OpenSwiftUI_v6_0, *)
public struct ZoomNavigationTransition: NavigationTransition {
    internal let sourceID: AnyHashable
    internal let namespace: Namespace.ID

    internal init(sourceID: AnyHashable, namespace: Namespace.ID) {
        self.sourceID = sourceID
        self.namespace = namespace
    }
}

@available(*, unavailable)
extension ZoomNavigationTransition: Sendable {}

@available(OpenSwiftUI_v6_0, *)
extension NavigationTransition where Self == AutomaticNavigationTransition {
    /// The default navigation transition.
    public static var automatic: AutomaticNavigationTransition {
        AutomaticNavigationTransition()
    }
}

@available(OpenSwiftUI_v6_0, *)
extension NavigationTransition where Self == ZoomNavigationTransition {
    /// A navigation transition that zooms the appearing view from a source view
    /// identified by `sourceID` in `namespace`.
    public static func zoom(
        sourceID: some Hashable,
        in namespace: Namespace.ID
    ) -> ZoomNavigationTransition {
        ZoomNavigationTransition(sourceID: AnyHashable(sourceID), namespace: namespace)
    }
}

// MARK: - MatchedTransitionSourceConfiguration

/// A configuration describing the appearance of a matched transition source.
@available(OpenSwiftUI_v6_0, *)
public protocol MatchedTransitionSourceConfiguration {}

/// The default, unmodified matched transition source configuration.
@available(OpenSwiftUI_v6_0, *)
public struct EmptyMatchedTransitionSourceConfiguration: MatchedTransitionSourceConfiguration {
    internal init() {}
}

@available(*, unavailable)
extension EmptyMatchedTransitionSourceConfiguration: Sendable {}

@available(OpenSwiftUI_v6_0, *)
internal struct MatchedTransitionSourceStorage: MatchedTransitionSourceConfiguration {
    var backgroundColor: Color?
    var clipShape: RoundedRectangle?
}

@available(OpenSwiftUI_v6_0, *)
internal func resolveMatchedTransitionSourceStorage(
    _ configuration: some MatchedTransitionSourceConfiguration
) -> MatchedTransitionSourceStorage {
    (configuration as? MatchedTransitionSourceStorage) ?? MatchedTransitionSourceStorage()
}

@available(OpenSwiftUI_v6_0, *)
extension MatchedTransitionSourceConfiguration {
    /// Applies a background color to the matched transition source.
    public func background(_ color: Color) -> some MatchedTransitionSourceConfiguration {
        var storage = resolveMatchedTransitionSourceStorage(self)
        storage.backgroundColor = color
        return storage
    }

    /// Applies a rounded-rectangle clip shape to the matched transition source.
    public func clipShape(_ shape: RoundedRectangle) -> some MatchedTransitionSourceConfiguration {
        var storage = resolveMatchedTransitionSourceStorage(self)
        storage.clipShape = shape
        return storage
    }
}

// MARK: - View Traits & Modifiers

@available(OpenSwiftUI_v6_0, *)
internal struct NavigationTransitionTraitKey: _ViewTraitKey {
    static var defaultValue: (any NavigationTransition)? { nil }
}

@available(OpenSwiftUI_v6_0, *)
internal struct MatchedTransitionSourceRecord {
    var id: AnyHashable
    var namespace: Namespace.ID
    var storage: MatchedTransitionSourceStorage
}

@available(OpenSwiftUI_v6_0, *)
internal struct MatchedTransitionSourceTraitKey: _ViewTraitKey {
    static var defaultValue: MatchedTransitionSourceRecord? { nil }
}

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Sets the navigation transition style for this view.
    nonisolated public func navigationTransition(
        _ style: some NavigationTransition
    ) -> some View {
        _trait(NavigationTransitionTraitKey.self, style)
    }

    /// Identifies this view as the source of a navigation transition with custom configuration.
    nonisolated public func matchedTransitionSource<ID, Configuration>(
        id: ID,
        in namespace: Namespace.ID,
        configuration: (EmptyMatchedTransitionSourceConfiguration) -> Configuration
    ) -> some View where ID: Hashable, Configuration: MatchedTransitionSourceConfiguration {
        let storage = resolveMatchedTransitionSourceStorage(
            configuration(EmptyMatchedTransitionSourceConfiguration())
        )
        return _trait(
            MatchedTransitionSourceTraitKey.self,
            MatchedTransitionSourceRecord(
                id: AnyHashable(id),
                namespace: namespace,
                storage: storage
            )
        )
    }

    /// Identifies this view as the source of a navigation transition.
    nonisolated public func matchedTransitionSource(
        id: some Hashable,
        in namespace: Namespace.ID
    ) -> some View {
        matchedTransitionSource(id: id, in: namespace) { $0 }
    }
}
