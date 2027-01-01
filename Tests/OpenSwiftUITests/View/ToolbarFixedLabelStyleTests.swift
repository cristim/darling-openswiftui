// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
import OpenAttributeGraphShims
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@available(OpenSwiftUI_v6_0, *)
private struct LabelledToolbar: View {
    var body: some View {
        Color.gray.toolbar {
            ToolbarItem {
                Label {
                    Color.blue.frame(width: 40, height: 20)
                } icon: {
                    Color.red.frame(width: 24, height: 20)
                }
            }
        }
    }
}

@available(OpenSwiftUI_v6_0, *)
private struct PlainApp: App {
    var body: some Scene {
        Window("Plain", id: "plain") { LabelledToolbar() }
    }
}

@available(OpenSwiftUI_v6_0, *)
private struct StyledApp: App {
    var style: ToolbarLabelStyle

    init() {
        self.init(style: .automatic)
    }

    init(style: ToolbarLabelStyle) {
        self.style = style
    }

    var body: some Scene {
        Window("Styled", id: "styled") { LabelledToolbar() }
            .windowToolbarLabelStyle(fixed: style)
    }
}

@MainActor
@Suite(.serialized, .disabled(if: attributeGraphVendor == .oag), .tags(.aigc))
struct ToolbarFixedLabelStyleTests {
    @available(OpenSwiftUI_v6_0, *)
    private func itemWidth(of app: some App) async throws -> CGFloat {
        _ = NSApplication.shared
        let graph = AppGraph(app: app)
        graph.instantiate()
        let controller = AppWindowsController(graph: graph)
        let before = Set(NSApplication.shared.windows.map(ObjectIdentifier.init))
        let item = try #require(graph.rootSceneList?.primaryItem)
        Update.ensure { controller.present(item) }
        let window = try #require(
            NSApplication.shared.windows.first { !before.contains(ObjectIdentifier($0)) }
        )
        defer { window.close() }
        let end = Date().addingTimeInterval(3)
        while window.toolbar?.items.first?.view == nil, Date() < end {
            window.contentView?.layoutSubtreeIfNeeded()
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        return try #require(window.toolbar?.items.first?.view).frame.width
    }

    @Test
    func theFixedStyleDecidesWhatTheToolbarLabelsShow() async throws {
        guard #available(OpenSwiftUI_v6_0, *) else { return }
        #expect(try await itemWidth(of: PlainApp()) == 24)
        #expect(try await itemWidth(of: StyledApp(style: .automatic)) == 24)
        #expect(try await itemWidth(of: StyledApp(style: .titleOnly)) == 40)
        #expect(try await itemWidth(of: StyledApp(style: .iconOnly)) == 24)
        #expect(try await itemWidth(of: StyledApp(style: .titleAndIcon)) >= 64)
    }
}
#endif
