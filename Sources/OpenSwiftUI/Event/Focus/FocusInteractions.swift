//
//  FocusInteractions.swift
//  OpenSwiftUI
//
//  `FocusInteractions` and `EnvironmentValues.isFocused` are ported from
//  OpenSwiftUIProject/OpenSwiftUI, Event/Focus/Focusable.swift at 13a0c971 (MIT).

import OpenSwiftUICore

/// The ways in which a focusable view uses focus.
///
/// See https://developer.apple.com/documentation/swiftui/focusinteractions
@available(OpenSwiftUI_v5_0, *)
public struct FocusInteractions: OptionSet, Sendable {
    /// The view does something when activated. Such a view takes focus only
    /// while full keyboard access is on.
    public static let activate: FocusInteractions = .init(rawValue: 1 << 0)

    /// The view takes focus for keyboard input, whatever the keyboard access
    /// setting is.
    public static let edit: FocusInteractions = .init(rawValue: 1 << 1)

    @_spi(Private)
    public static let navigate: FocusInteractions = .init(rawValue: 1 << 2)

    /// Both `activate` and `edit`.
    public static var automatic: FocusInteractions { [.activate, .edit] }

    public var rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }
}

private struct IsFocusedKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

@available(OpenSwiftUI_v2_0, *)
extension EnvironmentValues {
    /// Inside a `focusable` view, true while that view has focus.
    ///
    /// See https://developer.apple.com/documentation/swiftui/environmentvalues/isfocused
    public internal(set) var isFocused: Bool {
        get { self[IsFocusedKey.self] }
        set { self[IsFocusedKey.self] = newValue }
    }
}
