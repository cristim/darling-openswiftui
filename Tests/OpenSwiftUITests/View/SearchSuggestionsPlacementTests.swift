//
//  SearchSuggestionsPlacementTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct SearchSuggestionsPlacementTests {
    @Test
    @available(OpenSwiftUI_v4_0, *)
    func placementEqualityAndHashing() {
        #expect(SearchSuggestionsPlacement.menu == .menu)
        #expect(SearchSuggestionsPlacement.content == .content)
        #expect(SearchSuggestionsPlacement.menu != .content)
        let set: Set<SearchSuggestionsPlacement> = [.menu, .content, .menu]
        #expect(set.count == 2)
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func placementSetAlgebraOperations() {
        var empty = SearchSuggestionsPlacement.Set()
        #expect(empty.isEmpty)
        #expect(empty.contains([]))
        #expect(!empty.contains(.menu))
        #expect(!empty.contains(.content))

        let both: SearchSuggestionsPlacement.Set = [.menu, .content]
        #expect(!both.isEmpty)
        #expect(both.contains(.menu))
        #expect(both.contains(.content))
        #expect(both.contains([.menu, .content]))
        #expect(!SearchSuggestionsPlacement.Set.menu.contains(both))
        #expect(!SearchSuggestionsPlacement.Set.content.contains(both))
        #expect(both == SearchSuggestionsPlacement.Set.menu.union(.content))
        #expect(both.intersection(.menu) == .menu)
        #expect(both.symmetricDifference(.menu) == .content)

        // Hashing across distinct sets
        let hashedSets: Set<SearchSuggestionsPlacement.Set> = [.menu, .content, both, .menu]
        #expect(hashedSets.count == 3)

        // Single-bit insert / update / remove
        let firstInsert = empty.insert(.menu)
        #expect(firstInsert.inserted)
        #expect(firstInsert.memberAfterInsert == .menu)
        let dupInsert = empty.insert(.menu)
        #expect(!dupInsert.inserted)
        let emptyInsert = empty.insert([])
        #expect(!emptyInsert.inserted)
        #expect(emptyInsert.memberAfterInsert == [])

        #expect(empty.update(with: .content) == nil)
        #expect(empty == both)
        #expect(empty.update(with: .menu) == .menu)

        #expect(empty.remove(.menu) == .menu)
        #expect(empty == .content)
        #expect(empty.remove(.menu) == nil)

        // Partial-overlap multi-bit insert / update / remove + empty inputs
        var partialInsert: SearchSuggestionsPlacement.Set = .menu
        let partialRes = partialInsert.insert(both)
        #expect(partialRes.inserted)
        #expect(partialRes.memberAfterInsert == both)
        #expect(partialInsert == both)

        var partialUpdate: SearchSuggestionsPlacement.Set = .menu
        #expect(partialUpdate.update(with: both) == .menu)
        #expect(partialUpdate == both)
        #expect(partialUpdate.update(with: []) == nil)

        var partialRemove: SearchSuggestionsPlacement.Set = .menu
        #expect(partialRemove.remove(both) == .menu)
        #expect(partialRemove.isEmpty)
        #expect(partialRemove.remove([]) == nil)

        var mutated: SearchSuggestionsPlacement.Set = .menu
        mutated.formUnion(.content)
        #expect(mutated == both)
        mutated.formIntersection(.content)
        #expect(mutated == .content)
        mutated.formSymmetricDifference(both)
        #expect(mutated == .menu)
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func visibilityModifierTransformsEnvironmentWithoutClobbering() throws {
        var env = EnvironmentValues()
        #expect(env.searchSuggestionsVisibility == SearchSuggestionsVisibility(menu: .automatic, content: .automatic))

        let hideContent = Text("Results").searchSuggestions(.hidden, for: .content)
        let mod1 = try #require(
            hideContent as? ModifiedContent<Text, _EnvironmentKeyTransformModifier<SearchSuggestionsVisibility>>
        )
        #expect(mod1.content == Text("Results"))
        mod1.modifier.transform(&env[keyPath: mod1.modifier.keyPath])
        #expect(env.searchSuggestionsVisibility.content == .hidden)
        #expect(env.searchSuggestionsVisibility.menu == .automatic)

        // Setting .menu preserves existing .content == .hidden
        let showMenu = Text("Results").searchSuggestions(.visible, for: .menu)
        let mod2 = try #require(
            showMenu as? ModifiedContent<Text, _EnvironmentKeyTransformModifier<SearchSuggestionsVisibility>>
        )
        mod2.modifier.transform(&env[keyPath: mod2.modifier.keyPath])
        #expect(env.searchSuggestionsVisibility.menu == .visible)
        #expect(env.searchSuggestionsVisibility.content == .hidden)

        // Empty placement set leaves both placements unchanged
        let noop = Text("Results").searchSuggestions(.automatic, for: [])
        let mod3 = try #require(
            noop as? ModifiedContent<Text, _EnvironmentKeyTransformModifier<SearchSuggestionsVisibility>>
        )
        mod3.modifier.transform(&env[keyPath: mod3.modifier.keyPath])
        #expect(env.searchSuggestionsVisibility.menu == .visible)
        #expect(env.searchSuggestionsVisibility.content == .hidden)
    }
}
