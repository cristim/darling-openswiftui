// Copyright (C) 2026 Lubos Dolezel

public import OpenCoreGraphicsShims
public import OpenSwiftUICore

@available(OpenSwiftUI_v7_0, *)
private struct GlassEffectContainerSpacingKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

@available(OpenSwiftUI_v7_0, *)
extension EnvironmentValues {
    package var glassEffectContainerSpacing: CGFloat? {
        get { self[GlassEffectContainerSpacingKey.self] }
        set { self[GlassEffectContainerSpacingKey.self] = newValue }
    }
}

/// A container view that groups child views participating in glass effects.
///
/// Liquid-glass rendering and morphing are not yet implemented; the container forwards
/// `content` while propagating `spacing` through the environment.
@available(OpenSwiftUI_v7_0, *)
nonisolated public struct GlassEffectContainer<Content>: View where Content: View {
    package let spacing: CGFloat?
    package let content: Content

    /// Creates a glass effect container with optional interaction spacing and content.
    public init(
        spacing: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.spacing = spacing
        self.content = content()
    }

    @MainActor
    public var body: some View {
        content.environment(\.glassEffectContainerSpacing, spacing)
    }
}
