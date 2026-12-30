// Copyright (C) 2026 Lubos Dolezel

@_spi(Private)
public import OpenSwiftUICore

// MARK: - AccessibilityIgnoresInvertColors

@available(OpenSwiftUI_v2_0, *)
private struct AccessibilityIgnoresInvertColorsKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

@available(OpenSwiftUI_v2_0, *)
extension EnvironmentValues {
    package var accessibilityIgnoresInvertColors: Bool {
        get { self[AccessibilityIgnoresInvertColorsKey.self] }
        set { self[AccessibilityIgnoresInvertColorsKey.self] = newValue }
    }
}

/// A view modifier that configures whether a view ignores the system invert-colors setting.
@available(OpenSwiftUI_v2_0, *)
@frozen
nonisolated public struct _AccessibilityIgnoresInvertColorsViewModifier: ViewModifier, Equatable, Sendable {
    public var active: Bool

    @inlinable
    public init(active: Bool) {
        self.active = active
    }

    @MainActor
    public func body(content: Content) -> some View {
        content.environment(\.accessibilityIgnoresInvertColors, active)
    }
}

@available(OpenSwiftUI_v2_0, *)
extension View {
    /// Sets whether this view ignores the system invert-colors accessibility filter.
    @inlinable
    nonisolated public func accessibilityIgnoresInvertColors(_ active: Bool = true) -> some View {
        modifier(_AccessibilityIgnoresInvertColorsViewModifier(active: active))
    }
}

// MARK: - Accessibility Content Preference Modifiers

@available(OpenSwiftUI_v3_0, *)
package struct AccessibilityContentEntry {
    package enum Kind: Equatable, Sendable {
        case label
        case actions
        case children
    }

    package let kind: Kind
    package let content: AnyView
}

@available(OpenSwiftUI_v3_0, *)
package struct AccessibilityContentPreferenceKey: HostPreferenceKey {
    package static var defaultValue: [AccessibilityContentEntry] { [] }

    package static func reduce(
        value: inout [AccessibilityContentEntry],
        nextValue: () -> [AccessibilityContentEntry]
    ) {
        value.append(contentsOf: nextValue())
    }
}

@available(OpenSwiftUI_v3_0, *)
nonisolated package struct AccessibilityContentViewModifier<Attached>: ViewModifier where Attached: View {
    package let kind: AccessibilityContentEntry.Kind
    package let attached: Attached

    package init(kind: AccessibilityContentEntry.Kind, attached: Attached) {
        self.kind = kind
        self.attached = attached
    }

    @MainActor
    package func body(content: Content) -> some View {
        content.transformPreference(AccessibilityContentPreferenceKey.self) { entries in
            entries.append(AccessibilityContentEntry(kind: kind, content: AnyView(attached)))
        }
    }
}

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Adds a custom accessibility label view to this view, receiving a placeholder
    /// representing the view's default accessibility label content.
    @MainActor
    @preconcurrency
    public func accessibilityLabel<V>(
        @ViewBuilder content: (PlaceholderContentView<Self>) -> V
    ) -> some View where V: View {
        modifier(
            AccessibilityContentViewModifier(
                kind: .label,
                attached: content(PlaceholderContentView())
            )
        )
    }
}

@available(OpenSwiftUI_v4_0, *)
extension View {
    /// Adds multiple accessibility actions to the view using a view builder.
    nonisolated public func accessibilityActions<Content>(
        @ViewBuilder _ content: () -> Content
    ) -> some View where Content: View {
        modifier(
            AccessibilityContentViewModifier(
                kind: .actions,
                attached: content()
            )
        )
    }
}

@available(OpenSwiftUI_v3_0, *)
extension View {
    /// Replaces the existing accessibility children of this view with the provided views.
    nonisolated public func accessibilityChildren<V>(
        @ViewBuilder children: () -> V
    ) -> some View where V: View {
        modifier(
            AccessibilityContentViewModifier(
                kind: .children,
                attached: children()
            )
        )
    }
}

// MARK: - AccessibilityLabeledPairRole & Linked Groups

/// The role of an accessibility element in a paired label-content relationship.
@available(OpenSwiftUI_v2_0, *)
@frozen
public enum AccessibilityLabeledPairRole: Equatable, Hashable, Sendable {
    case label
    case content
}

@available(OpenSwiftUI_v2_0, *)
package struct AccessibilityRelationEntry: Equatable {
    package enum Kind: Equatable, Sendable {
        case labeledPair(AccessibilityLabeledPairRole)
        case linkedGroup
    }

    package let kind: Kind
    package let id: AnyHashable
    package let namespace: Namespace.ID
}

@available(OpenSwiftUI_v2_0, *)
package struct AccessibilityRelationPreferenceKey: HostPreferenceKey {
    package static var defaultValue: [AccessibilityRelationEntry] { [] }

    package static func reduce(
        value: inout [AccessibilityRelationEntry],
        nextValue: () -> [AccessibilityRelationEntry]
    ) {
        value.append(contentsOf: nextValue())
    }
}

@available(OpenSwiftUI_v2_0, *)
nonisolated package struct AccessibilityRelationModifier: ViewModifier {
    package let entry: AccessibilityRelationEntry

    package init(entry: AccessibilityRelationEntry) {
        self.entry = entry
    }

    @MainActor
    package func body(content: Content) -> some View {
        content.transformPreference(AccessibilityRelationPreferenceKey.self) { entries in
            entries.append(entry)
        }
    }
}

@available(OpenSwiftUI_v2_0, *)
extension View {
    /// Pairs an accessibility element representing a label with the element for the matching content.
    nonisolated public func accessibilityLabeledPair<ID>(
        role: AccessibilityLabeledPairRole,
        id: ID,
        in namespace: Namespace.ID
    ) -> some View where ID: Hashable {
        modifier(
            AccessibilityRelationModifier(
                entry: AccessibilityRelationEntry(
                    kind: .labeledPair(role),
                    id: AnyHashable(id),
                    namespace: namespace
                )
            )
        )
    }

    /// Links multiple accessibility elements so the user can navigate between them as a group.
    nonisolated public func accessibilityLinkedGroup<ID>(
        id: ID,
        in namespace: Namespace.ID
    ) -> some View where ID: Hashable {
        modifier(
            AccessibilityRelationModifier(
                entry: AccessibilityRelationEntry(
                    kind: .linkedGroup,
                    id: AnyHashable(id),
                    namespace: namespace
                )
            )
        )
    }
}
