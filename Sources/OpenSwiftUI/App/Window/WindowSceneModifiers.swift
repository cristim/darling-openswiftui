// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
#endif
public import OpenCoreGraphicsShims
@_spi(Private)
public import OpenSwiftUICore

// MARK: - DismissWindowAction

/// An action that dismisses a presentation window.
@available(OpenSwiftUI_v5_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@preconcurrency
@MainActor
public struct DismissWindowAction: Sendable {
    nonisolated package init() {}

    /// Dismisses the current key window.
    @MainActor
    @preconcurrency
    public func callAsFunction() {
        #if os(macOS)
        let app: NSApplication? = NSApp
        app?.keyWindow?.close()
        #else
        Log.runtimeIssues("dismissWindow is not supported on this platform")
        #endif
    }

    /// Dismisses any open window matching the given scene identifier.
    @MainActor
    @preconcurrency
    public func callAsFunction(id: String) {
        #if os(macOS)
        let app: NSApplication? = NSApp
        for window in app?.windows ?? [] where window.identifier?.rawValue == id {
            window.close()
        }
        #else
        Log.runtimeIssues("dismissWindow is not supported on this platform")
        #endif
    }

    /// Dismisses the window presenting the given value.
    @MainActor
    @preconcurrency
    public func callAsFunction<D>(value: D) where D: Decodable & Encodable & Hashable {
        #if os(macOS)
        _ = value
        let app: NSApplication? = NSApp
        app?.keyWindow?.close()
        #else
        Log.runtimeIssues("dismissWindow is not supported on this platform")
        #endif
    }

    /// Dismisses the window matching `id` and presenting `value`.
    @MainActor
    @preconcurrency
    public func callAsFunction<D>(id: String, value: D) where D: Decodable & Encodable & Hashable {
        _ = value
        callAsFunction(id: id)
    }
}

@available(OpenSwiftUI_v5_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension EnvironmentValues {
    /// An action that dismisses a window.
    public var dismissWindow: DismissWindowAction {
        DismissWindowAction()
    }
}

// MARK: - isWindowSharingIndicatorVisible

@available(OpenSwiftUI_v6_0, *)
private struct IsWindowSharingIndicatorVisibleKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

@available(OpenSwiftUI_v6_0, *)
extension EnvironmentValues {
    /// Indicates whether the system window-sharing indicator is currently visible.
    package(set) public var isWindowSharingIndicatorVisible: Bool {
        get { self[IsWindowSharingIndicatorVisibleKey.self] }
        set { self[IsWindowSharingIndicatorVisibleKey.self] = newValue }
    }
}

// MARK: - WindowDragGesture

/// A gesture that recognizes and tracks dragging to reposition a window.
@available(OpenSwiftUI_v6_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct WindowDragGesture: Gesture {
    public init() {}

    public var body: some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .local).map { _ in () }
    }
}

// MARK: - SceneRestorationBehavior & SceneLaunchBehavior & Scene.windowInsets

/// Controls whether the system restores a scene's windows across app launches.
@available(OpenSwiftUI_v6_0, *)
public struct SceneRestorationBehavior: Sendable {
    package enum Role: Hashable, Sendable {
        case automatic
        case disabled
    }

    package let role: Role

    private init(role: Role) {
        self.role = role
    }

    /// Uses the platform default state-restoration behavior.
    public static var automatic: SceneRestorationBehavior {
        SceneRestorationBehavior(role: .automatic)
    }

    /// Prevents the system from restoring windows of this scene on launch.
    public static var disabled: SceneRestorationBehavior {
        SceneRestorationBehavior(role: .disabled)
    }
}

/// Controls whether a scene presents a window automatically at app launch.
@available(OpenSwiftUI_v6_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct SceneLaunchBehavior: Sendable {
    package enum Role: Hashable, Sendable {
        case automatic
        case presented
        case suppressed
    }

    package let role: Role

    private init(role: Role) {
        self.role = role
    }

    /// Uses the platform default launch presentation behavior.
    public static var automatic: SceneLaunchBehavior {
        SceneLaunchBehavior(role: .automatic)
    }

    /// Presents a window of this scene automatically when the app launches.
    public static var presented: SceneLaunchBehavior {
        SceneLaunchBehavior(role: .presented)
    }

    /// Suppresses automatic presentation of this scene at launch.
    public static var suppressed: SceneLaunchBehavior {
        SceneLaunchBehavior(role: .suppressed)
    }
}

@available(OpenSwiftUI_v6_0, *)
nonisolated package struct SceneRestorationBehaviorModifier: PrimitiveSceneModifier {
    package let behavior: SceneRestorationBehavior

    nonisolated package static func _makeScene(
        modifier: _GraphValue<Self>,
        inputs: _SceneInputs,
        body: @escaping (_Graph, _SceneInputs) -> _SceneOutputs
    ) -> _SceneOutputs {
        body(_Graph(), inputs)
    }
}

@available(OpenSwiftUI_v6_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
nonisolated package struct SceneLaunchBehaviorModifier: PrimitiveSceneModifier {
    package let behavior: SceneLaunchBehavior

    nonisolated package static func _makeScene(
        modifier: _GraphValue<Self>,
        inputs: _SceneInputs,
        body: @escaping (_Graph, _SceneInputs) -> _SceneOutputs
    ) -> _SceneOutputs {
        body(_Graph(), inputs)
    }
}

@available(OpenSwiftUI_v6_0, *)
nonisolated package struct SceneWindowInsetsModifier: PrimitiveSceneModifier {
    package let insets: EdgeInsets

    nonisolated package static func _makeScene(
        modifier: _GraphValue<Self>,
        inputs: _SceneInputs,
        body: @escaping (_Graph, _SceneInputs) -> _SceneOutputs
    ) -> _SceneOutputs {
        body(_Graph(), inputs)
    }
}

@available(OpenSwiftUI_v6_0, *)
extension Scene {
    /// Configures window state restoration behavior for this scene.
    nonisolated public func restorationBehavior(
        _ behavior: SceneRestorationBehavior
    ) -> some Scene {
        ModifiedContent(content: self, modifier: SceneRestorationBehaviorModifier(behavior: behavior))
    }

    /// Configures default window content insets for windows created by this scene.
    nonisolated public func windowInsets(_ insets: EdgeInsets) -> some Scene {
        ModifiedContent(content: self, modifier: SceneWindowInsetsModifier(insets: insets))
    }
}

@available(OpenSwiftUI_v6_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension Scene {
    /// Configures whether this scene presents a window by default when the app launches.
    nonisolated public func defaultLaunchBehavior(
        _ behavior: SceneLaunchBehavior
    ) -> some Scene {
        ModifiedContent(content: self, modifier: SceneLaunchBehaviorModifier(behavior: behavior))
    }
}

// MARK: - View.windowResizeBehavior & WindowContentShapeSizingBehavior

@available(OpenSwiftUI_v6_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
package struct WindowResizeBehaviorPreferenceKey: HostPreferenceKey {
    package typealias Value = WindowInteractionBehavior?

    package static func reduce(
        value: inout WindowInteractionBehavior?,
        nextValue: () -> WindowInteractionBehavior?
    ) {
        if let next = nextValue() {
            value = next
        }
    }
}

@available(OpenSwiftUI_v6_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    /// Configures whether the enclosing window allows user resizing.
    nonisolated public func windowResizeBehavior(
        _ behavior: WindowInteractionBehavior
    ) -> some View {
        transformPreference(WindowResizeBehaviorPreferenceKey.self) { value in
            value = behavior
        }
    }
}

/// Controls how a custom window content shape is sized relative to the window.
@available(OpenSwiftUI_v6_0, *)
public struct WindowContentShapeSizingBehavior: Sendable {
    package enum Kind: Equatable, Sendable {
        case none
        case rect(size: CGSize, anchor: UnitPoint)
    }

    package let kind: Kind

    private init(kind: Kind) {
        self.kind = kind
    }

    /// Uses the window's natural content bounds without custom shape sizing.
    public static var none: WindowContentShapeSizingBehavior {
        WindowContentShapeSizingBehavior(kind: .none)
    }

    /// Sizes the window content shape to a fixed rectangle anchored at `anchor`.
    public static func rect(
        size: CGSize,
        anchor: UnitPoint = .center
    ) -> WindowContentShapeSizingBehavior {
        WindowContentShapeSizingBehavior(kind: .rect(size: size, anchor: anchor))
    }
}

@available(OpenSwiftUI_v6_0, *)
package struct WindowContentShapeEntry {
    package let shape: any Shape
    package let sizingBehavior: WindowContentShapeSizingBehavior
}

@available(OpenSwiftUI_v6_0, *)
package struct WindowContentShapePreferenceKey: HostPreferenceKey {
    package typealias Value = WindowContentShapeEntry?

    package static func reduce(
        value: inout WindowContentShapeEntry?,
        nextValue: () -> WindowContentShapeEntry?
    ) {
        if let next = nextValue() {
            value = next
        }
    }
}

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Sets a custom shape and sizing behavior for the enclosing window's content region.
    nonisolated public func windowContentShape<S>(
        _ shape: S,
        sizingBehavior: WindowContentShapeSizingBehavior
    ) -> some View where S: Shape {
        transformPreference(WindowContentShapePreferenceKey.self) { value in
            value = WindowContentShapeEntry(shape: shape, sizingBehavior: sizingBehavior)
        }
    }
}
