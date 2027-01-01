//
//  ListBehaviorAndSwipeStyleTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@Suite(.tags(.aigc))
struct ListBehaviorAndSwipeStyleTests {
    @Test
    @available(OpenSwiftUI_v3_0, *)
    func swipeActionsStyleEqualityAndHashable() {
        let std = SwipeActionsStyle.standard
        let rounded0 = SwipeActionsStyle.rounded(radius: 0)
        let rounded8 = SwipeActionsStyle.rounded(radius: 8)
        let rounded12 = SwipeActionsStyle.rounded(radius: 12)
        #expect(std == .standard)
        #expect(std != rounded0)
        #expect(std != rounded8)
        #expect(rounded8 == .rounded(radius: 8))
        #expect(rounded8 != rounded12)
        let styles: Set<SwipeActionsStyle> = [std, rounded0, rounded8, .rounded(radius: 8), rounded12]
        #expect(styles.count == 4)
    }

    @Test
    @MainActor
    @available(OpenSwiftUI_v3_0, *)
    func styledSwipeActionsMutatesTraitOnSpecifiedEdge() throws {
        var trait = ListStyledSwipeActionsTraitKey.defaultValue
        #expect(trait.leading.isEmpty)
        #expect(trait.trailing.isEmpty)

        // Default arguments: edge = .trailing, allowsFullSwipe = true
        let defaultTrailing = Text("Row").swipeActions(style: .standard) {
            Text("Flag")
        }
        let defaultMod = try #require(
            defaultTrailing as? ModifiedContent<Text, ListStyledSwipeActionsModifier<Text>>
        )
        let defaultBody = defaultMod.modifier.body(content: .init())
        let defaultTraitMod = try #require(
            defaultBody as? ModifiedContent<
                _ViewModifier_Content<ListStyledSwipeActionsModifier<Text>>,
                TraitTransformerModifier<ListStyledSwipeActionsTraitKey>
            >
        )
        defaultTraitMod.modifier.transform(&trait)
        #expect(trait.trailing.count == 1)
        #expect(trait.leading.isEmpty)
        #expect(trait.trailing[0].allowsFullSwipe == true)
        #expect(trait.trailing[0].style == .standard)

        // Explicit trailing, allowsFullSwipe = false, rounded style (chains onto trailing)
        let roundedTrailing = Text("Row").swipeActions(
            edge: .trailing,
            allowsFullSwipe: false,
            style: .rounded(radius: 10)
        ) {
            Text("Delete")
        }
        let roundedMod = try #require(
            roundedTrailing as? ModifiedContent<Text, ListStyledSwipeActionsModifier<Text>>
        )
        let roundedBody = roundedMod.modifier.body(content: .init())
        let roundedTraitMod = try #require(
            roundedBody as? ModifiedContent<
                _ViewModifier_Content<ListStyledSwipeActionsModifier<Text>>,
                TraitTransformerModifier<ListStyledSwipeActionsTraitKey>
            >
        )
        roundedTraitMod.modifier.transform(&trait)
        #expect(trait.trailing.count == 2)
        #expect(trait.trailing[1].allowsFullSwipe == false)
        #expect(trait.trailing[1].style == .rounded(radius: 10))

        // Leading edge
        let leading = Text("Row").swipeActions(
            edge: .leading,
            allowsFullSwipe: true,
            style: .rounded(radius: 6)
        ) {
            Text("Pin")
        }
        let leadingMod = try #require(
            leading as? ModifiedContent<Text, ListStyledSwipeActionsModifier<Text>>
        )
        let leadingBody = leadingMod.modifier.body(content: .init())
        let leadingTraitMod = try #require(
            leadingBody as? ModifiedContent<
                _ViewModifier_Content<ListStyledSwipeActionsModifier<Text>>,
                TraitTransformerModifier<ListStyledSwipeActionsTraitKey>
            >
        )
        leadingTraitMod.modifier.transform(&trait)
        #expect(trait.leading.count == 1)
        #expect(trait.leading[0].allowsFullSwipe == true)
        #expect(trait.leading[0].style == .rounded(radius: 6))
        #expect(trait.trailing.count == 2)
    }

    @Test
    @MainActor
    @available(OpenSwiftUI_v4_0, *)
    func listPaddingMutatesTraitAndEnvironmentForSpecifiedEdgesOnly() throws {
        var trait = ListPaddingTraitKey.defaultValue
        var env = EnvironmentValues()
        #expect(trait == ListPaddingValues())
        #expect(env.listPaddingValues == ListPaddingValues())

        func apply(_ view: some View) throws {
            let outer = try #require(view as? ModifiedContent<Text, ListPaddingModifier>)
            let body = outer.modifier.body(content: .init())
            let envMod = try #require(
                body as? ModifiedContent<
                    ModifiedContent<
                        _ViewModifier_Content<ListPaddingModifier>,
                        TraitTransformerModifier<ListPaddingTraitKey>
                    >,
                    _EnvironmentKeyTransformModifier<ListPaddingValues>
                >
            )
            envMod.content.modifier.transform(&trait)
            envMod.modifier.transform(&env.listPaddingValues)
        }

        try apply(Text("Item").listPadding(.horizontal, 16))
        #expect(trait == ListPaddingValues(top: nil, leading: 16, bottom: nil, trailing: 16))
        #expect(env.listPaddingValues == trait)

        try apply(Text("Item").listPadding(.vertical, 6))
        #expect(trait == ListPaddingValues(top: 6, leading: 16, bottom: 6, trailing: 16))
        #expect(env.listPaddingValues == trait)

        try apply(Text("Item").listPadding(.top, 4))
        #expect(trait == ListPaddingValues(top: 4, leading: 16, bottom: 6, trailing: 16))
        #expect(env.listPaddingValues == trait)

        try apply(Text("Item").listPadding([], 99))
        #expect(trait == ListPaddingValues(top: 4, leading: 16, bottom: 6, trailing: 16))
        #expect(env.listPaddingValues == trait)

        // All edges
        try apply(Text("Item").listPadding(.all, 12))
        #expect(trait == ListPaddingValues(top: 12, leading: 12, bottom: 12, trailing: 12))
        #expect(env.listPaddingValues == trait)
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func listHasLazyStackBehaviorWritesTraitAndEnvironment() throws {
        #expect(ListHasLazyStackBehaviorTraitKey.defaultValue == false)
        var env = EnvironmentValues()
        #expect(env.listHasLazyStackBehavior == false)

        let view = Text("List").listHasLazyStackBehavior()
        let envMod = try #require(
            view as? ModifiedContent<
                ModifiedContent<Text, _TraitWritingModifier<ListHasLazyStackBehaviorTraitKey>>,
                _EnvironmentKeyWritingModifier<Bool>
            >
        )
        #expect(envMod.content.modifier.value == true)
        #expect(envMod.modifier.value == true)
        env[keyPath: envMod.modifier.keyPath] = envMod.modifier.value
        #expect(env.listHasLazyStackBehavior == true)
    }
}
