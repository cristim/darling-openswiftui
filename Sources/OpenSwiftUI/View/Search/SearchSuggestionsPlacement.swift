//
//  SearchSuggestionsPlacement.swift
//  OpenSwiftUI

public import OpenSwiftUICore

// GUESS: search-suggestion placement visibility is stored in `EnvironmentValues`
// until native AppKit search UI renders suggestions.

/// Ways of displaying search suggestions in a searchable view.
@available(OpenSwiftUI_v4_0, *)
public struct SearchSuggestionsPlacement: Hashable, Sendable {
    package enum Role: UInt8, Hashable, Sendable {
        case menu = 1
        case content = 2
    }

    package let role: Role

    package init(role: Role) {
        self.role = role
    }

    /// Displays search suggestions in a menu attached to the search field.
    public static var menu: SearchSuggestionsPlacement {
        SearchSuggestionsPlacement(role: .menu)
    }

    /// Displays search suggestions in the main content area of the view.
    public static var content: SearchSuggestionsPlacement {
        SearchSuggestionsPlacement(role: .content)
    }

    /// A set of search suggestion placements.
    public struct Set: SetAlgebra, Hashable, Sendable {
        package var rawValue: UInt8

        package init(rawValue: UInt8) {
            self.rawValue = rawValue
        }

        public init() {
            self.rawValue = 0
        }

        /// The menu search-suggestions placement.
        public static var menu: SearchSuggestionsPlacement.Set {
            SearchSuggestionsPlacement.Set(rawValue: Role.menu.rawValue)
        }

        /// The content search-suggestions placement.
        public static var content: SearchSuggestionsPlacement.Set {
            SearchSuggestionsPlacement.Set(rawValue: Role.content.rawValue)
        }

        public var isEmpty: Bool {
            rawValue == 0
        }

        public func contains(_ member: SearchSuggestionsPlacement.Set) -> Bool {
            (rawValue & member.rawValue) == member.rawValue
        }

        public func union(_ other: SearchSuggestionsPlacement.Set) -> SearchSuggestionsPlacement.Set {
            SearchSuggestionsPlacement.Set(rawValue: rawValue | other.rawValue)
        }

        public func intersection(_ other: SearchSuggestionsPlacement.Set) -> SearchSuggestionsPlacement.Set {
            SearchSuggestionsPlacement.Set(rawValue: rawValue & other.rawValue)
        }

        public func symmetricDifference(_ other: SearchSuggestionsPlacement.Set) -> SearchSuggestionsPlacement.Set {
            SearchSuggestionsPlacement.Set(rawValue: rawValue ^ other.rawValue)
        }

        @discardableResult
        public mutating func insert(
            _ newMember: SearchSuggestionsPlacement.Set
        ) -> (inserted: Bool, memberAfterInsert: SearchSuggestionsPlacement.Set) {
            let inserted = !contains(newMember)
            rawValue |= newMember.rawValue
            return (inserted, newMember)
        }

        @discardableResult
        public mutating func remove(
            _ member: SearchSuggestionsPlacement.Set
        ) -> SearchSuggestionsPlacement.Set? {
            let removed = rawValue & member.rawValue
            guard removed != 0 else { return nil }
            rawValue &= ~member.rawValue
            return SearchSuggestionsPlacement.Set(rawValue: removed)
        }

        @discardableResult
        public mutating func update(
            with newMember: SearchSuggestionsPlacement.Set
        ) -> SearchSuggestionsPlacement.Set? {
            let existing = rawValue & newMember.rawValue
            rawValue |= newMember.rawValue
            return existing != 0 ? SearchSuggestionsPlacement.Set(rawValue: existing) : nil
        }

        public mutating func formUnion(_ other: SearchSuggestionsPlacement.Set) {
            rawValue |= other.rawValue
        }

        public mutating func formIntersection(_ other: SearchSuggestionsPlacement.Set) {
            rawValue &= other.rawValue
        }

        public mutating func formSymmetricDifference(_ other: SearchSuggestionsPlacement.Set) {
            rawValue ^= other.rawValue
        }
    }
}

@available(OpenSwiftUI_v4_0, *)
package struct SearchSuggestionsVisibility: Equatable, Sendable {
    package var menu: Visibility
    package var content: Visibility

    package init(menu: Visibility = .automatic, content: Visibility = .automatic) {
        self.menu = menu
        self.content = content
    }

    package mutating func apply(
        _ visibility: Visibility,
        for placements: SearchSuggestionsPlacement.Set
    ) {
        if placements.contains(.menu) {
            menu = visibility
        }
        if placements.contains(.content) {
            content = visibility
        }
    }
}

@available(OpenSwiftUI_v4_0, *)
private struct SearchSuggestionsVisibilityKey: EnvironmentKey {
    static let defaultValue = SearchSuggestionsVisibility()
}

@available(OpenSwiftUI_v4_0, *)
extension EnvironmentValues {
    package var searchSuggestionsVisibility: SearchSuggestionsVisibility {
        get { self[SearchSuggestionsVisibilityKey.self] }
        set { self[SearchSuggestionsVisibilityKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v4_0, *)
extension View {
    /// Configures how search suggestions are displayed for the specified placements.
    nonisolated public func searchSuggestions(
        _ visibility: Visibility,
        for placements: SearchSuggestionsPlacement.Set
    ) -> some View {
        transformEnvironment(\.searchSuggestionsVisibility) { value in
            value.apply(visibility, for: placements)
        }
    }
}
