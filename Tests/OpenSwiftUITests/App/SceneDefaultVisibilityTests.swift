// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct SceneDefaultVisibilityTests {
    @available(OpenSwiftUI_v6_0, *)
    private struct HiddenFirstApp: App {
        var body: some Scene {
            Window("First", id: "first") { EmptyView() }
                .defaultVisibility(.hidden)
            Window("Second", id: "second") { EmptyView() }
                .defaultVisibility(.visible)
        }
    }

    @available(OpenSwiftUI_v6_0, *)
    private struct HiddenApp: App {
        var body: some Scene {
            Window("First", id: "first") { EmptyView() }
                .defaultVisibility(.hidden)
        }
    }

    private func list(of app: some App) throws -> SceneList {
        let graph = AppGraph(app: app)
        graph.instantiate()
        return try #require(graph.rootSceneList)
    }

    @Test
    func aHiddenSceneIsNotShownAtLaunch() throws {
        guard #available(OpenSwiftUI_v6_0, *) else { return }
        let list = try list(of: HiddenFirstApp())
        #expect(list.items.map(\.defaultVisibility) == [.hidden, .visible])
        #expect(list.primaryItem?.id == .string("second"))
        // openWindow still finds it.
        #expect(list.windowScene(id: "first") != nil)
        #expect(try self.list(of: HiddenApp()).primaryItem == nil)
    }
}
#endif
