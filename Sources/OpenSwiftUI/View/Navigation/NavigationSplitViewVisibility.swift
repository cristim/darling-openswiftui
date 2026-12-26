// Copyright (C) 2026 Lubos Dolezel

/// Which columns of a navigation split view are shown.
///
/// See https://developer.apple.com/documentation/swiftui/navigationsplitviewvisibility
@available(OpenSwiftUI_v4_0, *)
public struct NavigationSplitViewVisibility: Equatable, Codable, Sendable {
    private enum Kind: String, Codable {
        case detailOnly
        case doubleColumn
        case all
    }

    private var kind: Kind

    /// The sidebar is collapsed.
    public static var detailOnly: NavigationSplitViewVisibility {
        NavigationSplitViewVisibility(kind: .detailOnly)
    }

    /// The sidebar is shown. The split view here has two columns, so this looks
    /// like `all`.
    public static var doubleColumn: NavigationSplitViewVisibility {
        NavigationSplitViewVisibility(kind: .doubleColumn)
    }

    /// No column is collapsed.
    public static var all: NavigationSplitViewVisibility {
        NavigationSplitViewVisibility(kind: .all)
    }

    /// The same as `all`.
    public static var automatic: NavigationSplitViewVisibility {
        .all
    }

    // Spelled out: the synthesized operator has another symbol name.
    public static func == (lhs: NavigationSplitViewVisibility, rhs: NavigationSplitViewVisibility) -> Bool {
        lhs.kind == rhs.kind
    }
}
