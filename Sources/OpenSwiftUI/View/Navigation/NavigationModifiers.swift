// Copyright (C) 2026 Lubos Dolezel

@_spi(Private)
public import OpenSwiftUICore

// MARK: - navigationTitle

@available(OpenSwiftUI_v2_0, *)
extension View {
    /// Configures the view's title for purposes of navigation, using a localized string.
    nonisolated public func navigationTitle(_ titleKey: LocalizedStringKey) -> some View {
        navigationTitle(Text(titleKey))
    }

    /// Configures the view's title for purposes of navigation, using a string.
    nonisolated public func navigationTitle<S>(_ title: S) -> some View where S: StringProtocol {
        navigationTitle(Text(title))
    }

    /// Configures the view's title for purposes of navigation, using a text view.
    @available(OpenSwiftUI_v3_0, *)
    nonisolated public func navigationTitle(_ title: Text) -> some View {
        preference(key: NavigationTitleKey.self, value: NavigationTitleStorage(title: title))
    }
}

// MARK: - navigationSubtitle

@available(iOS 26.0, macCatalyst 14.0, macOS 11.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    /// The second line under the window's title, from a plain string.
    @_disfavoredOverload
    nonisolated public func navigationSubtitle<S>(_ subtitle: S) -> some View where S: StringProtocol {
        preference(key: NavigationSubtitleKey.self, value: Text(subtitle))
    }

    /// The second line under the window's title, from a text view.
    nonisolated public func navigationSubtitle(_ subtitle: Text) -> some View {
        preference(key: NavigationSubtitleKey.self, value: subtitle)
    }
}

// MARK: - navigationDestination

/// A destination a `navigationDestination(for:destination:)` modifier registered for one data type.
struct NavigationDestinationRegistration: Equatable {
    let dataType: ObjectIdentifier
    let makeView: @MainActor (AnyHashable) -> AnyView?

    // Equality keys on `dataType` only to avoid re-firing `onPreferenceChange` every render.
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.dataType == rhs.dataType
    }
}

/// The destinations registered by the views of a hierarchy, innermost first.
struct NavigationDestinationsKey: HostPreferenceKey {
    static var defaultValue: [NavigationDestinationRegistration] { [] }

    static func reduce(value: inout [NavigationDestinationRegistration], nextValue: () -> [NavigationDestinationRegistration]) {
        value.append(contentsOf: nextValue())
    }
}

@available(OpenSwiftUI_v4_0, *)
extension View {
    /// Associates a destination view with a presented data type for use within a navigation stack.
    ///
    /// - Parameters:
    ///   - data: The type of data that this destination matches.
    ///   - destination: A view builder that defines a view to display when the stack's navigation state
    ///     contains a value of type `data`.
    nonisolated public func navigationDestination<D, C>(
        for data: D.Type,
        @ViewBuilder destination: @escaping (D) -> C
    ) -> some View where D: Hashable, C: View {
        let registration = NavigationDestinationRegistration(dataType: ObjectIdentifier(data)) { value in
            (value.base as? D).map { AnyView(destination($0)) }
        }
        return transformPreference(NavigationDestinationsKey.self) { registrations in
            registrations.append(registration)
        }
    }

    /// Associates a destination view with a binding that can be used to push
    /// the view onto a navigation stack.
    ///
    /// Note: currently overlays the destination inline on the modified view while `isPresented` is `true`.
    nonisolated public func navigationDestination<V>(
        isPresented: Binding<Bool>,
        @ViewBuilder destination: () -> V
    ) -> some View where V: View {
        modifier(NavigationBooleanDestinationModifier(isPresented: isPresented, destination: destination()))
    }
}

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Associates a destination view with a bound value for use within a navigation stack.
    ///
    /// Note: currently overlays the destination inline on the modified view while `item` is non-`nil`.
    nonisolated public func navigationDestination<D, C>(
        item: Binding<D?>,
        @ViewBuilder destination: @escaping (D) -> C
    ) -> some View where D: Hashable, C: View {
        modifier(NavigationItemDestinationModifier(item: item, destination: destination))
    }
}

@available(OpenSwiftUI_v4_0, *)
nonisolated struct NavigationBooleanDestinationModifier<Destination: View>: ViewModifier {
    let isPresented: Binding<Bool>
    let destination: Destination

    @MainActor
    func body(content: Content) -> some View {
        ZStack {
            content
            if isPresented.wrappedValue {
                destination
            }
        }
    }
}

@available(OpenSwiftUI_v5_0, *)
nonisolated struct NavigationItemDestinationModifier<Item: Hashable, Destination: View>: ViewModifier {
    let item: Binding<Item?>
    let destination: (Item) -> Destination

    @MainActor
    func body(content: Content) -> some View {
        ZStack {
            content
            if let value = item.wrappedValue {
                destination(value)
            }
        }
    }
}
