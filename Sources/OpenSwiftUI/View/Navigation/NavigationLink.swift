// Copyright (C) 2026 Lubos Dolezel

public import OpenSwiftUICore

/// A view that controls a navigation presentation.
///
/// A link made with a destination view presents that view when it is activated; a link made with a value
/// presents the destination a `navigationDestination(for:destination:)` modifier registered for the value's
/// type. A link whose view hierarchy has no navigation container presents nothing, and only runs the
/// activation the container installed in the environment, if there is one.
@available(OpenSwiftUI_v1_0, *)
public struct NavigationLink<Label, Destination>: View where Label: View, Destination: View {
    enum Target {
        case destination(Destination)
        case value(AnyHashable?)
    }

    private let target: Target
    private let label: Label

    @Environment(\.navigationLinkActivation) private var activation
    @Environment(\.isEnabled) private var isEnabled

    /// Creates a navigation link that presents the destination view.
    public init(destination: Destination, @ViewBuilder label: () -> Label) {
        target = .destination(destination)
        self.label = label()
    }

    /// Creates a navigation link that presents the destination view, which is made when the link is activated.
    @_alwaysEmitIntoClient
    public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {
        self.init(destination: destination(), label: label)
    }

    @MainActor
    public var body: some View {
        label.onTapGesture {
            guard isEnabled else { return }
            switch target {
            case let .destination(view): activation?(.view(AnyView(view)))
            case let .value(value): activation?(.value(value))
            }
        }
    }
}

@available(*, unavailable)
extension NavigationLink: Sendable {}

@available(OpenSwiftUI_v4_0, *)
extension NavigationLink where Destination == Never {
    /// Creates a navigation link that presents the view corresponding to a value.
    public init<P>(value: P?, @ViewBuilder label: () -> Label) where P: Hashable {
        target = .value(value.map { AnyHashable($0) })
        self.label = label()
    }

    /// Creates a navigation link that presents the view corresponding to a value, with a text label made from a string.
    public init<S, P>(_ title: S, value: P?) where Label == Text, S: StringProtocol, P: Hashable {
        self.init(value: value) { Text(title) }
    }
}

@available(OpenSwiftUI_v1_0, *)
extension NavigationLink where Label == Text {
    /// Creates a navigation link that presents a destination view, with a text label made from a localized string key.
    public init(_ titleKey: LocalizedStringKey, destination: Destination) {
        self.init(destination: destination) { Text(titleKey) }
    }

    /// Creates a navigation link that presents a destination view, with a text label made from a string.
    public init<S>(_ title: S, destination: Destination) where S: StringProtocol {
        self.init(destination: destination) { Text(title) }
    }
}

@available(OpenSwiftUI_v4_0, *)
extension NavigationLink where Label == Text, Destination == Never {
    /// Creates a navigation link that presents the view corresponding to a value, with a text label made from a localized string key.
    public init<P>(_ titleKey: LocalizedStringKey, value: P?) where P: Hashable {
        self.init(value: value) { Text(titleKey) }
    }
}

/// What a navigation link asks its navigation container to present.
enum NavigationLinkRequest {
    case view(AnyView)
    case value(AnyHashable?)
}

private struct NavigationLinkActivationKey: EnvironmentKey {
    static var defaultValue: ((NavigationLinkRequest) -> Void)? { nil }
}

extension EnvironmentValues {
    /// Set by a navigation container to receive the activation of the links inside it.
    var navigationLinkActivation: ((NavigationLinkRequest) -> Void)? {
        get { self[NavigationLinkActivationKey.self] }
        set { self[NavigationLinkActivationKey.self] = newValue }
    }
}
