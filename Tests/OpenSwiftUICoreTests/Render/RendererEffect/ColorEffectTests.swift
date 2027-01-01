// Copyright (C) 2026 Lubos Dolezel

import Foundation
@testable import OpenSwiftUICore
import Testing

private func makeSaturatedView(_ amount: Double) -> some View {
    Color.red.saturation(amount)
}

private func saturationEffectsEqual(_ a: Double, _ b: Double) -> Bool {
    _SaturationEffect(amount: a) == _SaturationEffect(amount: b)
}

@MainActor
struct ColorEffectTests {
    @Test
    func colorMultiplyResolvesItsColorInTheEnvironment() {
        let effect = _ColorMultiplyEffect(color: .primary)
        var light = EnvironmentValues()
        light.colorScheme = .light
        var dark = EnvironmentValues()
        dark.colorScheme = .dark

        for environment in [light, dark] {
            guard case let .filter(.colorMultiply(color)) = effect.resolve(in: environment).effectValue(size: .zero) else {
                Issue.record("Expected a color multiply filter")
                return
            }
            #expect(color == Color.primary.resolve(in: environment))
        }
        #expect(effect.resolve(in: light).color != effect.resolve(in: dark).color)
    }

    @Test
    func colorMultiplyAnimatesBetweenColors() {
        let environment = EnvironmentValues()
        var effect = _ColorMultiplyEffect(color: .red).resolve(in: environment)
        let blue = _ColorMultiplyEffect(color: .blue).resolve(in: environment)
        #expect(effect.animatableData != blue.animatableData)
        effect.animatableData = blue.animatableData
        #expect(effect.animatableData == blue.animatableData)
    }

    @Test
    func colorMultiplyComparesColors() {
        #expect(_ColorMultiplyEffect(color: .red) == _ColorMultiplyEffect(color: .red))
        #expect(_ColorMultiplyEffect(color: .red) != _ColorMultiplyEffect(color: .blue))
    }

    @Test
    func theViewFunctionsApplyTheEffects() {
        let multiplied: Any = Color.red.colorMultiply(.blue)
        let effect = (multiplied as? ModifiedContent<Color, _ColorMultiplyEffect>)?.modifier
        #expect(effect == _ColorMultiplyEffect(color: .blue))
        let mask: Any = Color.red.luminanceToAlpha()
        #expect(mask is ModifiedContent<Color, _LuminanceToAlphaEffect>)
    }

    @Test
    func luminanceToAlphaIsItsFilter() {
        guard case .filter(.luminanceToAlpha) = _LuminanceToAlphaEffect().effectValue(size: .zero) else {
            Issue.record("Expected a luminance to alpha filter")
            return
        }
    }

    @Test
    func saturationEffectProducesFilterAnimatesAndComparesAmount() throws {
        var effect = _SaturationEffect(amount: 0.25)
        #expect(effect.amount == 0.25)
        #expect(effect.animatableData == 0.25)
        effect.animatableData = 1.5
        #expect(effect.amount == 1.5)

        guard case let .filter(.saturation(value)) = effect.effectValue(size: .zero) else {
            Issue.record("Expected a saturation filter")
            return
        }
        #expect(value == 1.5)

        // Identity (1.0) and negative values pass through unclamped.
        guard case let .filter(identityFilter) = _SaturationEffect(amount: 1.0).effectValue(size: .zero) else {
            Issue.record("Expected a saturation filter for 1.0")
            return
        }
        #expect(identityFilter.isIdentity)

        guard case let .filter(.saturation(negative)) = _SaturationEffect(amount: -0.5).effectValue(size: .zero) else {
            Issue.record("Expected a saturation filter for -0.5")
            return
        }
        #expect(negative == -0.5)

        #expect(saturationEffectsEqual(0.0, 0.0))
        #expect(!saturationEffectsEqual(0.0, 1.0))
        #expect(!saturationEffectsEqual(.nan, .nan))

        let view: Any = makeSaturatedView(0.5)
        let modified = try #require(view as? ModifiedContent<Color, _SaturationEffect>)
        #expect(modified.content == .red)
        #expect(modified.modifier == _SaturationEffect(amount: 0.5))
    }
}
