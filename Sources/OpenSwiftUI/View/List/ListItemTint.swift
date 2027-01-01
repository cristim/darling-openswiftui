// Copyright (C) 2026 Lubos Dolezel

public import OpenSwiftUICore

#if os(macOS)
import AppKit
#endif

/// A tint for the content of a list item.
///
/// The value is recorded on the row and applied by `List` on macOS.
@available(OpenSwiftUI_v2_0, *)
public struct ListItemTint: Sendable {
    enum Storage: Equatable, Sendable {
        case fixed(Color)
        case preferred(Color)
        case monochrome
    }

    let storage: Storage

    /// A tint that keeps the given color.
    public static func fixed(_ tint: Color) -> ListItemTint {
        ListItemTint(storage: .fixed(tint))
    }

    /// A tint that the system may replace with a color the user chose.
    public static func preferred(_ tint: Color) -> ListItemTint {
        ListItemTint(storage: .preferred(tint))
    }

    /// The standard grayscale tint.
    public static let monochrome = ListItemTint(storage: .monochrome)
}

/// The view trait that holds a list item's tint.
@available(OpenSwiftUI_v2_0, *)
public struct ListItemTintTraitKey: _ViewTraitKey {
    public static var defaultValue: ListItemTint? { nil }
}

@available(*, unavailable)
extension ListItemTintTraitKey: Sendable {}

@available(OpenSwiftUI_v2_0, *)
extension View {
    /// Sets the tint of the list item that this view is in.
    nonisolated public func listItemTint(_ tint: ListItemTint?) -> some View {
        _trait(ListItemTintTraitKey.self, tint)
    }

    /// Sets a fixed tint color for the list item that this view is in.
    nonisolated public func listItemTint(_ tint: Color?) -> some View {
        listItemTint(tint.map(ListItemTint.fixed))
    }
}

/// The color of the symbol of a label in a list row, for the automatic label style.
///
/// - Note: Evidence: black-box observation of symbols in rows on macOS 26.7.3 (tier 2).
///   Test: ListItemTintTests.
struct ListSymbolColor: Equatable, Sendable {
    var color: Color
    /// Whether it replaces a foreground style that the app sets.
    var overridesForeground: Bool
}

#if os(macOS)
@available(OpenSwiftUI_v2_0, *)
extension ListSymbolColor {
    /// `isProminent` is for a selected row of a list with the focus.
    init(itemTint: ListItemTint?, isSidebar: Bool, isProminent: Bool) {
        overridesForeground = isSidebar
        color = switch itemTint?.storage {
        case let .fixed(color) where isSidebar: color
        // On a prominent row the primary color is white.
        case _ where isSidebar || isProminent: .primary
        case let .fixed(color), let .preferred(color): color
        case .monochrome: .secondary
        case nil: Color(NSColor.controlAccentColor)
        }
    }
}
#endif

private struct ListSymbolColorKey: EnvironmentKey {
    static var defaultValue: ListSymbolColor? { nil }
}

extension EnvironmentValues {
    var listSymbolColor: ListSymbolColor? {
        get { self[ListSymbolColorKey.self] }
        set { self[ListSymbolColorKey.self] = newValue }
    }
}

/// Gives a label's symbol the color of its list row.
@available(OpenSwiftUI_v2_0, *)
struct ListSymbolColorModifier: ViewModifier {
    @Environment(\.listSymbolColor) private var symbolColor

    func body(content: Content) -> some View {
        let symbolColor = symbolColor
        content.transformEnvironment(\.foregroundStyle) { style in
            if let symbolColor, style == nil || symbolColor.overridesForeground {
                style = AnyShapeStyle(symbolColor.color)
            }
        }
    }
}
