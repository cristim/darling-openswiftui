//
//  ListStackBehaviorTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@Suite(.tags(.aigc))
struct ListStackBehaviorTests {
    @Test
    func defaultEnvironmentAndTraitValuesAreFalse() {
        var env = EnvironmentValues()
        #expect(env.listHasStackBehavior == false)
        #expect(ListHasStackBehaviorTraitKey.defaultValue == false)

        env.listHasStackBehavior = true
        #expect(env.listHasStackBehavior == true)
        env.listHasStackBehavior = false
        #expect(env.listHasStackBehavior == false)
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func modifierSetsTraitAndEnvironmentWithoutLosingContent() throws {
        var env = EnvironmentValues()
        let modified = Text("Row").listHasStackBehavior()
        let outer = try #require(
            modified as? ModifiedContent<
                ModifiedContent<Text, _TraitWritingModifier<ListHasStackBehaviorTraitKey>>,
                _EnvironmentKeyWritingModifier<Bool>
            >
        )
        #expect(outer.content.content == Text("Row"))
        #expect(outer.content.modifier.value == true)
        #expect(outer.modifier.value == true)
        env[keyPath: outer.modifier.keyPath] = outer.modifier.value
        #expect(env.listHasStackBehavior == true)
    }
}
