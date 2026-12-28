//
//  ContainerBackgroundPlacement.swift
//  OpenSwiftUI
//
//  Written from the public SwiftUI interface.
//  Status: WIP (no container shows the backgrounds)

import OpenSwiftUICore

/// The kind of container a background is meant for.
@available(OpenSwiftUI_v5_0, *)
public struct ContainerBackgroundPlacement: Sendable, Hashable {
    private let name: String

    /// Frameworks with containers of their own, such as WidgetKit, add placements with this.
    @_spi(ForOpenSwiftUIOnly)
    public init(name: String) {
        self.name = name
    }

    @available(watchOS 10.0, *)
    @available(iOS, unavailable)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(visionOS, unavailable)
    public static let tabView = ContainerBackgroundPlacement(name: "tabView")

    @available(watchOS 10.0, iOS 18.0, *)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(visionOS, unavailable)
    public static let navigation = ContainerBackgroundPlacement(name: "navigation")

    @available(watchOS 11.0, iOS 18.0, *)
    @available(macOS, unavailable)
    @available(tvOS, unavailable)
    @available(visionOS, unavailable)
    public static let navigationSplitView = ContainerBackgroundPlacement(name: "navigationSplitView")

    @available(macOS 15.0, *)
    @available(iOS, unavailable)
    @available(tvOS, unavailable)
    @available(visionOS, unavailable)
    @available(watchOS, unavailable)
    public static let window = ContainerBackgroundPlacement(name: "window")
}

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// Gives the container this view is in a background.
    ///
    /// No container shows one yet, so the view is returned as it is.
    nonisolated public func containerBackground<S>(
        _ style: S,
        for container: ContainerBackgroundPlacement
    ) -> some View where S: ShapeStyle {
        _openSwiftUIUnimplementedWarning()
        return self
    }

    /// Gives the container this view is in a view as its background.
    ///
    /// No container shows one yet, so `content` is not called and the view is returned as it is.
    nonisolated public func containerBackground<V>(
        for container: ContainerBackgroundPlacement,
        alignment: Alignment = .center,
        @ViewBuilder content: () -> V
    ) -> some View where V: View {
        _openSwiftUIUnimplementedWarning()
        return self
    }
}
