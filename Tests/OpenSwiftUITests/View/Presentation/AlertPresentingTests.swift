//
//  AlertPresentingTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
private func subviews<T: NSView>(of type: T.Type, in view: NSView) -> [T] {
    ((view as? T).map { [$0] } ?? []) + view.subviews.flatMap { subviews(of: type, in: $0) }
}

@MainActor
@Suite(.serialized, .tags(.aigc))
struct AlertPresentingTests {
    private struct AlertPayload: Identifiable {
        let id: Int
        let detail: String
    }

    private enum TitleKind: CaseIterable {
        case key, string, text
    }

    private func makeHost<V: View>(_ view: V) -> (host: NSHostingView<V>, window: NSWindow) {
        _ = NSApplication.shared
        let frame = CGRect(x: 0, y: 0, width: 400, height: 300)
        let host = NSHostingView(rootView: view)
        host.frame = frame
        let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        return (host, window)
    }

    private func settle<V: View>(
        _ host: NSHostingView<V>,
        timeout: TimeInterval = 3,
        until condition: () -> Bool
    ) async throws {
        let end = Date().addingTimeInterval(timeout)
        while !condition() && Date() < end {
            host.layoutSubtreeIfNeeded()
            try await Task.sleep(nanoseconds: 20_000_000)
        }
    }

    @Test(arguments: TitleKind.allCases)
    @available(OpenSwiftUI_v3_0, *)
    func alertPresentingWithMessageShowsTitleMessageRunsActionAndResets(kind: TitleKind) async throws {
        var isPresented = true
        var received: String?
        let presented = Binding(get: { isPresented }, set: { isPresented = $0 })
        let payload = AlertPayload(id: 1, detail: "Detail info")
        let titleString = "Delete item?"
        let actions: (AlertPayload) -> Button<Text> = { item in
            Button("Confirm") { received = item.detail }
        }
        let message: (AlertPayload) -> Text = { item in
            Text(verbatim: item.detail)
        }
        let view = switch kind {
        case .key:
            AnyView(Color.clear.alert("Delete item?", isPresented: presented, presenting: payload, actions: actions, message: message))
        case .string:
            AnyView(Color.clear.alert(titleString, isPresented: presented, presenting: payload, actions: actions, message: message))
        case .text:
            AnyView(Color.clear.alert(Text(verbatim: titleString), isPresented: presented, presenting: payload, actions: actions, message: message))
        }
        let (host, window) = makeHost(view)
        defer { window.close() }

        try await settle(host) { window.attachedSheet != nil }
        let content = try #require(window.attachedSheet?.contentView)
        let texts = subviews(of: NSTextField.self, in: content).map(\.stringValue)
        #expect(texts.contains(titleString))
        #expect(texts.contains("Detail info"))

        let button = try #require(subviews(of: NSButton.self, in: content).first { $0.title == "Confirm" })
        button.performClick(nil)
        try await settle(host) { !isPresented }
        #expect(received == "Detail info")
        #expect(!isPresented)
    }

    @Test(arguments: TitleKind.allCases)
    @available(OpenSwiftUI_v3_0, *)
    func alertPresentingWithoutMessageShowsTitleRunsActionAndResets(kind: TitleKind) async throws {
        var isPresented = true
        var received: Int?
        let presented = Binding(get: { isPresented }, set: { isPresented = $0 })
        let payload = AlertPayload(id: 42, detail: "Unused")
        let titleString = "Proceed?"
        let actions: (AlertPayload) -> Button<Text> = { item in
            Button("Run") { received = item.id }
        }
        let view = switch kind {
        case .key:
            AnyView(Color.clear.alert("Proceed?", isPresented: presented, presenting: payload, actions: actions))
        case .string:
            AnyView(Color.clear.alert(titleString, isPresented: presented, presenting: payload, actions: actions))
        case .text:
            AnyView(Color.clear.alert(Text(verbatim: titleString), isPresented: presented, presenting: payload, actions: actions))
        }
        let (host, window) = makeHost(view)
        defer { window.close() }

        try await settle(host) { window.attachedSheet != nil }
        let content = try #require(window.attachedSheet?.contentView)
        #expect(subviews(of: NSTextField.self, in: content).map(\.stringValue).contains(titleString))

        let button = try #require(subviews(of: NSButton.self, in: content).first { $0.title == "Run" })
        button.performClick(nil)
        try await settle(host) { !isPresented }
        #expect(received == 42)
        #expect(!isPresented)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func alertPresentingNilDataDoesNotPresentAndDismissesWhenCleared() async throws {
        var isPresented = true
        var closuresCalled = 0
        let presented = Binding(get: { isPresented }, set: { isPresented = $0 })
        var data: AlertPayload? = nil

        func makeView() -> AnyView {
            AnyView(
                Color.clear.alert(
                    "Transient",
                    isPresented: presented,
                    presenting: data
                ) { _ in
                    let _ = { closuresCalled += 1 }()
                    Button("OK") {}
                } message: { item in
                    let _ = { closuresCalled += 1 }()
                    Text(verbatim: item.detail)
                }
            )
        }

        let (host, window) = makeHost(makeView())
        defer { window.close() }

        try await settle(host, timeout: 0.15) { window.attachedSheet != nil }
        #expect(window.attachedSheet == nil)
        #expect(closuresCalled == 0)

        data = AlertPayload(id: 9, detail: "Shown")
        host.rootView = makeView()
        try await settle(host) { window.attachedSheet != nil }
        #expect(window.attachedSheet != nil)

        // Clearing data to nil while isPresented stays true dismisses the active sheet.
        data = nil
        host.rootView = makeView()
        try await settle(host) { window.attachedSheet == nil }
        #expect(window.attachedSheet == nil)
    }

    @Test
    @available(OpenSwiftUI_v1_0, *)
    func alertWithItemHandlesNilAndReplacesPresentedItemByID() async throws {
        var item: AlertPayload? = nil
        var contentCalls = 0
        var tappedIDs: [Int] = []
        let binding = Binding(get: { item }, set: { item = $0 })

        func makeView() -> AnyView {
            AnyView(
                Color.clear.alert(item: binding) { payload in
                    contentCalls += 1
                    return Alert(
                        title: Text(verbatim: "Item #\(payload.id)"),
                        message: Text(verbatim: payload.detail),
                        dismissButton: .default(Text(verbatim: "OK \(payload.id)")) {
                            tappedIDs.append(payload.id)
                        }
                    )
                }
            )
        }

        let (host, window) = makeHost(makeView())
        defer { window.close() }

        // Nil item does not present or invoke content.
        try await settle(host, timeout: 0.15) { window.attachedSheet != nil }
        #expect(window.attachedSheet == nil)
        #expect(contentCalls == 0)

        // Present item 1.
        item = AlertPayload(id: 1, detail: "First")
        host.rootView = makeView()
        try await settle(host) { window.attachedSheet != nil }
        let firstContent = try #require(window.attachedSheet?.contentView)
        #expect(subviews(of: NSTextField.self, in: firstContent).map(\.stringValue).contains("Item #1"))

        // Replace directly with item 2 while item 1 is still on screen.
        item = AlertPayload(id: 2, detail: "Second")
        host.rootView = makeView()
        try await settle(host) {
            guard let content = window.attachedSheet?.contentView else { return false }
            return subviews(of: NSTextField.self, in: content).map(\.stringValue).contains("Item #2")
        }
        let secondContent = try #require(window.attachedSheet?.contentView)
        let secondTexts = subviews(of: NSTextField.self, in: secondContent).map(\.stringValue)
        #expect(secondTexts.contains("Item #2"))
        #expect(secondTexts.contains("Second"))
        #expect(item?.id == 2)

        let button = try #require(subviews(of: NSButton.self, in: secondContent).first { $0.title == "OK 2" })
        button.performClick(nil)
        try await settle(host) { item == nil }
        #expect(tappedIDs == [2])
        #expect(item == nil)
    }
}
#endif
