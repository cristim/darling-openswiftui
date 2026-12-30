// Copyright (C) 2026 Lubos Dolezel

import OpenAttributeGraphShims
public import OpenCoreGraphicsShims
@_spi(ForOpenSwiftUIOnly) public import OpenSwiftUICore

// MARK: - ListSectionSpacing

/// The amount of spacing to apply between adjacent sections in a list.
@available(OpenSwiftUI_v5_0, *)
public struct ListSectionSpacing: Sendable {
    package enum Kind: Equatable, Hashable, Sendable {
        case `default`
        case compact
        case custom(CGFloat)
    }

    package let kind: Kind

    private init(kind: Kind) {
        self.kind = kind
    }

    /// The default section spacing for the current platform and list style.
    public static var `default`: ListSectionSpacing { Self(kind: .default) }

    /// A compact amount of spacing between adjacent sections.
    public static var compact: ListSectionSpacing { Self(kind: .compact) }

    /// A custom amount of spacing between adjacent sections.
    public static func custom(_ spacing: CGFloat) -> ListSectionSpacing {
        Self(kind: .custom(spacing))
    }
}

@available(OpenSwiftUI_v5_0, *)
@usableFromInline
struct ListSectionSpacingTraitKey: _ViewTraitKey {
    @inlinable
    static var defaultValue: ListSectionSpacing? { nil }

    @usableFromInline
    typealias Value = ListSectionSpacing?
}

@available(*, unavailable)
extension ListSectionSpacingTraitKey: Sendable {}

@available(OpenSwiftUI_v5_0, *)
private struct ListSectionSpacingKey: EnvironmentKey {
    static let defaultValue: ListSectionSpacing? = nil
}

@available(OpenSwiftUI_v3_0, *)
private struct ListRowSpacingKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

extension EnvironmentValues {
    /// The preferred spacing between adjacent sections in a list.
    @available(OpenSwiftUI_v5_0, *)
    public var listSectionSpacing: ListSectionSpacing? {
        get { self[ListSectionSpacingKey.self] }
        set { self[ListSectionSpacingKey.self] = newValue }
    }

    /// The preferred vertical spacing between adjacent rows in a list.
    @available(OpenSwiftUI_v3_0, *)
    public var listRowSpacing: CGFloat? {
        get { self[ListRowSpacingKey.self] }
        set { self[ListRowSpacingKey.self] = newValue }
    }
}

extension View {
    /// Sets the spacing between adjacent sections in a list.
    @available(OpenSwiftUI_v5_0, *)
    @inlinable
    nonisolated public func listSectionSpacing(_ spacing: ListSectionSpacing) -> some View {
        _trait(ListSectionSpacingTraitKey.self, spacing)
            .environment(\.listSectionSpacing, spacing)
    }

    /// Sets a custom spacing between adjacent sections in a list.
    @available(OpenSwiftUI_v5_0, *)
    @inlinable
    nonisolated public func listSectionSpacing(_ spacing: CGFloat) -> some View {
        listSectionSpacing(.custom(spacing))
    }

    /// Sets the vertical spacing between adjacent rows in a list.
    @available(OpenSwiftUI_v3_0, *)
    @inlinable
    nonisolated public func listRowSpacing(_ spacing: CGFloat?) -> some View {
        environment(\.listRowSpacing, spacing)
    }
}

// MARK: - swipeActions

@available(OpenSwiftUI_v3_0, *)
package struct ListSwipeActionsTraitKey: _ViewTraitKey {
    package struct ActionGroup {
        package let allowsFullSwipe: Bool
        package let content: AnyView

        package init(allowsFullSwipe: Bool, content: AnyView) {
            self.allowsFullSwipe = allowsFullSwipe
            self.content = content
        }
    }

    package struct Value {
        package var leading: [ActionGroup] = []
        package var trailing: [ActionGroup] = []

        package init() {}
    }

    package static var defaultValue: Value { Value() }
}

@available(*, unavailable)
extension ListSwipeActionsTraitKey: Sendable {}

@available(OpenSwiftUI_v3_0, *)
nonisolated package struct ListSwipeActionsTraitModifier: PrimitiveViewModifier {
    package let edge: HorizontalEdge
    package let group: ListSwipeActionsTraitKey.ActionGroup

    package init(edge: HorizontalEdge, group: ListSwipeActionsTraitKey.ActionGroup) {
        self.edge = edge
        self.group = group
    }

    nonisolated package func apply(to value: inout ListSwipeActionsTraitKey.Value) {
        switch edge {
        case .leading:
            value.leading.append(group)
        case .trailing:
            value.trailing.append(group)
        }
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        body(_Graph(), inputs)
    }

    nonisolated public static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        var inputs = inputs
        let transform = TransformTrait(modifier: modifier.value, traits: OptionalAttribute(inputs.traits))
        inputs.addTraitKey(ListSwipeActionsTraitKey.self)
        inputs.traits = Attribute(transform)
        return body(_Graph(), inputs)
    }

    nonisolated public static func _viewListCount(
        inputs: _ViewListCountInputs,
        body: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        body(inputs)
    }

    private struct TransformTrait: Rule {
        @Attribute var modifier: ListSwipeActionsTraitModifier
        @OptionalAttribute var traits: ViewTraitCollection?

        var value: ViewTraitCollection {
            var traits = traits ?? ViewTraitCollection()
            var value = traits.value(for: ListSwipeActionsTraitKey.self)
            modifier.apply(to: &value)
            traits[ListSwipeActionsTraitKey.self] = value
            return traits
        }
    }
}

@available(*, unavailable)
extension ListSwipeActionsTraitModifier: Sendable {}

@available(OpenSwiftUI_v3_0, *)
nonisolated package struct ListSwipeActionsModifier<Actions>: ViewModifier where Actions: View {
    package let edge: HorizontalEdge
    package let allowsFullSwipe: Bool
    package let actions: Actions

    package init(edge: HorizontalEdge, allowsFullSwipe: Bool, actions: Actions) {
        self.edge = edge
        self.allowsFullSwipe = allowsFullSwipe
        self.actions = actions
    }

    @MainActor
    package func body(content: Content) -> some View {
        content.modifier(
            ListSwipeActionsTraitModifier(
                edge: edge,
                group: ListSwipeActionsTraitKey.ActionGroup(
                    allowsFullSwipe: allowsFullSwipe,
                    content: AnyView(actions)
                )
            )
        )
    }
}

@available(*, unavailable)
extension ListSwipeActionsModifier: Sendable {}

@available(OpenSwiftUI_v3_0, *)
extension View {
    /// Adds custom swipe actions to a row in a list.
    ///
    /// Chained modifiers run outer-to-inner when building the view list, so outer
    /// calls appear before inner calls in the edge's trait group array.
    nonisolated public func swipeActions<T>(
        edge: HorizontalEdge = .trailing,
        allowsFullSwipe: Bool = true,
        @ViewBuilder content: () -> T
    ) -> some View where T: View {
        modifier(
            ListSwipeActionsModifier(
                edge: edge,
                allowsFullSwipe: allowsFullSwipe,
                actions: content()
            )
        )
    }
}

// MARK: - GroupedListStyle

#if os(macOS)
/// A list style that groups sections visually.
@available(OpenSwiftUI_v1_0, *)
public struct GroupedListStyle: ListStyle, Sendable {
    public init() {}
}

@available(OpenSwiftUI_v1_0, *)
extension ListStyle where Self == GroupedListStyle {
    /// A list style that groups sections visually.
    public static var grouped: GroupedListStyle { GroupedListStyle() }
}
#endif
