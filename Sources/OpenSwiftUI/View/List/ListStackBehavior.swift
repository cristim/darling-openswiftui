//
//  ListStackBehavior.swift
//  OpenSwiftUI

public import OpenSwiftUICore

// GUESS: `listHasStackBehavior()` records both a view trait (for enclosing list
// containers) and an environment flag (for child lists) until `List` layout
// selects stack-style layout behavior directly.

private struct ListHasStackBehaviorKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

package struct ListHasStackBehaviorTraitKey: _ViewTraitKey {
    package static var defaultValue: Bool { false }
}

@available(*, unavailable)
extension ListHasStackBehaviorTraitKey: Sendable {}

extension EnvironmentValues {
    package var listHasStackBehavior: Bool {
        get { self[ListHasStackBehaviorKey.self] }
        set { self[ListHasStackBehaviorKey.self] = newValue }
    }
}

extension View {
    /// Enables stack-style layout behavior for enclosing or child lists.
    @available(OpenSwiftUI_v5_0, *)
    nonisolated public func listHasStackBehavior() -> some View {
        _trait(ListHasStackBehaviorTraitKey.self, true)
            .environment(\.listHasStackBehavior, true)
    }
}
