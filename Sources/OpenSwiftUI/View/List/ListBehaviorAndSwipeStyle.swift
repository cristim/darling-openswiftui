//
//  ListBehaviorAndSwipeStyle.swift
//  OpenSwiftUI

public import OpenCoreGraphicsShims
public import OpenSwiftUICore

// MARK: - SwipeActionsStyle

/// Visual style for list row swipe action buttons.
@available(OpenSwiftUI_v3_0, *)
public struct SwipeActionsStyle: Equatable, Hashable, Sendable {
    package enum Kind: Equatable, Hashable, Sendable {
        case standard
        case rounded(radius: CGFloat)
    }

    package let kind: Kind

    private init(kind: Kind) {
        self.kind = kind
    }

    /// Standard full-height swipe action buttons.
    public static var standard: SwipeActionsStyle {
        Self(kind: .standard)
    }

    /// Rounded swipe action buttons with the given corner radius.
    public static func rounded(radius: CGFloat) -> SwipeActionsStyle {
        Self(kind: .rounded(radius: radius))
    }
}

@available(OpenSwiftUI_v3_0, *)
package struct ListStyledSwipeActionsTraitKey: _ViewTraitKey {
    package struct ActionGroup {
        package let allowsFullSwipe: Bool
        package let style: SwipeActionsStyle
        package let content: AnyView

        package init(
            allowsFullSwipe: Bool,
            style: SwipeActionsStyle,
            content: AnyView
        ) {
            self.allowsFullSwipe = allowsFullSwipe
            self.style = style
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
extension ListStyledSwipeActionsTraitKey: Sendable {}

@available(OpenSwiftUI_v3_0, *)
nonisolated package struct ListStyledSwipeActionsModifier<Actions: View>: ViewModifier {
    package let edge: HorizontalEdge
    package let allowsFullSwipe: Bool
    package let style: SwipeActionsStyle
    package let actions: Actions

    package init(
        edge: HorizontalEdge,
        allowsFullSwipe: Bool,
        style: SwipeActionsStyle,
        actions: Actions
    ) {
        self.edge = edge
        self.allowsFullSwipe = allowsFullSwipe
        self.style = style
        self.actions = actions
    }

    @MainActor
    package func body(content: Content) -> some View {
        let edge = edge
        let group = ListStyledSwipeActionsTraitKey.ActionGroup(
            allowsFullSwipe: allowsFullSwipe,
            style: style,
            content: AnyView(actions)
        )
        return content.transformTrait(ListStyledSwipeActionsTraitKey.self) { value in
            switch edge {
            case .leading:
                value.leading.append(group)
            case .trailing:
                value.trailing.append(group)
            }
        }
    }

    nonisolated package static func _viewListCount(
        inputs: _ViewListCountInputs,
        body: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        body(inputs)
    }
}

@available(*, unavailable)
extension ListStyledSwipeActionsModifier: Sendable {}

// MARK: - List Padding & Lazy Stack Behavior Storage

@available(OpenSwiftUI_v4_0, *)
package struct ListPaddingValues: Equatable, Sendable {
    package var top: CGFloat?
    package var leading: CGFloat?
    package var bottom: CGFloat?
    package var trailing: CGFloat?

    package init(
        top: CGFloat? = nil,
        leading: CGFloat? = nil,
        bottom: CGFloat? = nil,
        trailing: CGFloat? = nil
    ) {
        self.top = top
        self.leading = leading
        self.bottom = bottom
        self.trailing = trailing
    }

    package mutating func set(_ length: CGFloat, for edges: Edge.Set) {
        if edges.contains(.top) { top = length }
        if edges.contains(.leading) { leading = length }
        if edges.contains(.bottom) { bottom = length }
        if edges.contains(.trailing) { trailing = length }
    }
}

@available(OpenSwiftUI_v4_0, *)
package struct ListPaddingTraitKey: _ViewTraitKey {
    package static var defaultValue: ListPaddingValues { ListPaddingValues() }
}

@available(*, unavailable)
extension ListPaddingTraitKey: Sendable {}

@available(OpenSwiftUI_v4_0, *)
private struct ListPaddingEnvironmentKey: EnvironmentKey {
    static let defaultValue: ListPaddingValues = ListPaddingValues()
}

@available(OpenSwiftUI_v4_0, *)
private struct ListHasLazyStackBehaviorKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

@available(OpenSwiftUI_v4_0, *)
package struct ListHasLazyStackBehaviorTraitKey: _ViewTraitKey {
    package static var defaultValue: Bool { false }
}

@available(*, unavailable)
extension ListHasLazyStackBehaviorTraitKey: Sendable {}

@available(OpenSwiftUI_v4_0, *)
extension EnvironmentValues {
    package var listPaddingValues: ListPaddingValues {
        get { self[ListPaddingEnvironmentKey.self] }
        set { self[ListPaddingEnvironmentKey.self] = newValue }
    }

    package var listHasLazyStackBehavior: Bool {
        get { self[ListHasLazyStackBehaviorKey.self] }
        set { self[ListHasLazyStackBehaviorKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v4_0, *)
nonisolated package struct ListPaddingModifier: ViewModifier {
    package let edges: Edge.Set
    package let length: CGFloat

    package init(edges: Edge.Set, length: CGFloat) {
        self.edges = edges
        self.length = length
    }

    @MainActor
    package func body(content: Content) -> some View {
        let edges = edges
        let length = length
        return content
            .transformTrait(ListPaddingTraitKey.self) { value in
                value.set(length, for: edges)
            }
            .transformEnvironment(\.listPaddingValues) { value in
                value.set(length, for: edges)
            }
    }

    nonisolated package static func _viewListCount(
        inputs: _ViewListCountInputs,
        body: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        body(inputs)
    }
}

@available(*, unavailable)
extension ListPaddingModifier: Sendable {}

// MARK: - View Modifiers

@available(OpenSwiftUI_v3_0, *)
extension View {
    /// Adds styled custom swipe actions to a row in a list.
    nonisolated public func swipeActions<T>(
        edge: HorizontalEdge = .trailing,
        allowsFullSwipe: Bool = true,
        style: SwipeActionsStyle,
        @ViewBuilder content: () -> T
    ) -> some View where T: View {
        modifier(
            ListStyledSwipeActionsModifier(
                edge: edge,
                allowsFullSwipe: allowsFullSwipe,
                style: style,
                actions: content()
            )
        )
    }
}

@available(OpenSwiftUI_v4_0, *)
extension View {
    /// Sets the list padding for the specified edges.
    nonisolated public func listPadding(
        _ edges: Edge.Set = .all,
        _ length: CGFloat
    ) -> some View {
        modifier(ListPaddingModifier(edges: edges, length: length))
    }

    /// Marks a list to use lazy stack layout behavior.
    nonisolated public func listHasLazyStackBehavior() -> some View {
        _trait(ListHasLazyStackBehaviorTraitKey.self, true)
            .environment(\.listHasLazyStackBehavior, true)
    }
}
