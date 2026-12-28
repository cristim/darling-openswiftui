//
//  AccessoryBarModifier.swift
//  OpenSwiftUI
//
//  Status: Only the names and types are known, as Xcode imports them. The behavior is a guess.

import OpenSwiftUICore

@_spi(Private)
@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Guess: puts `content` in a bar above this view.
    nonisolated public func accessoryBar<Content>(
        @ViewBuilder content: () -> Content
    ) -> some View where Content: View {
        let bar = content()
        return VStack(spacing: 0) {
            HStack { bar }
            self
        }
    }

    /// Guess: adds an information button after this view.
    nonisolated public func formInfoAction(action: @escaping () -> Void) -> some View {
        HStack {
            self
            Button(action: action) { Image(systemName: "info.circle") }
                .buttonStyle(.plain)
        }
    }
}
