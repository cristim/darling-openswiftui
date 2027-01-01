//
//  NavigationBarModifiers.swift
//  OpenSwiftUI

@_spi(Private)
public import OpenSwiftUICore

// MARK: - Preference Keys

@available(OpenSwiftUI_v1_0, *)
internal struct NavigationBarBackButtonHiddenKey: HostPreferenceKey {
    static var defaultValue: Bool? { nil }

    static func reduce(value: inout Bool?, nextValue: () -> Bool?) {
        value = value ?? nextValue()
    }
}

@available(OpenSwiftUI_v1_0, *)
internal struct NavigationBarHiddenKey: HostPreferenceKey {
    static var defaultValue: Bool? { nil }

    static func reduce(value: inout Bool?, nextValue: () -> Bool?) {
        value = value ?? nextValue()
    }
}

@available(OpenSwiftUI_v1_0, *)
internal struct NavigationBarItemsStorage {
    var makeLeading: (@MainActor () -> AnyView)?
    var makeTrailing: (@MainActor () -> AnyView)?
}

@available(OpenSwiftUI_v1_0, *)
internal struct NavigationBarItemsKey: HostPreferenceKey {
    static var defaultValue: NavigationBarItemsStorage? { nil }

    static func reduce(
        value: inout NavigationBarItemsStorage?,
        nextValue: () -> NavigationBarItemsStorage?
    ) {
        if let existing = value, existing.makeLeading != nil && existing.makeTrailing != nil {
            return
        }
        guard let next = nextValue() else { return }
        if var existing = value {
            existing.makeLeading = existing.makeLeading ?? next.makeLeading
            existing.makeTrailing = existing.makeTrailing ?? next.makeTrailing
            value = existing
        } else {
            value = next
        }
    }
}

// MARK: - View Modifiers

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Hides the navigation bar back button for this view.
    nonisolated public func navigationBarBackButtonHidden(
        _ hidesBackButton: Bool = true
    ) -> some View {
        preference(key: NavigationBarBackButtonHiddenKey.self, value: hidesBackButton)
    }

    /// Hides the navigation bar for this view.
    nonisolated public func navigationBarHidden(
        _ hidden: Bool
    ) -> some View {
        preference(key: NavigationBarHiddenKey.self, value: hidden)
    }

    /// Sets the navigation bar title for this view using a text view.
    nonisolated public func navigationBarTitle(
        _ title: Text
    ) -> some View {
        preference(key: NavigationTitleKey.self, value: NavigationTitleStorage(title: title))
    }

    /// Sets the navigation bar title for this view using a localized string key.
    nonisolated public func navigationBarTitle(
        _ titleKey: LocalizedStringKey
    ) -> some View {
        navigationBarTitle(Text(titleKey))
    }

    /// Sets the navigation bar title for this view using a string.
    @_disfavoredOverload
    nonisolated public func navigationBarTitle<S>(
        _ title: S
    ) -> some View where S: StringProtocol {
        navigationBarTitle(Text(title))
    }

    /// Sets the leading navigation bar item for this view.
    nonisolated public func navigationBarItems<L>(
        leading: L
    ) -> some View where L: View {
        preference(
            key: NavigationBarItemsKey.self,
            value: NavigationBarItemsStorage(
                makeLeading: { AnyView(leading) },
                makeTrailing: nil
            )
        )
    }

    /// Sets the trailing navigation bar item for this view.
    nonisolated public func navigationBarItems<T>(
        trailing: T
    ) -> some View where T: View {
        preference(
            key: NavigationBarItemsKey.self,
            value: NavigationBarItemsStorage(
                makeLeading: nil,
                makeTrailing: { AnyView(trailing) }
            )
        )
    }

    /// Sets the leading and trailing navigation bar items for this view.
    nonisolated public func navigationBarItems<L, T>(
        leading: L,
        trailing: T
    ) -> some View where L: View, T: View {
        preference(
            key: NavigationBarItemsKey.self,
            value: NavigationBarItemsStorage(
                makeLeading: { AnyView(leading) },
                makeTrailing: { AnyView(trailing) }
            )
        )
    }
}
