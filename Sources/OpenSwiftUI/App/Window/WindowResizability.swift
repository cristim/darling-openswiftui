//
//  WindowResizability.swift
//  OpenSwiftUI
//
//  Status: WIP

public import OpenSwiftUICore

// MARK: - WindowResizability

/// How far a window can be resized.
///
/// See https://developer.apple.com/documentation/swiftui/windowresizability
@available(OpenSwiftUI_v4_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct WindowResizability: Sendable {
    var role: WindowResizabilityRole

    /// The default: ``contentSize`` for a settings window and
    /// ``contentMinSize`` for any other.
    public static var automatic = WindowResizability(role: .automatic)

    /// The window's minimum and maximum sizes are those of its content.
    public static var contentSize = WindowResizability(role: .contentSize)

    /// The window's minimum size is that of its content, and it has no
    /// maximum.
    public static var contentMinSize = WindowResizability(role: .contentMinSize)
}

// MARK: - WindowResizabilityRole

enum WindowResizabilityRole {
    case automatic
    case contentSize
    case contentMinSize
}

// MARK: - Scene + windowResizability

@available(OpenSwiftUI_v4_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension Scene {
    /// Chooses which size limits of its content the windows of this scene have.
    ///
    /// - Parameter resizability: The limits to apply.
    ///
    /// See https://developer.apple.com/documentation/swiftui/scene/windowresizability(_:)
    nonisolated public func windowResizability(_ resizability: WindowResizability) -> some Scene {
        modifier(WindowDefaultsPropertyModifier(property: .resizability(resizability.role)))
    }
}
