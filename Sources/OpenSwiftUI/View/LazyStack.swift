// Copyright (C) 2026 Lubos Dolezel

public import OpenCoreGraphicsShims
public import OpenSwiftUICore

/// The vertical stack to use inside a scroll view: as large across as it is offered (width), with its content
/// aligned in that space.
///
/// See <https://developer.apple.com/documentation/swiftui/lazyvstack>.
///
/// Unlike Apple's, this stack creates all of its child views at once, as ``VStack`` does, so `onAppear` runs
/// for every child, on screen or not.
@available(OpenSwiftUI_v2_0, *)
public struct LazyVStack<Content: View>: View {
    private let alignment: HorizontalAlignment
    private let spacing: CGFloat?
    private let content: Content

    /// A vertical stack of the views that `content` builds.
    ///
    /// - Parameters:
    ///   - alignment: Where a child narrower or shorter than the stack sits across it.
    ///   - spacing: The gap between neighbours; `nil` leaves it to the layout.
    ///   - pinnedViews: Accepted and ignored: section headers and footers scroll with the content.
    ///   - content: Builds the children.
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
        VStack(alignment: alignment, spacing: spacing) { content }
            .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .center))
    }
}

@available(*, unavailable)
extension LazyVStack: Sendable {}

/// The horizontal stack to use inside a scroll view: as large across as it is offered (height), with its content
/// aligned in that space.
///
/// See <https://developer.apple.com/documentation/swiftui/lazyhstack>.
///
/// Unlike Apple's, this stack creates all of its child views at once, as ``HStack`` does, so `onAppear` runs
/// for every child, on screen or not.
@available(OpenSwiftUI_v2_0, *)
public struct LazyHStack<Content: View>: View {
    private let alignment: VerticalAlignment
    private let spacing: CGFloat?
    private let content: Content

    /// A horizontal stack of the views that `content` builds.
    ///
    /// - Parameters:
    ///   - alignment: Where a child narrower or shorter than the stack sits across it.
    ///   - spacing: The gap between neighbours; `nil` leaves it to the layout.
    ///   - pinnedViews: Accepted and ignored: section headers and footers scroll with the content.
    ///   - content: Builds the children.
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
        HStack(alignment: alignment, spacing: spacing) { content }
            // The frame's own text baselines are at its bottom edge, below which the text would hang.
            .frame(maxHeight: .infinity, alignment: Alignment(
                horizontal: .center,
                vertical: alignment == .top || alignment == .bottom ? alignment : .center
            ))
    }
}

@available(*, unavailable)
extension LazyHStack: Sendable {}
