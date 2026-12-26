// Copyright (C) 2026 Lubos Dolezel

public import CoreGraphics
public import OpenSwiftUICore

/// A view that arranges its child views in a line that grows vertically.
///
/// The stack takes the whole proposed width and aligns its children in it.
///
/// In a scroll view it creates its child views as they become visible, and keeps them.
/// Unlike Apple's, it does not send `onDisappear` when they scroll away.
@available(OpenSwiftUI_v2_0, *)
public struct LazyVStack<Content: View>: View {
    private let alignment: HorizontalAlignment
    private let spacing: CGFloat?
    private let content: Content

    /// Creates a vertical stack.
    ///
    /// - Parameters:
    ///   - alignment: The guide for aligning the subviews in this stack.
    ///   - spacing: The distance between adjacent subviews. If `nil`, a default distance is used.
    ///   - pinnedViews: Accepted and ignored: section headers and footers scroll with the content.
    ///   - content: The content of the stack.
    public init(
        alignment: HorizontalAlignment = .center,
        spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder content: () -> Content
    ) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = content()
    }

    @MainActor
    public var body: some View {
        LazyLinesView<VerticalStack, Content>(
            isVertical: true,
            tracks: nil,
            alignment: Alignment(horizontal: alignment, vertical: .center),
            spacing: spacing,
            content: content
        )
    }
}

@available(*, unavailable)
extension LazyVStack: Sendable {}

/// A view that arranges its child views in a line that grows horizontally.
///
/// The stack takes the whole proposed height and aligns its children in it.
///
/// In a scroll view it creates its child views as they become visible, and keeps them.
/// Unlike Apple's, it does not send `onDisappear` when they scroll away.
@available(OpenSwiftUI_v2_0, *)
public struct LazyHStack<Content: View>: View {
    private let alignment: VerticalAlignment
    private let spacing: CGFloat?
    private let content: Content

    /// Creates a horizontal stack.
    ///
    /// - Parameters:
    ///   - alignment: The guide for aligning the subviews in this stack.
    ///   - spacing: The distance between adjacent subviews. If `nil`, a default distance is used.
    ///   - pinnedViews: Accepted and ignored: section headers and footers scroll with the content.
    ///   - content: The content of the stack.
    public init(
        alignment: VerticalAlignment = .center,
        spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder content: () -> Content
    ) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = content()
    }

    @MainActor
    public var body: some View {
        LazyLinesView<HorizontalStack, Content>(
            isVertical: false,
            tracks: nil,
            alignment: Alignment(horizontal: .center, vertical: alignment),
            spacing: spacing,
            content: content
        )
    }
}

@available(*, unavailable)
extension LazyHStack: Sendable {}
