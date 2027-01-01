// Copyright (C) 2026 Lubos Dolezel

public import OpenSwiftUICore

/// The count a list row draws at its trailing edge; zero draws nothing.
struct BadgeTraitKey: _ViewTraitKey {
    static var defaultValue: Int { 0 }
}

@available(*, unavailable)
extension BadgeTraitKey: Sendable {}

struct BadgeLevelTraitKey: _ViewTraitKey {
    static var defaultValue: BadgeLevel { .standard }
}

@available(*, unavailable)
extension BadgeLevelTraitKey: Sendable {}

// The list draws the badge outside the row, where the row's environment does not reach.
// GUESS: the colours of a badge for each prominence.
private struct BadgeModifier: ViewModifier {
    @Environment(\.badgeLevel) private var level
    let count: Int

    nonisolated init(count: Int) {
        self.count = count
    }

    func body(content: Content) -> some View {
        content
            .modifier(_TraitWritingModifier<BadgeTraitKey>(value: count))
            .modifier(_TraitWritingModifier<BadgeLevelTraitKey>(value: level))
    }
}

@available(iOS 15.0, macOS 12.0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
extension View {
    /// Shows a count at the trailing edge of this view's list row. Zero shows nothing.
    nonisolated public func badge(_ count: Int) -> some View {
        modifier(BadgeModifier(count: count))
    }
}
