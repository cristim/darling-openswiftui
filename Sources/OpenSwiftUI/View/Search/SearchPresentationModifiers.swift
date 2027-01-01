// Copyright (C) 2026 Lubos Dolezel

public import OpenSwiftUICore

// MARK: - SearchPresentationToolbarBehavior

/// Controls how toolbar content behaves when a search field is presented.
@available(OpenSwiftUI_v5_1, *)
public struct SearchPresentationToolbarBehavior: Sendable {
    package enum Kind: Hashable, Sendable {
        case automatic
        case avoidHidingContent
    }

    package let kind: Kind

    private init(kind: Kind) {
        self.kind = kind
    }

    /// Uses the platform default toolbar behavior during search presentation.
    public static var automatic: SearchPresentationToolbarBehavior {
        SearchPresentationToolbarBehavior(kind: .automatic)
    }

    /// Keeps toolbar content visible alongside the presented search field when possible.
    public static var avoidHidingContent: SearchPresentationToolbarBehavior {
        SearchPresentationToolbarBehavior(kind: .avoidHidingContent)
    }
}

@available(OpenSwiftUI_v5_1, *)
private struct SearchPresentationToolbarBehaviorKey: EnvironmentKey {
    static let defaultValue: SearchPresentationToolbarBehavior = .automatic
}

@available(OpenSwiftUI_v5_1, *)
extension EnvironmentValues {
    package var searchPresentationToolbarBehavior: SearchPresentationToolbarBehavior {
        get { self[SearchPresentationToolbarBehaviorKey.self] }
        set { self[SearchPresentationToolbarBehaviorKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v5_1, *)
extension View {
    /// Configures how toolbar content behaves during search presentation.
    nonisolated public func searchPresentationToolbarBehavior(
        _ behavior: SearchPresentationToolbarBehavior
    ) -> some View {
        environment(\.searchPresentationToolbarBehavior, behavior)
    }
}

// MARK: - SearchToolbarBehavior

/// Controls how a search field behaves inside a toolbar.
@available(OpenSwiftUI_v7_0, *)
public struct SearchToolbarBehavior: Sendable {
    package enum Kind: Hashable, Sendable {
        case automatic
        case minimize
        case expandsWhenPresented
    }

    package let kind: Kind

    private init(kind: Kind) {
        self.kind = kind
    }

    /// Uses the platform default search toolbar behavior.
    public static var automatic: SearchToolbarBehavior {
        SearchToolbarBehavior(kind: .automatic)
    }

    /// Minimizes the search field to a button until activated.
    public static var minimize: SearchToolbarBehavior {
        SearchToolbarBehavior(kind: .minimize)
    }

    /// Expands the search field when search is programmatically or interactively presented.
    public static var expandsWhenPresented: SearchToolbarBehavior {
        SearchToolbarBehavior(kind: .expandsWhenPresented)
    }
}

@available(OpenSwiftUI_v7_0, *)
private struct SearchToolbarBehaviorKey: EnvironmentKey {
    static let defaultValue: SearchToolbarBehavior = .automatic
}

@available(OpenSwiftUI_v7_0, *)
extension EnvironmentValues {
    package var searchToolbarBehavior: SearchToolbarBehavior {
        get { self[SearchToolbarBehaviorKey.self] }
        set { self[SearchToolbarBehaviorKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v7_0, *)
extension View {
    /// Configures how a search field behaves within a toolbar.
    nonisolated public func searchToolbarBehavior(
        _ behavior: SearchToolbarBehavior
    ) -> some View {
        environment(\.searchToolbarBehavior, behavior)
    }
}

// MARK: - Programmatically Presented Searchable Overloads

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Marks this view as searchable with programmatic presentation control.
    nonisolated public func searchable(
        text: Binding<String>,
        isPresented: Binding<Bool>,
        placement: SearchFieldPlacement = .automatic,
        prompt: Text? = nil
    ) -> some View {
        modifier(
            SearchableTextModifier(
                text: text,
                isPresented: isPresented,
                placement: placement,
                prompt: prompt
            )
        )
    }

    /// Marks this view as searchable with a string prompt and programmatic presentation control.
    @_disfavoredOverload
    nonisolated public func searchable<S>(
        text: Binding<String>,
        isPresented: Binding<Bool>,
        placement: SearchFieldPlacement = .automatic,
        prompt: S
    ) -> some View where S: StringProtocol {
        modifier(
            SearchableTextModifier(
                text: text,
                isPresented: isPresented,
                placement: placement,
                prompt: Text(prompt)
            )
        )
    }

    /// Marks this view as searchable with a localized prompt key and programmatic presentation control.
    nonisolated public func searchable(
        text: Binding<String>,
        isPresented: Binding<Bool>,
        placement: SearchFieldPlacement = .automatic,
        prompt: LocalizedStringKey
    ) -> some View {
        modifier(
            SearchableTextModifier(
                text: text,
                isPresented: isPresented,
                placement: placement,
                prompt: Text(prompt)
            )
        )
    }
}
