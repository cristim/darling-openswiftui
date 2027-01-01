// Copyright (C) 2026 Lubos Dolezel

@_spi(Private)
public import OpenSwiftUICore

// MARK: - CustomHoverEffect & Built-In Hover Effects

/// A type that defines a visual effect applied to a view when hovered or focused.
@available(OpenSwiftUI_v6_0, *)
public protocol CustomHoverEffect {
    associatedtype Body: CustomHoverEffect

    typealias Content = EmptyHoverEffect

    func body(content: Self.Content) -> Self.Body
}

@available(OpenSwiftUI_v6_0, *)
extension Never: CustomHoverEffect {
    public func body(content: Content) -> Never {
        switch self {}
    }
}

/// A hover effect that applies no visual changes.
@available(OpenSwiftUI_v6_0, *)
public struct EmptyHoverEffect: CustomHoverEffect, Sendable {
    public init() {}

    public func body(content: Content) -> Never {
        preconditionFailure("EmptyHoverEffect has no body")
    }
}

/// A hover effect that selects the platform default appearance.
@available(OpenSwiftUI_v6_0, *)
public struct AutomaticHoverEffect: CustomHoverEffect, Sendable {
    public init() {}

    public func body(content: Content) -> EmptyHoverEffect {
        content
    }
}

/// A hover effect that lifts the view toward the user when hovered.
@available(OpenSwiftUI_v6_0, *)
public struct LiftHoverEffect: CustomHoverEffect, Sendable {
    public init() {}

    public func body(content: Content) -> EmptyHoverEffect {
        content
    }
}

/// A hover effect that highlights the view when hovered.
@available(OpenSwiftUI_v6_0, *)
public struct HighlightHoverEffect: CustomHoverEffect, Sendable {
    public init() {}

    public func body(content: Content) -> EmptyHoverEffect {
        content
    }
}

@available(OpenSwiftUI_v6_0, *)
extension CustomHoverEffect where Self == AutomaticHoverEffect {
    /// The platform default hover effect.
    public static var automatic: AutomaticHoverEffect {
        AutomaticHoverEffect()
    }
}

@available(OpenSwiftUI_v6_0, *)
extension CustomHoverEffect where Self == LiftHoverEffect {
    /// A hover effect that lifts the view when hovered.
    public static var lift: LiftHoverEffect {
        LiftHoverEffect()
    }
}

@available(OpenSwiftUI_v6_0, *)
extension CustomHoverEffect where Self == HighlightHoverEffect {
    /// A hover effect that highlights the view when hovered.
    public static var highlight: HighlightHoverEffect {
        HighlightHoverEffect()
    }
}

@available(OpenSwiftUI_v6_0, *)
extension CustomHoverEffect where Self == EmptyHoverEffect {
    /// A hover effect that produces no visual change.
    public static var empty: EmptyHoverEffect {
        EmptyHoverEffect()
    }
}

// MARK: - HoverEffect

/// An effect applied when the pointer hovers over a view.
@available(OpenSwiftUI_v1_4, *)
public struct HoverEffect: Sendable {
    package enum Kind: Hashable, Sendable {
        case automatic
        case highlight
        case lift
    }

    package let kind: Kind

    private init(kind: Kind) {
        self.kind = kind
    }

    /// Selects a hover effect automatically based on context.
    public static var automatic: HoverEffect {
        HoverEffect(kind: .automatic)
    }

    /// Highlights the view when hovered.
    public static var highlight: HoverEffect {
        HoverEffect(kind: .highlight)
    }

    /// Lifts the view when hovered.
    public static var lift: HoverEffect {
        HoverEffect(kind: .lift)
    }
}

@available(OpenSwiftUI_v6_0, *)
extension HoverEffect: CustomHoverEffect {
    public func body(content: Content) -> EmptyHoverEffect {
        content
    }
}

// MARK: - Environment & Preference Storage

@available(OpenSwiftUI_v5_0, *)
private struct IsHoverEffectDisabledKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

@available(OpenSwiftUI_v5_0, *)
extension EnvironmentValues {
    package var isHoverEffectDisabled: Bool {
        get { self[IsHoverEffectDisabledKey.self] }
        set { self[IsHoverEffectDisabledKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v1_4, *)
package struct HoverEffectEntry {
    package let isEnabled: Bool
    package let effect: Any

    package init(isEnabled: Bool, effect: Any) {
        self.isEnabled = isEnabled
        self.effect = effect
    }
}

@available(OpenSwiftUI_v1_4, *)
package struct HoverEffectPreferenceKey: HostPreferenceKey {
    package static var defaultValue: [HoverEffectEntry] { [] }

    package static func reduce(
        value: inout [HoverEffectEntry],
        nextValue: () -> [HoverEffectEntry]
    ) {
        value.append(contentsOf: nextValue())
    }
}

// GUESS: hover effects are collected in a preference and never drawn.
@available(OpenSwiftUI_v1_4, *)
nonisolated package struct HoverEffectModifier<Effect>: ViewModifier {
    package let effect: Effect
    package let isEnabled: Bool

    package init(effect: Effect, isEnabled: Bool) {
        self.effect = effect
        self.isEnabled = isEnabled
    }

    @MainActor
    package func body(content: Content) -> some View {
        content.transformPreference(HoverEffectPreferenceKey.self) { entries in
            entries.append(HoverEffectEntry(isEnabled: isEnabled, effect: effect))
        }
    }
}

// MARK: - View Modifiers

@available(OpenSwiftUI_v1_4, *)
extension View {
    /// Applies a pointer hover effect to the view.
    nonisolated public func hoverEffect(_ effect: HoverEffect = .automatic) -> some View {
        modifier(HoverEffectModifier(effect: effect, isEnabled: true))
    }
}

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Applies a custom hover effect to the view when `isEnabled` is `true`.
    nonisolated public func hoverEffect<E>(
        _ effect: E,
        isEnabled: Bool = true
    ) -> some View where E: CustomHoverEffect {
        modifier(HoverEffectModifier(effect: effect, isEnabled: isEnabled))
    }
}

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Disables hover effects for this view when `disabled` is `true`.
    nonisolated public func hoverEffectDisabled(_ disabled: Bool = true) -> some View {
        environment(\.isHoverEffectDisabled, disabled)
    }
}
