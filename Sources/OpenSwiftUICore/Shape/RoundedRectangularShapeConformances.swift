//
//  RoundedRectangularShapeConformances.swift
//  OpenSwiftUICore

public import Foundation

// MARK: - RoundedRectangularShapeCorners + Package Factory

@available(OpenSwiftUI_v7_0, *)
extension RoundedRectangularShapeCorners {
    nonisolated package static var square: Self {
        Self()
    }
}

// MARK: - RoundedRectangle & UnevenRoundedRectangle + RoundedRectangularShape

@available(OpenSwiftUI_v7_0, *)
extension RoundedRectangle: RoundedRectangularShape {
    nonisolated public func corners(in size: CGSize?) -> Corners? {
        Corners()
    }
}

@available(OpenSwiftUI_v7_0, *)
extension UnevenRoundedRectangle: RoundedRectangularShape {
    nonisolated public func corners(in size: CGSize?) -> Corners? {
        Corners()
    }
}
