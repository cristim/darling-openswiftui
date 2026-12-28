//
//  OnFocusModifierTests.swift
//  OpenSwiftUITests

@_spi(Private) @testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

#if os(macOS)
import AppKit
#endif

@MainActor
@Suite(.tags(.aigc))
struct OnFocusModifierTests {
    @Test
    func listHasStackBehaviorKeepsTheView() {
        #expect(type(of: Text("a").listHasStackBehavior()) == Text.self)
    }

    #if os(macOS)
    private struct Fields: View {
        let action: (Bool) -> Void

        var body: some View {
            VStack {
                TextField("first", text: .constant("")).onFocus(action)
                TextField("second", text: .constant(""))
            }
        }
    }

    private func fields(in view: NSView) -> [NSTextField] {
        let own = (view as? NSTextField).map { $0.isEditable ? [$0] : [] } ?? []
        return own + view.subviews.flatMap { fields(in: $0) }
    }

    private func settle() async throws {
        for _ in 0 ..< 10 { try await Task.sleep(nanoseconds: 20_000_000) }
    }

    @Test
    func onFocusReportsGettingAndLosingTheFocus() async throws {
        var reported: [Bool] = []
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 100),
            styleMask: [.titled], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: Fields { reported.append($0) })
        window.makeKeyAndOrderFront(nil)
        defer { window.close() }
        try await settle()
        window.makeFirstResponder(nil)
        try await settle()
        reported = []
        let found = fields(in: try #require(window.contentView))
        try #require(found.count == 2)
        let first = try #require(found.first { $0.placeholderString == "first" })
        let second = try #require(found.first { $0.placeholderString == "second" })
        window.makeFirstResponder(first)
        try await settle()
        #expect(reported == [true])
        window.makeFirstResponder(second)
        try await settle()
        #expect(reported == [true, false])
    }
    #endif
}
