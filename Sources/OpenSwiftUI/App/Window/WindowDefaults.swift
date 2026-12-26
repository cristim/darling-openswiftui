//
//  WindowDefaults.swift
//  OpenSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: DC3B6BB33515D28F933944098F93ADC2 (SwiftUI)

public import Foundation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

// MARK: - Scene + defaultPosition

@available(OpenSwiftUI_v4_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension Scene {

    /// Chooses where on the screen a window of this scene is first placed. The
    /// point of the window at `position` is put on the same unit point of the main
    /// screen's visible area. Without this modifier the window is centered.
    ///
    /// - Parameter position: The unit point to align.
    ///
    /// See https://developer.apple.com/documentation/swiftui/scene/defaultposition(_:)
    nonisolated public func defaultPosition(_ position: UnitPoint) -> some Scene {
        modifier(WindowDefaultsPropertyModifier(property: .position(position)))
    }
}

// MARK: - Scene + defaultSize

@available(OpenSwiftUI_v4_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension Scene {

    /// Sets the size that the content of a new window of this scene is first given.
    ///
    /// - Parameter size: The initial size.
    ///
    /// See https://developer.apple.com/documentation/swiftui/scene/defaultsize(_:)
    nonisolated public func defaultSize(_ size: CGSize) -> some Scene {
        defaultSize(width: size.width, height: size.height)
    }

    /// Sets the size that the content of a new window of this scene is first given.
    ///
    /// - Parameters:
    ///   - width: The initial width.
    ///   - height: The initial height.
    ///
    /// See https://developer.apple.com/documentation/swiftui/scene/defaultsize(width:height:)
    nonisolated public func defaultSize(width: CGFloat, height: CGFloat) -> some Scene {
        modifier(WindowDefaultsPropertyModifier(property: .size(CGSize(width: width, height: height))))
    }
}

// MARK: - WindowDefaultsPropertyModifier

@available(tvOS, unavailable)
@available(watchOS, unavailable)
struct WindowDefaultsPropertyModifier: PrimitiveSceneModifier {
    enum Property {
        case position(UnitPoint)
        case size(CGSize)
        case resizability(WindowResizabilityRole)
        case commandsRemoved
        case hidesTitleBar(Bool)
        case unifiedToolbarShowsTitle(Bool?)
        case level(WindowLevelRole?)
        case movableByBackground(Bool?)
        case shouldClose(() -> Bool)
    }

    var property: Property

    static func _makeScene(
        modifier: _GraphValue<Self>,
        inputs: _SceneInputs,
        body: @escaping (_Graph, _SceneInputs) -> _SceneOutputs
    ) -> _SceneOutputs {
        var outputs = body(_Graph(), inputs)
        if inputs.preferences.requiresSceneList {
            outputs.preferences.sceneList = Attribute(
                UpdateSceneList(
                    modifier: modifier.value,
                    sceneList: OptionalAttribute(outputs.preferences.sceneList)
                )
            )
        }
        return outputs
    }

    struct UpdateSceneList: Rule {
        @Attribute var modifier: WindowDefaultsPropertyModifier
        @OptionalAttribute var sceneList: SceneList?

        var value: SceneList {
            guard let sceneList else {
                return SceneList(items: [])
            }
            return SceneList(items: sceneList.items.map { item in
                var item = item
                switch modifier.property {
                case let .position(position):
                    item.defaultPosition = position
                case let .size(size):
                    item.defaultSize = size
                case let .resizability(role):
                    item.resizability = role
                case .commandsRemoved:
                    item.options.insert(.commandsRemoved)
                case let .hidesTitleBar(hidesTitleBar):
                    item.hidesTitleBar = hidesTitleBar
                case let .unifiedToolbarShowsTitle(showsTitle):
                    item.unifiedToolbarShowsTitle = showsTitle
                case let .level(level):
                    item.windowLevel = level
                case let .movableByBackground(isMovable):
                    item.isMovableByBackground = isMovable
                case let .shouldClose(shouldClose):
                    item.windowShouldClose = shouldClose
                }
                return item
            })
        }
    }
}
