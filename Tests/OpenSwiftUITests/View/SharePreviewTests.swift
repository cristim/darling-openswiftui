// Copyright (C) 2026 Darling contributors

#if os(macOS)
import AppKit
import CoreTransferable
import Foundation
import OpenAttributeGraphShims
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct SharePreviewTests {
    @Test
    @available(OpenSwiftUI_v4_0, *)
    func sharePreviewInitializersStoreFields() {
        let textOnly = SharePreview(String("Hello"))
        #expect(textOnly.title == Text(verbatim: "Hello"))
        #expect(textOnly.title != Text("Hello"))
        #expect(textOnly.image == nil)
        #expect(textOnly.icon == nil)
        #expect(textOnly.metadata == nil)

        let keyOnly = SharePreview("Greeting")
        #expect(keyOnly.title == Text(LocalizedStringKey("Greeting")))

        let withImage = SharePreview(String("Photo"), image: "img-payload")
        #expect(withImage.title == Text(verbatim: "Photo"))
        #expect(withImage.title != Text("Photo"))
        #expect(withImage.image == "img-payload")
        #expect(withImage.icon == nil)

        let keyWithImage = SharePreview("PhotoKey", image: "img-payload")
        #expect(keyWithImage.title == Text(LocalizedStringKey("PhotoKey")))
        #expect(keyWithImage.image == "img-payload")

        let withIcon = SharePreview(Text("Doc"), icon: "icon-payload")
        #expect(withIcon.title == Text("Doc"))
        #expect(withIcon.image == nil)
        #expect(withIcon.icon == "icon-payload")

        let keyWithIcon = SharePreview("DocKey", icon: "icon-payload")
        #expect(keyWithIcon.title == Text(LocalizedStringKey("DocKey")))
        #expect(keyWithIcon.icon == "icon-payload")

        let full = SharePreview(String("Both"), image: "img", icon: "ico")
        #expect(full.title == Text(verbatim: "Both"))
        #expect(full.image == "img")
        #expect(full.icon == "ico")

        let keyFull = SharePreview("BothKey", image: "img", icon: "ico")
        #expect(keyFull.title == Text(LocalizedStringKey("BothKey")))

        let metaObj = NSObject()
        let meta = SharePreview(metadata: metaObj)
        #expect(meta.title == nil)
        #expect((meta.metadata as? NSObject) === metaObj)
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func shareLinkPreviewAndStringInitializers() {
        let url = URL(string: "https://example.com")!
        let preview = SharePreview(String("Example"), image: "thumb")

        let singleCustom = ShareLink(item: url, subject: Text("Sub"), message: Text("Msg"), preview: preview) {
            Text("Send")
        }
        #expect(Array(singleCustom.items) == [url])
        #expect(singleCustom.subject == Text("Sub"))
        #expect(singleCustom.message == Text("Msg"))

        let singleDefault = ShareLink(item: url, preview: preview)
        #expect(Array(singleDefault.items) == [url])

        let singleKeyTitled = ShareLink("Share Item", item: url, preview: preview)
        #expect(singleKeyTitled.label.title == Text(LocalizedStringKey("Share Item")))

        let dynamicTitle = "Dynamic Title"
        let singleStringTitled = ShareLink(dynamicTitle, item: url, preview: preview)
        #expect(singleStringTitled.label.title == Text(verbatim: "Dynamic Title"))

        let multiDefault = ShareLink(items: ["a", "b"]) { item in
            SharePreview(item)
        }
        #expect(multiDefault.items == ["a", "b"])

        let multiCustom = ShareLink(items: ["x"], preview: { SharePreview($0) }) {
            Text("Go")
        }
        #expect(multiCustom.items == ["x"])

        let stringLink = ShareLink(item: "hello world", subject: Text("Note"))
        #expect(Array(stringLink.items) == ["hello world"])
        #expect(stringLink.subject == Text("Note"))
        #expect(stringLink.label.title == nil)

        let stringKeyTitled = ShareLink("Share Text", item: "hello world")
        #expect(Array(stringKeyTitled.items) == ["hello world"])
        #expect(stringKeyTitled.label.title == Text(LocalizedStringKey("Share Text")))

        let stringDynTitled = ShareLink(dynamicTitle, item: "hello world")
        #expect(Array(stringDynTitled.items) == ["hello world"])
        #expect(stringDynTitled.label.title == Text(verbatim: "Dynamic Title"))
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func sharingPickerModifierStoresConfiguration() throws {
        var presented = false
        let binding = Binding(get: { presented }, set: { presented = $0 })
        let view = Color.red.sharingPicker(
            isPresented: binding,
            item: "payload",
            subject: Text("Subject"),
            message: Text("Body"),
            preview: SharePreview(String("Title"), image: "img")
        )
        let mod = try #require(
            view as? ModifiedContent<Color, SharingPickerModifier<String, String, Never>>
        )
        #expect(mod.modifier.item == "payload")
        #expect(mod.modifier.subject == Text("Subject"))
        #expect(mod.modifier.message == Text("Body"))
        #expect(mod.modifier.preview.image == "img")
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    @available(OpenSwiftUI_v4_0, *)
    func hostedSharingPickerMountsAnchorView() {
        _ = NSApplication.shared
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 100),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        defer { window.close() }
        var presented = false
        let binding = Binding(get: { presented }, set: { presented = $0 })
        let root = Color.clear.sharingPicker(
            isPresented: binding,
            item: "payload",
            preview: SharePreview("Title")
        )
        let host = NSHostingView(rootView: root)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        #expect(firstSubview(of: SharingPickerAnchorView.self, in: host) != nil)
        #expect(!presented)
    }

    private func firstSubview<T: NSView>(of type: T.Type, in root: NSView) -> T? {
        if let match = root as? T {
            return match
        }
        for child in root.subviews {
            if let match = firstSubview(of: type, in: child) {
                return match
            }
        }
        return nil
    }
}
#endif
