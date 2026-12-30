//
//  WindowSceneModifiersTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
#endif
import Foundation
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct WindowSceneModifiersTests {
    @Test
    @available(OpenSwiftUI_v6_0, *)
    func isWindowSharingIndicatorVisibleEnvironment() {
        var env = EnvironmentValues()
        #expect(env.isWindowSharingIndicatorVisible == false)
        env.isWindowSharingIndicatorVisible = true
        #expect(env.isWindowSharingIndicatorVisible == true)
    }

    #if os(macOS)
    private struct ConfiguredSceneApp: App {
        var body: some Scene {
            WindowGroup { EmptyView() }
                .restorationBehavior(.disabled)
                .defaultLaunchBehavior(.suppressed)
                .windowInsets(EdgeInsets(top: 12, leading: 8, bottom: 16, trailing: 4))
        }
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func dismissWindowActionClosesMatchingWindowSafely() {
        let env = EnvironmentValues()
        let dismiss = env.dismissWindow
        // Safe even if no matching window exists.
        dismiss(id: "nonexistent-window-id")

        _ = NSApplication.shared
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 120, height: 80),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.identifier = NSUserInterfaceItemIdentifier("dismiss-target")
        window.orderFront(nil)
        #expect(window.isVisible == true)

        dismiss(id: "dismiss-target")
        #expect(window.isVisible == false)
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func sceneModifiersForwardThroughAppGraphMakeScene() {
        let graph = AppGraph(app: ConfiguredSceneApp())
        graph.instantiate()
        #expect((graph.rootSceneList?.items.count ?? 0) == 1)
    }
    #endif

    #if !os(iOS) && !os(tvOS) && !os(watchOS) && !os(visionOS)
    @Test
    @available(OpenSwiftUI_v6_0, *)
    func windowDragGestureBodyComposes() {
        let gesture = WindowDragGesture()
        let body = gesture.body
        #expect(body is _MapGesture<DragGesture, Void>)
    }
    #endif

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func sceneRestorationLaunchAndWindowInsetsModifiers() throws {
        #expect(SceneRestorationBehavior.automatic.role == .automatic)
        #expect(SceneRestorationBehavior.disabled.role == .disabled)
        #expect(SceneRestorationBehavior.automatic.role != SceneRestorationBehavior.disabled.role)

        let restored = _EmptyScene().restorationBehavior(.disabled)
        let restoredMod = try #require(
            restored as? ModifiedContent<_EmptyScene, SceneRestorationBehaviorModifier>
        )
        #expect(restoredMod.modifier.behavior.role == .disabled)

        #if !os(iOS) && !os(tvOS) && !os(watchOS) && !os(visionOS)
        #expect(SceneLaunchBehavior.automatic.role == .automatic)
        #expect(SceneLaunchBehavior.presented.role == .presented)
        #expect(SceneLaunchBehavior.suppressed.role == .suppressed)

        let launched = _EmptyScene().defaultLaunchBehavior(.suppressed)
        let launchedMod = try #require(
            launched as? ModifiedContent<_EmptyScene, SceneLaunchBehaviorModifier>
        )
        #expect(launchedMod.modifier.behavior.role == .suppressed)
        #endif

        let insets = EdgeInsets(top: 12, leading: 8, bottom: 16, trailing: 4)
        let insetScene = _EmptyScene().windowInsets(insets)
        let insetMod = try #require(
            insetScene as? ModifiedContent<_EmptyScene, SceneWindowInsetsModifier>
        )
        #expect(insetMod.modifier.insets == insets)
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func windowResizeBehaviorAndContentShapePreferences() throws {
        #if !os(iOS) && !os(tvOS) && !os(watchOS) && !os(visionOS)
        #expect(WindowResizeBehaviorPreferenceKey._isReadableByHost == true)

        let resized = Color.red.windowResizeBehavior(.disabled)
        let resizeMod = try #require(
            resized as? ModifiedContent<Color, _PreferenceTransformModifier<WindowResizeBehaviorPreferenceKey>>
        )
        var storedResize = WindowResizeBehaviorPreferenceKey.defaultValue
        #expect(storedResize == nil)
        resizeMod.modifier.transform(&storedResize)
        #expect(storedResize?.isEnabled == false)
        WindowResizeBehaviorPreferenceKey.reduce(value: &storedResize) { nil }
        #expect(storedResize?.isEnabled == false)
        WindowResizeBehaviorPreferenceKey.reduce(value: &storedResize) { .enabled }
        #expect(storedResize?.isEnabled == true)
        #endif

        #expect(WindowContentShapeSizingBehavior.none.kind == .none)
        let rectBehavior = WindowContentShapeSizingBehavior.rect(
            size: CGSize(width: 300, height: 200),
            anchor: .topLeading
        )
        #expect(rectBehavior.kind == .rect(size: CGSize(width: 300, height: 200), anchor: .topLeading))
        let defaultAnchorBehavior = WindowContentShapeSizingBehavior.rect(size: CGSize(width: 100, height: 50))
        #expect(defaultAnchorBehavior.kind == .rect(size: CGSize(width: 100, height: 50), anchor: .center))

        #expect(WindowContentShapePreferenceKey._isReadableByHost == true)
        let shaped = Color.red.windowContentShape(Rectangle(), sizingBehavior: rectBehavior)
        let shapeMod = try #require(
            shaped as? ModifiedContent<Color, _PreferenceTransformModifier<WindowContentShapePreferenceKey>>
        )
        var storedShape = WindowContentShapePreferenceKey.defaultValue
        #expect(storedShape == nil)
        shapeMod.modifier.transform(&storedShape)
        #expect(storedShape?.shape is Rectangle)
        #expect(storedShape?.sizingBehavior.kind == rectBehavior.kind)

        WindowContentShapePreferenceKey.reduce(value: &storedShape) { nil }
        #expect(storedShape?.sizingBehavior.kind == rectBehavior.kind)
        WindowContentShapePreferenceKey.reduce(value: &storedShape) {
            WindowContentShapeEntry(shape: Circle(), sizingBehavior: .none)
        }
        #expect(storedShape?.shape is Circle)
        #expect(storedShape?.sizingBehavior.kind == .none)
    }
}
