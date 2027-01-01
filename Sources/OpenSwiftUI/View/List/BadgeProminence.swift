// Copyright (C) 2026 Lubos Dolezel

public import OpenSwiftUICore

// Without availability, so that lists of any OS can carry it.
enum BadgeLevel {
    case decreased
    case standard
    case increased
}

/// How much a badge asks for attention.
@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
public struct BadgeProminence: Hashable, Sendable {
    var level: BadgeLevel

    /// For information that asks nothing of the reader.
    public static var decreased: BadgeProminence { BadgeProminence(level: .decreased) }

    /// The prominence a badge has unless another is asked for.
    public static var standard: BadgeProminence { BadgeProminence(level: .standard) }

    /// For a count of things that need action.
    public static var increased: BadgeProminence { BadgeProminence(level: .increased) }
}

private struct BadgeLevelKey: EnvironmentKey {
    static var defaultValue: BadgeLevel { .standard }
}

extension EnvironmentValues {
    var badgeLevel: BadgeLevel {
        get { self[BadgeLevelKey.self] }
        set { self[BadgeLevelKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
extension View {
    /// Sets the prominence of the badges this view makes.
    @inlinable
    nonisolated public func badgeProminence(_ prominence: BadgeProminence) -> some View {
        environment(\.badgeProminence, prominence)
    }
}

@available(OpenSwiftUI_v5_0, *)
@available(watchOS, unavailable)
@available(tvOS, unavailable)
extension EnvironmentValues {
    /// The prominence of badges, `.standard` unless set.
    public var badgeProminence: BadgeProminence {
        get { BadgeProminence(level: badgeLevel) }
        set { badgeLevel = newValue.level }
    }
}
