//
//  Window.swift
//  OpenSwiftUI
//
//  Status: WIP

public import OpenSwiftUICore

// MARK: - Window

/// A scene with at most one window.
///
/// Calling ``EnvironmentValues/openWindow`` with the identifier of a window
/// that is already open brings it to the front. An app whose primary scene is a
/// `Window` quits when its last window closes.
///
/// See https://developer.apple.com/documentation/swiftui/window
@available(OpenSwiftUI_v4_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct Window<Content>: Scene where Content: View {
    private let title: Text
    private let id: String
    private let content: Content

    /// The window called `id`, titled by a text.
    ///
    /// - Parameters:
    ///   - title: What the title bar says.
    ///   - id: The name to open the window by.
    ///   - content: Builds what the window shows.
    nonisolated public init(
        _ title: Text,
        id: String,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.id = id
        self.content = content()
    }

    /// The window called `id`, with a title looked up in the localizations.
    ///
    /// - Parameters:
    ///   - titleKey: The key of the title bar text.
    ///   - id: The name to open the window by.
    ///   - content: Builds what the window shows.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        id: String,
        @ViewBuilder content: () -> Content
    ) {
        self.init(Text(titleKey), id: id, content: content)
    }

    /// The window called `id`, titled by a string as it is.
    ///
    /// - Parameters:
    ///   - title: What the title bar says.
    ///   - id: The name to open the window by.
    ///   - content: Builds what the window shows.
    @_disfavoredOverload
    nonisolated public init<S>(
        _ title: S,
        id: String,
        @ViewBuilder content: () -> Content
    ) where S: StringProtocol {
        self.init(Text(title), id: id, content: content)
    }

    public var body: some Scene {
        WindowSceneList(
            configuration: WindowSceneConfiguration(
                attributes: SingleWindowConfigurationAttributes(),
                mainContent: AnyView(content),
                title: title
            ),
            id: id,
            contentType: Content.self
        )
    }
}

@available(*, unavailable)
extension Window: Sendable {}

// MARK: - SingleWindowConfigurationAttributes

struct SingleWindowConfigurationAttributes: WindowSceneConfigurationAttributes {
    func sceneListValue(
        _ configuration: WindowSceneConfiguration<Self>
    ) -> SceneList.Item.Value {
        .singleWindow(configuration)
    }
}
