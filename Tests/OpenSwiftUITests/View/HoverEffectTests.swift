//
//  HoverEffectTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
@_spi(Private)
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct HoverEffectTests {
    @available(OpenSwiftUI_v6_0, *)
    private struct SampleCustomHoverEffect: CustomHoverEffect {
        let tag: Int

        func body(content: Content) -> EmptyHoverEffect {
            content
        }
    }

    @Test
    @available(OpenSwiftUI_v1_4, *)
    func hoverEffectFactoriesAndLegacyModifier() throws {
        #expect(HoverEffect.automatic.kind == .automatic)
        #expect(HoverEffect.highlight.kind == .highlight)
        #expect(HoverEffect.lift.kind == .lift)
        #expect(Set([HoverEffect.automatic.kind, .highlight.kind, .lift.kind]).count == 3)

        let defaultView = Color.red.hoverEffect()
        let defaultMod = try #require(
            defaultView as? ModifiedContent<Color, HoverEffectModifier<HoverEffect>>
        )
        #expect(defaultMod.modifier.effect.kind == .automatic)
        #expect(defaultMod.modifier.isEnabled == true)

        let automaticView = Color.red.hoverEffect(.automatic)
        let automaticMod = try #require(
            automaticView as? ModifiedContent<Color, HoverEffectModifier<HoverEffect>>
        )
        #expect(automaticMod.modifier.effect.kind == .automatic)
        #expect(automaticMod.modifier.isEnabled == true)

        let highlightView = Color.red.hoverEffect(.highlight)
        let highlightMod = try #require(
            highlightView as? ModifiedContent<Color, HoverEffectModifier<HoverEffect>>
        )
        #expect(highlightMod.modifier.effect.kind == .highlight)
        #expect(highlightMod.modifier.isEnabled == true)

        let liftView = Color.blue.hoverEffect(.lift)
        let liftMod = try #require(
            liftView as? ModifiedContent<Color, HoverEffectModifier<HoverEffect>>
        )
        #expect(liftMod.modifier.effect.kind == .lift)
        #expect(liftMod.modifier.isEnabled == true)
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func customHoverEffectsAndTransformPreferenceAccumulation() throws {
        func requireCustom<E: CustomHoverEffect>(_: E) -> Bool { true }
        #expect(requireCustom(AutomaticHoverEffect.automatic))
        #expect(requireCustom(LiftHoverEffect.lift))
        #expect(requireCustom(HighlightHoverEffect.highlight))
        #expect(requireCustom(EmptyHoverEffect.empty))
        #expect(requireCustom(HoverEffect.automatic))
        #expect(requireCustom(SampleCustomHoverEffect(tag: 7)))

        _ = AutomaticHoverEffect().body(content: EmptyHoverEffect())
        _ = LiftHoverEffect().body(content: EmptyHoverEffect())
        _ = HighlightHoverEffect().body(content: EmptyHoverEffect())
        _ = HoverEffect.automatic.body(content: EmptyHoverEffect())

        let autoView = Color.red.hoverEffect(.automatic, isEnabled: true)
        let autoMod = try #require(
            autoView as? ModifiedContent<Color, HoverEffectModifier<AutomaticHoverEffect>>
        )
        #expect(autoMod.modifier.isEnabled == true)

        let liftView = Color.red.hoverEffect(.lift, isEnabled: false)
        let liftMod = try #require(
            liftView as? ModifiedContent<Color, HoverEffectModifier<LiftHoverEffect>>
        )
        #expect(liftMod.modifier.isEnabled == false)

        let emptyDefaultEnabled = Color.red.hoverEffect(.empty)
        let emptyMod = try #require(
            emptyDefaultEnabled as? ModifiedContent<Color, HoverEffectModifier<EmptyHoverEffect>>
        )
        #expect(emptyMod.modifier.isEnabled == true)

        let customDefaultEnabled = Color.green.hoverEffect(SampleCustomHoverEffect(tag: 9))
        let customMod = try #require(
            customDefaultEnabled as? ModifiedContent<Color, HoverEffectModifier<SampleCustomHoverEffect>>
        )
        #expect(customMod.modifier.effect.tag == 9)
        #expect(customMod.modifier.isEnabled == true)

        let legacyDisabledView = Color.red.hoverEffect(HoverEffect.automatic, isEnabled: false)
        let legacyDisabledMod = try #require(
            legacyDisabledView as? ModifiedContent<Color, HoverEffectModifier<HoverEffect>>
        )
        #expect(legacyDisabledMod.modifier.effect.kind == .automatic)
        #expect(legacyDisabledMod.modifier.isEnabled == false)

        let autoBody = autoMod.modifier.body(content: _ViewModifier_Content())
        let autoPref = try #require(
            autoBody as? ModifiedContent<
                _ViewModifier_Content<HoverEffectModifier<AutomaticHoverEffect>>,
                _PreferenceTransformModifier<HoverEffectPreferenceKey>
            >
        )
        let liftBody = liftMod.modifier.body(content: _ViewModifier_Content())
        let liftPref = try #require(
            liftBody as? ModifiedContent<
                _ViewModifier_Content<HoverEffectModifier<LiftHoverEffect>>,
                _PreferenceTransformModifier<HoverEffectPreferenceKey>
            >
        )

        var entries = HoverEffectPreferenceKey.defaultValue
        #expect(entries.isEmpty)
        autoPref.modifier.transform(&entries)
        liftPref.modifier.transform(&entries)
        #expect(entries.count == 2)
        #expect(entries[0].isEnabled == true)
        #expect(entries[0].effect is AutomaticHoverEffect)
        #expect(entries[1].isEnabled == false)
        #expect(entries[1].effect is LiftHoverEffect)

        var reduced = [HoverEffectEntry(isEnabled: true, effect: HighlightHoverEffect())]
        HoverEffectPreferenceKey.reduce(value: &reduced) { entries }
        #expect(reduced.count == 3)
        #expect(reduced[0].effect is HighlightHoverEffect)
        #expect(reduced[1].effect is AutomaticHoverEffect)
        #expect(reduced[2].effect is LiftHoverEffect)
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func hoverEffectDisabledWritesEnvironment() throws {
        var env = EnvironmentValues()
        #expect(env.isHoverEffectDisabled == false)

        let disabledView = Color.red.hoverEffectDisabled()
        let disabledMod = try #require(
            disabledView as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<Bool>>
        )
        #expect(disabledMod.modifier.value == true)
        env[keyPath: disabledMod.modifier.keyPath] = disabledMod.modifier.value
        #expect(env.isHoverEffectDisabled == true)

        let enabledView = Color.red.hoverEffectDisabled(false)
        let enabledMod = try #require(
            enabledView as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<Bool>>
        )
        #expect(enabledMod.modifier.value == false)
        env[keyPath: enabledMod.modifier.keyPath] = enabledMod.modifier.value
        #expect(env.isHoverEffectDisabled == false)
    }
}
