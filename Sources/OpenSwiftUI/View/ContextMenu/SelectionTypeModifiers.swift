//
//  SelectionTypeModifiers.swift
//  OpenSwiftUI

public import OpenSwiftUICore

// MARK: - View + contextMenu(forSelectionType:menu:primaryAction:)

@available(OpenSwiftUI_v4_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension View {
    /// Gives a container with a selection a context menu that depends on which
    /// items were clicked: `menu` gets the whole selection when a selected row was
    /// clicked, only the clicked item when another row was, and an empty set for a
    /// click on empty space. In this implementation the container is ``List``.
    ///
    /// - Parameters:
    ///   - itemType: The type of the items; it has to be the selection type of the
    ///     container.
    ///   - menu: Builds the menu for a set of items.
    ///   - primaryAction: The action to run on a set of items that is activated.
    ///
    /// See https://developer.apple.com/documentation/swiftui/view/contextmenu(forselectiontype:menu:primaryaction:)
    nonisolated public func contextMenu<I, M>(
        forSelectionType itemType: I.Type = I.self,
        @ViewBuilder menu: @escaping (Set<I>) -> M,
        primaryAction: ((Set<I>) -> Void)? = nil
    ) -> some View where I: Hashable, M: View {
        #if os(macOS)
        transformEnvironment(\.selectionContextMenus) { menus in
            menus[ObjectIdentifier(I.self)] = SelectionContextMenu<I>(
                menu: { AnyView(menu($0)) }, primaryAction: primaryAction
            )
        }
        #else
        self
        #endif
    }
}

#if os(macOS)
// MARK: - SelectionContextMenu

/// What a container that selects values of type `I` shows and runs.
struct SelectionContextMenu<I: Hashable> {
    let menu: (Set<I>) -> AnyView
    let primaryAction: ((Set<I>) -> Void)?
}

// Keyed by selection type, so that a modifier closer to the container replaces
// only the one for the same type.
private struct SelectionContextMenusKey: EnvironmentKey {
    static var defaultValue: [ObjectIdentifier: Any] { [:] }
}

extension EnvironmentValues {
    var selectionContextMenus: [ObjectIdentifier: Any] {
        get { self[SelectionContextMenusKey.self] }
        set { self[SelectionContextMenusKey.self] = newValue }
    }
}

/// The values a menu or primary action is given: the selection for a selected
/// row, the row alone for another one, nothing for empty space.
func contextMenuItems<I: Hashable>(clicked: I?, selection: ListSelection<I>) -> Set<I> {
    guard let clicked else { return [] }
    let selected = selection.values
    return selected.contains(clicked) ? selected : [clicked]
}
#endif
