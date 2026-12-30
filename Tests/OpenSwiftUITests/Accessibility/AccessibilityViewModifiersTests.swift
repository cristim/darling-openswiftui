//
//  AccessibilityViewModifiersTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
@_spi(Private)
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct AccessibilityViewModifiersTests {
    @Test
    @available(OpenSwiftUI_v2_0, *)
    func ignoresInvertColorsModifierBodyAndEnvironment() throws {
        let on = _AccessibilityIgnoresInvertColorsViewModifier(active: true)
        let off = _AccessibilityIgnoresInvertColorsViewModifier(active: false)
        #expect(on.active == true)
        #expect(off.active == false)
        #expect(on != off)
        #expect(on == _AccessibilityIgnoresInvertColorsViewModifier(active: true))

        var env = EnvironmentValues()
        #expect(env.accessibilityIgnoresInvertColors == false)

        let onBody = on.body(content: _ViewModifier_Content())
        let onEnvMod = try #require(
            onBody as? ModifiedContent<
                _ViewModifier_Content<_AccessibilityIgnoresInvertColorsViewModifier>,
                _EnvironmentKeyWritingModifier<Bool>
            >
        )
        #expect(onEnvMod.modifier.value == true)
        env[keyPath: onEnvMod.modifier.keyPath] = onEnvMod.modifier.value
        #expect(env.accessibilityIgnoresInvertColors == true)

        let offBody = off.body(content: _ViewModifier_Content())
        let offEnvMod = try #require(
            offBody as? ModifiedContent<
                _ViewModifier_Content<_AccessibilityIgnoresInvertColorsViewModifier>,
                _EnvironmentKeyWritingModifier<Bool>
            >
        )
        #expect(offEnvMod.modifier.value == false)
        env[keyPath: offEnvMod.modifier.keyPath] = offEnvMod.modifier.value
        #expect(env.accessibilityIgnoresInvertColors == false)

        let defaultView = Color.red.accessibilityIgnoresInvertColors()
        let defaultMod = try #require(
            defaultView as? ModifiedContent<Color, _AccessibilityIgnoresInvertColorsViewModifier>
        )
        #expect(defaultMod.modifier.active == true)

        let disabledView = Color.red.accessibilityIgnoresInvertColors(false)
        let disabledMod = try #require(
            disabledView as? ModifiedContent<Color, _AccessibilityIgnoresInvertColorsViewModifier>
        )
        #expect(disabledMod.modifier.active == false)
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func accessibilityLabelContentModifierAndTransformPreference() throws {
        let view = Color.red.accessibilityLabel { placeholder in
            placeholder
        }
        let mod = try #require(
            view as? ModifiedContent<Color, AccessibilityContentViewModifier<PlaceholderContentView<Color>>>
        )
        #expect(mod.modifier.kind == .label)

        let body = mod.modifier.body(content: _ViewModifier_Content())
        let prefMod = try #require(
            body as? ModifiedContent<
                _ViewModifier_Content<AccessibilityContentViewModifier<PlaceholderContentView<Color>>>,
                _PreferenceTransformModifier<AccessibilityContentPreferenceKey>
            >
        )
        var entries = [AccessibilityContentEntry(kind: .children, content: AnyView(Color.yellow))]
        prefMod.modifier.transform(&entries)
        #expect(entries.map(\.kind) == [.children, .label])
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func accessibilityActionsAndChildrenModifiersAccumulatePreferences() throws {
        let actionsView = Color.red.accessibilityActions {
            Color.blue
        }
        let actionsMod = try #require(
            actionsView as? ModifiedContent<Color, AccessibilityContentViewModifier<Color>>
        )
        #expect(actionsMod.modifier.kind == .actions)
        #expect(actionsMod.modifier.attached == Color.blue)

        let childrenView = Color.red.accessibilityChildren {
            Color.green
        }
        let childrenMod = try #require(
            childrenView as? ModifiedContent<Color, AccessibilityContentViewModifier<Color>>
        )
        #expect(childrenMod.modifier.kind == .children)
        #expect(childrenMod.modifier.attached == Color.green)

        let actionsBody = actionsMod.modifier.body(content: _ViewModifier_Content())
        let actionsPref = try #require(
            actionsBody as? ModifiedContent<
                _ViewModifier_Content<AccessibilityContentViewModifier<Color>>,
                _PreferenceTransformModifier<AccessibilityContentPreferenceKey>
            >
        )
        let childrenBody = childrenMod.modifier.body(content: _ViewModifier_Content())
        let childrenPref = try #require(
            childrenBody as? ModifiedContent<
                _ViewModifier_Content<AccessibilityContentViewModifier<Color>>,
                _PreferenceTransformModifier<AccessibilityContentPreferenceKey>
            >
        )

        var entries = AccessibilityContentPreferenceKey.defaultValue
        #expect(entries.isEmpty)
        actionsPref.modifier.transform(&entries)
        childrenPref.modifier.transform(&entries)
        #expect(entries.map(\.kind) == [.actions, .children])

        var reduced = [AccessibilityContentEntry(kind: .label, content: AnyView(Color.red))]
        AccessibilityContentPreferenceKey.reduce(value: &reduced) { entries }
        #expect(reduced.map(\.kind) == [.label, .actions, .children])
    }

    @Test
    @available(OpenSwiftUI_v2_0, *)
    func accessibilityLabeledPairAndLinkedGroupModifiersAccumulatePreferences() throws {
        #expect(AccessibilityLabeledPairRole.label != .content)
        #expect(Set([AccessibilityLabeledPairRole.label, .content]).count == 2)
        #expect(MemoryLayout<AccessibilityLabeledPairRole>.size == 1)

        let ns = Namespace.ID(id: 1)
        let labelView = Color.red.accessibilityLabeledPair(role: .label, id: "row-1", in: ns)
        let labelMod = try #require(
            labelView as? ModifiedContent<Color, AccessibilityRelationModifier>
        )
        #expect(labelMod.modifier.entry.kind == .labeledPair(.label))
        #expect(labelMod.modifier.entry.id == AnyHashable("row-1"))
        #expect(labelMod.modifier.entry.namespace == ns)

        let contentView = Color.blue.accessibilityLabeledPair(role: .content, id: 42, in: ns)
        let contentMod = try #require(
            contentView as? ModifiedContent<Color, AccessibilityRelationModifier>
        )
        #expect(contentMod.modifier.entry.kind == .labeledPair(.content))
        #expect(contentMod.modifier.entry.id == AnyHashable(42))

        let groupView = Color.green.accessibilityLinkedGroup(id: "grp-1", in: ns)
        let groupMod = try #require(
            groupView as? ModifiedContent<Color, AccessibilityRelationModifier>
        )
        #expect(groupMod.modifier.entry.kind == .linkedGroup)
        #expect(groupMod.modifier.entry.id == AnyHashable("grp-1"))
        #expect(groupMod.modifier.entry.namespace == ns)

        let labelBody = labelMod.modifier.body(content: _ViewModifier_Content())
        let labelPref = try #require(
            labelBody as? ModifiedContent<
                _ViewModifier_Content<AccessibilityRelationModifier>,
                _PreferenceTransformModifier<AccessibilityRelationPreferenceKey>
            >
        )
        let groupBody = groupMod.modifier.body(content: _ViewModifier_Content())
        let groupPref = try #require(
            groupBody as? ModifiedContent<
                _ViewModifier_Content<AccessibilityRelationModifier>,
                _PreferenceTransformModifier<AccessibilityRelationPreferenceKey>
            >
        )

        var chained = AccessibilityRelationPreferenceKey.defaultValue
        #expect(chained.isEmpty)
        labelPref.modifier.transform(&chained)
        groupPref.modifier.transform(&chained)
        #expect(chained == [labelMod.modifier.entry, groupMod.modifier.entry])

        var reduced = [contentMod.modifier.entry]
        AccessibilityRelationPreferenceKey.reduce(value: &reduced) { chained }
        #expect(reduced == [contentMod.modifier.entry, labelMod.modifier.entry, groupMod.modifier.entry])
    }
}
