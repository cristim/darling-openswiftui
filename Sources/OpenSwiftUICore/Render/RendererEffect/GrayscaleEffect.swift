//
//  GrayscaleEffect.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

package import Foundation

// MARK: - _GrayscaleEffect

@available(OpenSwiftUI_v1_0, *)
@frozen
@MainActor
@preconcurrency
public struct _GrayscaleEffect: RendererEffect, Equatable {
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
        .filter(.grayscale(amount))
    }
}

// MARK: - View + grayscale

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Draws this view through a grayscale filter.
    ///
    /// - Parameter amount: The strength of the filter: 0 leaves the colors as they
    ///   are, and larger values remove more of them.
    ///
    /// See https://developer.apple.com/documentation/swiftui/view/grayscale(_:)
    @inlinable
    nonisolated public func grayscale(_ amount: Double) -> some View {
        modifier(_GrayscaleEffect(amount: amount))
    }
}
