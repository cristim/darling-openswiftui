//
//  SaturationEffect.swift
//  OpenSwiftUICore

public import Foundation

// MARK: - _SaturationEffect

/// An effect that adjusts the color saturation of a view.
@available(OpenSwiftUI_v1_0, *)
@frozen
public struct _SaturationEffect: RendererEffect, Equatable {
    public var amount: Double

    @inlinable
    nonisolated public init(amount: Double) {
        self.amount = amount
    }

    public var animatableData: Double {
        get { amount }
        set { amount = newValue }
    }

    package func effectValue(size: CGSize) -> DisplayList.Effect {
        .filter(.saturation(amount))
    }

    nonisolated public static func == (a: _SaturationEffect, b: _SaturationEffect) -> Bool {
        a.amount == b.amount
    }
}

// MARK: - View + saturation

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Adjusts the color saturation of this view.
    ///
    /// - Parameter amount: The amount of saturation to apply to this view.
    ///   A value of `0` removes all color, `1` leaves colors unchanged, and
    ///   values greater than `1` increase color intensity.
    @inlinable
    nonisolated public func saturation(_ amount: Double) -> some View {
        modifier(_SaturationEffect(amount: amount))
    }
}
