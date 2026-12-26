//
//  AlertErrorMessageTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import Foundation
import OpenSwiftUI
import Testing

@MainActor
private func subviews<T: NSView>(of type: T.Type, in view: NSView) -> [T] {
    ((view as? T).map { [$0] } ?? []) + view.subviews.flatMap { subviews(of: type, in: $0) }
}

private struct SaveError: LocalizedError {
    let file: String

    var errorDescription: String? { "The file could not be saved." }
}

@MainActor
struct AlertErrorMessageTests {
    // Mutation: drop the message, or build it or the actions without the error.
    @Test
    func buildsTheActionsAndTheMessageFromTheError() async throws {
        var isPresented = true
        var retried: [String] = []
        let presented = Binding(get: { isPresented }, set: { isPresented = $0 })
        let view = Color.clear.alert(isPresented: presented, error: SaveError(file: "notes.txt")) { error in
            Button("Retry") { retried.append(error.file) }
        } message: { error in
            Text(verbatim: "Check \(error.file).")
        }
        let frame = CGRect(x: 0, y: 0, width: 400, height: 300)
        let host = NSHostingView(rootView: view)
        host.frame = frame
        let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.close() }

        // The alert comes from the main queue, which runs only while this test is suspended.
        func settle(until condition: () -> Bool) async throws {
            let end = Date().addingTimeInterval(3)
            while !condition() && Date() < end {
                host.layoutSubtreeIfNeeded()
                try await Task.sleep(nanoseconds: 20_000_000)
            }
        }

        try await settle { window.attachedSheet != nil }
        let content = try #require(window.attachedSheet?.contentView)
        let strings = subviews(of: NSTextField.self, in: content).map(\.stringValue)
        #expect(strings.contains("The file could not be saved."))
        #expect(strings.contains("Check notes.txt."))

        let button = try #require(subviews(of: NSButton.self, in: content).first { $0.title == "Retry" })
        button.performClick(nil)
        try await settle { !isPresented }
        #expect(retried == ["notes.txt"])
        #expect(!isPresented)
    }
}
#endif
