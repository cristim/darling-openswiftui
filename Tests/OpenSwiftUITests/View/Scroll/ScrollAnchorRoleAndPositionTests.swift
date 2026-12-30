//
//  ScrollAnchorRoleAndPositionTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct ScrollAnchorRoleAndPositionTests {
    @Test
    @available(OpenSwiftUI_v6_0, *)
    func scrollAnchorRolesAndDefaultScrollAnchorForRole() throws {
        let roles: [ScrollAnchorRole] = [.initialOffset, .sizeChanges, .alignment]
        #expect(Set(roles).count == 3)
        #expect(ScrollAnchorRole.initialOffset != .sizeChanges)
        #expect(ScrollAnchorRole.sizeChanges != .alignment)

        var env = EnvironmentValues()
        #expect(env.scrollAnchorsByRole.isEmpty)

        let initial = Color.red.defaultScrollAnchor(.bottom, for: .initialOffset)
        let initialMod = try #require(
            initial as? ModifiedContent<Color, _EnvironmentKeyTransformModifier<[ScrollAnchorRole: UnitPoint]>>
        )
        initialMod.modifier.transform(&env[keyPath: initialMod.modifier.keyPath])
        #expect(env.scrollAnchorsByRole[.initialOffset] == .bottom)
        #expect(env.scrollAnchorsByRole[.alignment] == nil)

        let aligned = Color.red.defaultScrollAnchor(.center, for: .alignment)
        let alignedMod = try #require(
            aligned as? ModifiedContent<Color, _EnvironmentKeyTransformModifier<[ScrollAnchorRole: UnitPoint]>>
        )
        alignedMod.modifier.transform(&env[keyPath: alignedMod.modifier.keyPath])
        #expect(env.scrollAnchorsByRole[.initialOffset] == .bottom)
        #expect(env.scrollAnchorsByRole[.alignment] == .center)
        #expect(env.scrollAnchorsByRole[.sizeChanges] == nil)

        let sized = Color.red.defaultScrollAnchor(.top, for: .sizeChanges)
        let sizedMod = try #require(
            sized as? ModifiedContent<Color, _EnvironmentKeyTransformModifier<[ScrollAnchorRole: UnitPoint]>>
        )
        sizedMod.modifier.transform(&env[keyPath: sizedMod.modifier.keyPath])
        #expect(env.scrollAnchorsByRole[.initialOffset] == .bottom)
        #expect(env.scrollAnchorsByRole[.alignment] == .center)
        #expect(env.scrollAnchorsByRole[.sizeChanges] == .top)

        let cleared = Color.red.defaultScrollAnchor(nil, for: .alignment)
        let clearedMod = try #require(
            cleared as? ModifiedContent<Color, _EnvironmentKeyTransformModifier<[ScrollAnchorRole: UnitPoint]>>
        )
        clearedMod.modifier.transform(&env[keyPath: clearedMod.modifier.keyPath])
        #expect(env.scrollAnchorsByRole[.alignment] == nil)
        #expect(env.scrollAnchorsByRole[.initialOffset] == .bottom)
        #expect(env.scrollAnchorsByRole[.sizeChanges] == .top)
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func scrollPositionIDModifierAndHostPreference() throws {
        #expect(ScrollPositionIDPreferenceKey._isReadableByHost == true)

        var current: String? = "row-1"
        let binding = Binding(get: { current }, set: { current = $0 })

        let defaultAnchorView = Color.red.scrollPosition(id: binding)
        let defaultMod = try #require(
            defaultAnchorView as? ModifiedContent<Color, _PreferenceTransformModifier<ScrollPositionIDPreferenceKey>>
        )
        var defaultStored = ScrollPositionIDPreferenceKey.defaultValue
        #expect(defaultStored == nil)
        defaultMod.modifier.transform(&defaultStored)
        let defaultEntry = try #require(defaultStored)
        #expect(defaultEntry.anchor == nil)
        #expect(defaultEntry.getID() == AnyHashable("row-1"))

        let anchoredView = Color.blue.scrollPosition(id: binding, anchor: .top)
        let anchoredMod = try #require(
            anchoredView as? ModifiedContent<Color, _PreferenceTransformModifier<ScrollPositionIDPreferenceKey>>
        )
        var stored = ScrollPositionIDPreferenceKey.defaultValue
        anchoredMod.modifier.transform(&stored)
        let entry = try #require(stored)
        #expect(entry.anchor == .top)
        #expect(entry.getID() == AnyHashable("row-1"))

        entry.setID(AnyHashable("row-2"))
        #expect(current == "row-2")
        // Type-mismatched ID leaves the typed binding unchanged.
        entry.setID(AnyHashable(99))
        #expect(current == "row-2")
        entry.setID(nil)
        #expect(current == nil)

        ScrollPositionIDPreferenceKey.reduce(value: &stored) { nil }
        #expect(stored?.anchor == .top)
        let replacement = ScrollPositionIDEntry(id: Binding<Int?>.constant(7), anchor: .bottom)
        ScrollPositionIDPreferenceKey.reduce(value: &stored) { replacement }
        #expect(stored?.anchor == .bottom)
        #expect(stored?.getID() == AnyHashable(7))
    }
}
