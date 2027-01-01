// Copyright (C) 2026 Lubos Dolezel

@_spi(Private)
public import OpenSwiftUICore

// MARK: - ToolbarPlacement

/// A placement for a bar managed by SwiftUI, used to configure bar visibility
/// and background appearance.
@available(OpenSwiftUI_v4_0, *)
public struct ToolbarPlacement: Hashable, Sendable {
    package enum Role: Hashable, Sendable {
        case automatic
        case windowToolbar
        case navigationBar
        case bottomBar
        case tabBar
    }

    package var role: Role

    package init(role: Role) {
        self.role = role
    }

    public static var automatic: ToolbarPlacement { Self(role: .automatic) }
    public static var windowToolbar: ToolbarPlacement { Self(role: .windowToolbar) }
    public static var navigationBar: ToolbarPlacement { Self(role: .navigationBar) }
    public static var bottomBar: ToolbarPlacement { Self(role: .bottomBar) }
    public static var tabBar: ToolbarPlacement { Self(role: .tabBar) }
}

// MARK: - ToolbarRole

/// A role that defines the behavior and appearance of a toolbar.
@available(OpenSwiftUI_v4_0, *)
public struct ToolbarRole: Hashable, Sendable {
    package enum Role: Hashable, Sendable {
        case automatic
        case navigationStack
        case browser
        case editor
    }

    package var role: Role

    package init(role: Role) {
        self.role = role
    }

    public static var automatic: ToolbarRole { Self(role: .automatic) }
    public static var navigationStack: ToolbarRole { Self(role: .navigationStack) }
    public static var browser: ToolbarRole { Self(role: .browser) }
    public static var editor: ToolbarRole { Self(role: .editor) }
}

// MARK: - ToolbarDefaultItemKind

/// Kinds of system-provided default toolbar items that can be removed.
@available(OpenSwiftUI_v5_0, *)
public struct ToolbarDefaultItemKind: Hashable, Sendable {
    package enum Kind: Hashable, Sendable {
        case sidebarToggle
        case title
        case search
    }

    package var kind: Kind

    package init(kind: Kind) {
        self.kind = kind
    }

    public static var sidebarToggle: ToolbarDefaultItemKind { Self(kind: .sidebarToggle) }
    public static var title: ToolbarDefaultItemKind { Self(kind: .title) }
    public static var search: ToolbarDefaultItemKind { Self(kind: .search) }
}

// MARK: - Preference Storage

@available(OpenSwiftUI_v4_0, *)
package struct ToolbarBarAppearance: Equatable, Sendable {
    package var visibility: Visibility?
    package var backgroundVisibility: Visibility?
    package var backgroundStyle: AnyShapeStyle.Storage?

    package init(
        visibility: Visibility? = nil,
        backgroundVisibility: Visibility? = nil,
        backgroundStyle: AnyShapeStyle.Storage? = nil
    ) {
        self.visibility = visibility
        self.backgroundVisibility = backgroundVisibility
        self.backgroundStyle = backgroundStyle
    }

    package mutating func merge(_ fallback: ToolbarBarAppearance) {
        visibility = visibility ?? fallback.visibility
        backgroundVisibility = backgroundVisibility ?? fallback.backgroundVisibility
        backgroundStyle = backgroundStyle ?? fallback.backgroundStyle
    }
}

@available(OpenSwiftUI_v4_0, *)
package struct ToolbarBarAppearancePreferenceKey: HostPreferenceKey {
    package static var defaultValue: [ToolbarPlacement: ToolbarBarAppearance] { [:] }

    package static func reduce(
        value: inout [ToolbarPlacement: ToolbarBarAppearance],
        nextValue: () -> [ToolbarPlacement: ToolbarBarAppearance]
    ) {
        for (placement, next) in nextValue() {
            if var existing = value[placement] {
                existing.merge(next)
                value[placement] = existing
            } else {
                value[placement] = next
            }
        }
    }
}

@available(OpenSwiftUI_v4_0, *)
package struct ToolbarRolePreferenceKey: HostPreferenceKey {
    package static var defaultValue: ToolbarRole? { nil }

    package static func reduce(value: inout ToolbarRole?, nextValue: () -> ToolbarRole?) {
        value = value ?? nextValue()
    }
}

@available(OpenSwiftUI_v5_0, *)
package struct ToolbarRemovedDefaultItemsKey: HostPreferenceKey {
    package static var defaultValue: Set<ToolbarDefaultItemKind> { [] }

    package static func reduce(
        value: inout Set<ToolbarDefaultItemKind>,
        nextValue: () -> Set<ToolbarDefaultItemKind>
    ) {
        value.formUnion(nextValue())
    }
}

// GUESS: the visibility, background and placement of a bar are only stored: the bars stay as they are, and items may
// show in the window toolbar.
// MARK: - View Modifiers

@available(OpenSwiftUI_v4_0, *)
extension View {
    private nonisolated func toolbarBarAppearance(
        _ appearance: ToolbarBarAppearance,
        for bars: [ToolbarPlacement]
    ) -> some View {
        let targets = bars.isEmpty ? [.automatic] : bars
        var update: [ToolbarPlacement: ToolbarBarAppearance] = [:]
        for bar in targets {
            update[bar] = appearance
        }
        return transformPreference(ToolbarBarAppearancePreferenceKey.self) { value in
            ToolbarBarAppearancePreferenceKey.reduce(value: &value) { update }
        }
    }

    /// Specifies the visibility of the bars managed by SwiftUI.
    nonisolated public func toolbar(
        _ visibility: Visibility,
        for bars: ToolbarPlacement...
    ) -> some View {
        toolbarBarAppearance(ToolbarBarAppearance(visibility: visibility), for: bars)
    }

    /// Specifies the visibility of the bars managed by SwiftUI.
    @available(OpenSwiftUI_v6_0, *)
    nonisolated public func toolbarVisibility(
        _ visibility: Visibility,
        for bars: ToolbarPlacement...
    ) -> some View {
        toolbarBarAppearance(ToolbarBarAppearance(visibility: visibility), for: bars)
    }

    /// Specifies the preferred visibility of backgrounds on a bar.
    nonisolated public func toolbarBackground(
        _ visibility: Visibility,
        for bars: ToolbarPlacement...
    ) -> some View {
        toolbarBarAppearance(ToolbarBarAppearance(backgroundVisibility: visibility), for: bars)
    }

    /// Specifies the preferred visibility of backgrounds on a bar.
    @available(OpenSwiftUI_v6_0, *)
    nonisolated public func toolbarBackgroundVisibility(
        _ visibility: Visibility,
        for bars: ToolbarPlacement...
    ) -> some View {
        toolbarBarAppearance(ToolbarBarAppearance(backgroundVisibility: visibility), for: bars)
    }

    /// Specifies the preferred shape style of the background of a bar.
    nonisolated public func toolbarBackground<S>(
        _ style: S,
        for bars: ToolbarPlacement...
    ) -> some View where S: ShapeStyle {
        let appearance = ToolbarBarAppearance(backgroundStyle: AnyShapeStyle(style).storage)
        return toolbarBarAppearance(appearance, for: bars)
    }

    /// Configures the semantic role for the content populating the toolbar.
    nonisolated public func toolbarRole(_ role: ToolbarRole) -> some View {
        transformPreference(ToolbarRolePreferenceKey.self) { value in
            ToolbarRolePreferenceKey.reduce(value: &value) { role }
        }
    }

    /// Removes a system-provided default item from the toolbar. Passing `nil`
    /// leaves default items unchanged.
    @available(OpenSwiftUI_v5_0, *)
    nonisolated public func toolbar(
        removing defaultItemKind: ToolbarDefaultItemKind?
    ) -> some View {
        transformPreference(ToolbarRemovedDefaultItemsKey.self) { value in
            if let defaultItemKind {
                value.insert(defaultItemKind)
            }
        }
    }
}
