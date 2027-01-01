// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
import Foundation
import OpenAttributeGraphShims
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

private final class Model {
    var set: ((String?, String?) -> Void)?
}

@available(macOS 11.0, *)
private struct Titled: View {
    let model: Model
    var visibility: Visibility?
    @State private var title: String? = "Root"
    @State private var subtitle: String? = "3 items"

    var body: some View {
        VStack {
            if let title {
                Color.red.preference(
                    key: NavigationTitleKey.self,
                    value: NavigationTitleStorage(title: Text(title), titleVisibility: visibility)
                )
            }
            if let subtitle {
                Color.blue.navigationSubtitle(subtitle)
            }
        }
        .onAppear { model.set = { title = $0; subtitle = $1 } }
    }
}

@available(macOS 11.0, *)
@MainActor
private struct TitleFixture {
    let window: NSWindow
    let model = Model()

    init(visibility: Visibility? = nil, hidesTitleBar: Bool = false) {
        _ = NSApplication.shared
        let frame = CGRect(x: 0, y: 0, width: 300, height: 200)
        window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.title = "Scene"
        if hidesTitleBar {
            window.titleVisibility = .hidden
        }
        let host = NSHostingView(rootView: Titled(model: model, visibility: visibility))
        host.sizingOptions = []
        host.frame = frame
        window.contentView = host
    }

    // Suspends: the title is set from the main queue.
    func settle(until condition: () -> Bool) async throws {
        let end = Date().addingTimeInterval(3)
        repeat {
            window.contentView?.layoutSubtreeIfNeeded()
            try await Task.sleep(nanoseconds: 20_000_000)
        } while !condition() && Date() < end
    }
}

@MainActor
@Suite(.serialized, .disabled(if: attributeGraphVendor == .oag), .tags(.aigc))
struct NavigationTitleTests {
    @Test
    func titleAndSubtitleFollowThePreferencesAndAreRestored() async throws {
        guard #available(macOS 11.0, *) else { return }
        let fixture = TitleFixture()
        try await fixture.settle { fixture.window.title == "Root" && fixture.window.subtitle == "3 items" }
        #expect(fixture.window.title == "Root")
        #expect(fixture.window.subtitle == "3 items")

        fixture.model.set?("Next", "4 items")
        try await fixture.settle { fixture.window.title == "Next" && fixture.window.subtitle == "4 items" }
        #expect(fixture.window.title == "Next")
        #expect(fixture.window.subtitle == "4 items")

        fixture.model.set?(nil, nil)
        try await fixture.settle { fixture.window.title == "Scene" && fixture.window.subtitle == "" }
        #expect(fixture.window.title == "Scene")
        #expect(fixture.window.subtitle == "")
    }

    @Test
    func aTextSubtitleReachesTheWindow() async throws {
        guard #available(macOS 11.0, *) else { return }
        _ = NSApplication.shared
        let frame = CGRect(x: 0, y: 0, width: 300, height: 200)
        let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let host = NSHostingView(rootView: Color.blue.navigationSubtitle(Text(verbatim: "5 items")))
        host.sizingOptions = []
        host.frame = frame
        window.contentView = host
        let end = Date().addingTimeInterval(3)
        while window.subtitle != "5 items", Date() < end {
            host.layoutSubtreeIfNeeded()
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        #expect(window.subtitle == "5 items")
    }

    @Test
    func hiddenVisibilityHidesTheTitleUntilItIsRemoved() async throws {
        guard #available(macOS 11.0, *) else { return }
        let fixture = TitleFixture(visibility: .hidden)
        try await fixture.settle { fixture.window.titleVisibility == .hidden }
        #expect(fixture.window.titleVisibility == .hidden)

        fixture.model.set?(nil, nil)
        try await fixture.settle { fixture.window.titleVisibility == .visible }
        #expect(fixture.window.titleVisibility == .visible)
    }

    @Test(arguments: [nil, Visibility.hidden])
    func aHiddenTitleBarStaysHidden(visibility: Visibility?) async throws {
        guard #available(macOS 11.0, *) else { return }
        let fixture = TitleFixture(visibility: visibility, hidesTitleBar: true)
        try await fixture.settle { fixture.window.title == "Root" }
        #expect(fixture.window.title == "Root")
        #expect(fixture.window.titleVisibility == .hidden)

        fixture.model.set?(nil, nil)
        try await fixture.settle { fixture.window.title == "Scene" }
        #expect(fixture.window.title == "Scene")
        #expect(fixture.window.titleVisibility == .hidden)
    }

    @Test
    func aLaterWritersTitleIsOverwrittenAndPutBack() {
        var stored = WindowStringOverride()
        #expect(stored.update(to: "Root", current: "Scene") == "Root")
        #expect(stored.update(to: "Root", current: "Other") == "Root")
        #expect(stored.update(to: nil, current: "Root") == "Other")
        // A value written between two of ours becomes the one to put back.
        #expect(stored.update(to: "Root", current: "Scene") == "Root")
        #expect(stored.update(to: "Next", current: "Other") == "Next")
        #expect(stored.update(to: nil, current: "Next") == "Other")
    }
}
#endif
