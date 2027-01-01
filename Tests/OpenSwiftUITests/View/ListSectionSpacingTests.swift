//
//  ListSectionSpacingTests.swift
//  OpenSwiftUITests

import OpenCoreGraphicsShims
@testable import OpenSwiftUI
import OpenSwiftUICore
import Testing

@MainActor
struct ListSectionSpacingTests {
    @Test
    func listSectionSpacingValuesAndEdgeCases() {
        let d: ListSectionSpacing = .default
        let c: ListSectionSpacing = .compact
        let custom12: ListSectionSpacing = .custom(12)
        let custom12b: ListSectionSpacing = .custom(12)
        let custom24: ListSectionSpacing = .custom(24)

        #expect(Set([d.kind, c.kind, custom12.kind, custom24.kind]).count == 4)
        #expect(custom12.kind == custom12b.kind)
        #expect(custom12.kind != custom24.kind)
        #expect(d.kind != c.kind)
        #expect(ListSectionSpacingTraitKey.defaultValue == nil)

        #expect(ListSectionSpacing.custom(0).kind == ListSectionSpacing.custom(-0.0).kind)
        #expect(ListSectionSpacing.custom(-8).kind == .custom(-8))
        #expect(ListSectionSpacing.custom(.infinity).kind == .custom(.infinity))
        if case let .custom(nanVal) = ListSectionSpacing.custom(.nan).kind {
            #expect(nanVal.isNaN)
        } else {
            Issue.record("Expected .custom(.nan)")
        }
    }

    @Test
    func environmentListSectionAndRowSpacing() {
        var env = EnvironmentValues()
        #expect(env.listSectionSpacing == nil)
        #expect(env.listRowSpacing == nil)

        env.listSectionSpacing = .compact
        env.listRowSpacing = 8
        #expect(env.listSectionSpacing?.kind == .compact)
        #expect(env.listRowSpacing == 8)

        env.listSectionSpacing = .custom(16)
        env.listRowSpacing = nil
        #expect(env.listSectionSpacing?.kind == .custom(16))
        #expect(env.listRowSpacing == nil)
    }

    @Test
    func listSectionSpacingModifiersWriteTraitAndEnvironment() throws {
        typealias Wrapped = ModifiedContent<
            ModifiedContent<Color, _TraitWritingModifier<ListSectionSpacingTraitKey>>,
            _EnvironmentKeyWritingModifier<ListSectionSpacing?>
        >

        let compactView = Color.red.listSectionSpacing(.compact)
        let compactWrapped = try #require(compactView as? Wrapped)
        #expect(compactWrapped.content.modifier.value?.kind == .compact)
        #expect(compactWrapped.modifier.value?.kind == .compact)
        var compactEnv = EnvironmentValues()
        compactEnv[keyPath: compactWrapped.modifier.keyPath] = compactWrapped.modifier.value
        #expect(compactEnv.listSectionSpacing?.kind == .compact)

        let customView = Color.red.listSectionSpacing(14)
        let customWrapped = try #require(customView as? Wrapped)
        #expect(customWrapped.content.modifier.value?.kind == .custom(14))
        #expect(customWrapped.modifier.value?.kind == .custom(14))
        var customEnv = EnvironmentValues()
        customEnv[keyPath: customWrapped.modifier.keyPath] = customWrapped.modifier.value
        #expect(customEnv.listSectionSpacing?.kind == .custom(14))
    }

    @Test
    func listRowSpacingModifierWritesEnvironment() throws {
        let spaced = Color.red.listRowSpacing(6)
        let spacedMod = try #require(
            spaced as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<CGFloat?>>
        )
        #expect(spacedMod.modifier.value == 6)
        var env = EnvironmentValues()
        env[keyPath: spacedMod.modifier.keyPath] = spacedMod.modifier.value
        #expect(env.listRowSpacing == 6)

        let cleared = Color.red.listRowSpacing(nil)
        let clearedMod = try #require(
            cleared as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<CGFloat?>>
        )
        #expect(clearedMod.modifier.value == nil)
        env[keyPath: clearedMod.modifier.keyPath] = clearedMod.modifier.value
        #expect(env.listRowSpacing == nil)
    }

    @Test
    func swipeActionsModifierAndTraitApplication() throws {
        #expect(ListSwipeActionsTraitKey.defaultValue.leading.isEmpty)
        #expect(ListSwipeActionsTraitKey.defaultValue.trailing.isEmpty)

        let defaultTrailing = Color.red.swipeActions { Color.blue }
        let trailingMod = try #require(
            defaultTrailing as? ModifiedContent<Color, ListSwipeActionsModifier<Color>>
        )
        #expect(trailingMod.modifier.edge == .trailing)
        #expect(trailingMod.modifier.allowsFullSwipe == true)

        let leadingCustom = Color.red.swipeActions(edge: .leading, allowsFullSwipe: false) { Color.green }
        let leadingMod = try #require(
            leadingCustom as? ModifiedContent<Color, ListSwipeActionsModifier<Color>>
        )
        #expect(leadingMod.modifier.edge == .leading)
        #expect(leadingMod.modifier.allowsFullSwipe == false)

        // Outer-to-inner trait transformation order: outer modifier applies first, then inner.
        var traitValue = ListSwipeActionsTraitKey.defaultValue
        let outerTrailing = ListSwipeActionsTraitModifier(
            edge: .trailing,
            group: .init(allowsFullSwipe: false, content: AnyView(Color.yellow))
        )
        let innerTrailing = ListSwipeActionsTraitModifier(
            edge: .trailing,
            group: .init(allowsFullSwipe: true, content: AnyView(Color.blue))
        )
        let leadingAction = ListSwipeActionsTraitModifier(
            edge: .leading,
            group: .init(allowsFullSwipe: false, content: AnyView(Color.green))
        )

        outerTrailing.apply(to: &traitValue)
        innerTrailing.apply(to: &traitValue)
        leadingAction.apply(to: &traitValue)

        #expect(traitValue.trailing.count == 2)
        #expect(traitValue.trailing[0].allowsFullSwipe == false)
        #expect(traitValue.trailing[1].allowsFullSwipe == true)
        #expect(traitValue.leading.count == 1)
        #expect(traitValue.leading[0].allowsFullSwipe == false)
    }

    #if os(macOS)
    @Test
    func groupedListStyleResolvesThroughListStyleModifier() throws {
        let style = GroupedListStyle()
        let staticStyle: GroupedListStyle = .grouped
        let resolved = AppKitListStyle(style)
        let resolvedStatic = AppKitListStyle(staticStyle)
        #expect(resolved.appearance == .automatic)
        #expect(resolvedStatic.appearance == .automatic)
        #expect(resolved.insetsRows == false)

        let styled = Color.red.listStyle(.grouped)
        let mod = try #require(
            styled as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<AppKitListStyle>>
        )
        #expect(mod.modifier.value.appearance == .automatic)
        #expect(mod.modifier.value.insetsRows == false)
    }
    #endif
}
