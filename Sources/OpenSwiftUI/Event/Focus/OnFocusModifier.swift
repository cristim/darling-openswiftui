//
//  OnFocusModifier.swift
//  OpenSwiftUI
//
//  Status: Only the names and types are known, as Xcode imports them. The behavior is a guess.

import OpenSwiftUICore

private struct OnFocusModifier: ViewModifier {
    @FocusState private var isFocused: Bool

    let action: (Bool) -> Void

    nonisolated init(action: @escaping (Bool) -> Void) {
        self.action = action
    }

    func body(content: Content) -> some View {
        content
            .focused($isFocused)
            .onChange(of: isFocused) { _, isFocused in action(isFocused) }
    }
}

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Guess: calls `action` with true when this view gets the focus, and with false when it loses it.
    nonisolated public func onFocus(_ action: @escaping (Bool) -> Void) -> some View {
        modifier(OnFocusModifier(action: action))
    }

    /// Has no effect here: what it changes in a list is not known.
    nonisolated public func listHasStackBehavior() -> some View {
        self
    }
}
