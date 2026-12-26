//
//  MoveCommand.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#if os(macOS)
import AppKit
#endif
public import OpenSwiftUICore

// MARK: - MoveCommandDirection

/// One of the four directions of a move command.
///
/// See https://developer.apple.com/documentation/swiftui/movecommanddirection
@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public enum MoveCommandDirection: Sendable, Hashable {
    case up
    case down
    case left
    case right
}

// MARK: - View + onMoveCommand

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    /// Calls `action` with the direction when the focused responder chain receives
    /// one of AppKit's `moveUp:`, `moveDown:`, `moveLeft:` or `moveRight:`.
    /// Only implemented on macOS.
    ///
    /// See https://developer.apple.com/documentation/swiftui/view/onmovecommand(perform:)
    nonisolated public func onMoveCommand(perform action: ((MoveCommandDirection) -> Void)?) -> some View {
        #if os(macOS)
        self
            .onCommand(#selector(NSResponder.moveUp(_:)), perform: action.map { action in { action(.up) } })
            .onCommand(#selector(NSResponder.moveDown(_:)), perform: action.map { action in { action(.down) } })
            .onCommand(#selector(NSResponder.moveLeft(_:)), perform: action.map { action in { action(.left) } })
            .onCommand(#selector(NSResponder.moveRight(_:)), perform: action.map { action in { action(.right) } })
        #else
        _openSwiftUIUnreachableCode()
        #endif
    }
}
