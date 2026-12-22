// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
@testable import OpenSwiftUI
import Testing
import UniformTypeIdentifiers

@MainActor
private final class Recorder: DropDelegate {
    var calls: [String] = []
    var isValid = true
    var proposals: [DropProposal?] = []

    func validateDrop(info: DropInfo) -> Bool {
        calls.append("validate")
        return isValid
    }

    func performDrop(info: DropInfo) -> Bool {
        calls.append("perform")
        return true
    }

    func dropEntered(info: DropInfo) {
        calls.append("entered")
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        calls.append("updated")
        return proposals.isEmpty ? nil : proposals.removeFirst()
    }

    func dropExited(info: DropInfo) {
        calls.append("exited")
    }
}

/// Runs `body` with the drag of a file named `name`.
@MainActor
private func withDrag(of name: String, _ body: (DropInfo) throws -> Void) throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appendingPathComponent(name)
    try Data("contents".utf8).write(to: url)
    let pasteboard = NSPasteboard.withUniqueName()
    defer { pasteboard.releaseGlobally() }
    pasteboard.writeObjects([url as NSURL])
    try body(DropInfo(location: .zero, pasteboard: pasteboard))
}

@Test
@MainActor
func dropDelegateIsCalledInTheOrderOfTheDrag() throws {
    try withDrag(of: "a.txt") { info in
        let delegate = Recorder()
        let dispatcher = DropDispatcher(types: [.fileURL], delegate: delegate)
        #expect(dispatcher.entered(info) == .copy)
        _ = dispatcher.updated(info)
        dispatcher.exited(info)
        #expect(delegate.calls == ["validate", "entered", "updated", "updated", "exited"])

        delegate.calls = []
        _ = dispatcher.entered(info)
        #expect(dispatcher.perform(info))
        // AppKit ends the drag after the drop.
        dispatcher.exited(info)
        #expect(delegate.calls == ["validate", "entered", "updated", "perform"])
    }
}

@Test
@MainActor
func refusedDragGetsNoFurtherCalls() throws {
    try withDrag(of: "a.txt") { info in
        let delegate = Recorder()
        delegate.isValid = false
        let dispatcher = DropDispatcher(types: [.fileURL], delegate: delegate)
        #expect(dispatcher.entered(info) == .cancel)
        #expect(dispatcher.updated(info) == .cancel)
        #expect(!dispatcher.perform(info))
        dispatcher.exited(info)
        #expect(delegate.calls == ["validate"])
    }
}

@Test
@MainActor
func nilProposalKeepsTheLastOneAndForbiddenBlocksTheDrop() throws {
    try withDrag(of: "a.txt") { info in
        let delegate = Recorder()
        delegate.proposals = [DropProposal(operation: .move), nil, DropProposal(operation: .forbidden)]
        let dispatcher = DropDispatcher(types: [.fileURL], delegate: delegate)
        #expect(dispatcher.entered(info) == .move)
        #expect(dispatcher.updated(info) == .move)
        #expect(dispatcher.updated(info) == .forbidden)
        #expect(!dispatcher.perform(info))
        // A drop refused at release only ends the drag.
        dispatcher.exited(info)
        #expect(delegate.calls.last == "exited")
        #expect(!delegate.calls.contains("perform"))
    }
}

@Test
@MainActor
func dropIsFilteredByTheTypeOfTheFile() throws {
    try withDrag(of: "a.ttf") { info in
        #expect(info.hasItemsConforming(to: [.font]))
        #expect(info.hasItemsConforming(to: [.fileURL]))
        #expect(!info.hasItemsConforming(to: [.pdf]))
        #expect(info.itemProviders(for: [.pdf]).isEmpty)
        let delegate = Recorder()
        #expect(DropDispatcher(types: [.pdf], delegate: delegate).entered(info) == .cancel)
        #expect(delegate.calls.isEmpty)
    }
    #expect(DropDispatcher.draggedTypes(for: [.pdf]) == ["com.adobe.pdf", "public.file-url"])
}

@Test
@MainActor
func fileProviderAnswersForARequestedSupertype() throws {
    try withDrag(of: "a.ttf") { info in
        let providers = info.itemProviders(for: [.font])
        let provider = try #require(providers.first)
        #expect(providers.count == 1)
        #expect(provider.registeredTypeIdentifiers.contains("public.font"))
        #expect(provider.hasItemConformingToTypeIdentifier("public.font"))
    }
}

@Test
@MainActor
func draggedDataIsReadWhenTheProvidersAreMade() async throws {
    let pasteboard = NSPasteboard.withUniqueName()
    defer { pasteboard.releaseGlobally() }
    let item = NSPasteboardItem()
    item.setString("hello", forType: NSPasteboard.PasteboardType(rawValue: "public.utf8-plain-text"))
    pasteboard.writeObjects([item])
    let info = DropInfo(location: .zero, pasteboard: pasteboard)
    #expect(info.hasItemsConforming(to: [.plainText]))
    #expect(info.itemProviders(for: [.image]).isEmpty)
    let provider = try #require(info.itemProviders(for: [.plainText]).first)
    pasteboard.clearContents()
    let data: Data? = await withCheckedContinuation { continuation in
        _ = provider.loadDataRepresentation(forTypeIdentifier: "public.utf8-plain-text") { data, _ in
            continuation.resume(returning: data)
        }
    }
    #expect(data == Data("hello".utf8))
}

@MainActor
private func registeredViews(in view: NSView) -> [NSView] {
    (view.registeredDraggedTypes.isEmpty ? [] : [view]) + view.subviews.flatMap { registeredViews(in: $0) }
}

@Test
@MainActor
func onDropRegistersAViewThatClicksPassThrough() throws {
    let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
    let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let host = NSHostingView(rootView: Color.red.onDrop(of: [.pdf], delegate: Recorder()))
    host.frame = frame
    window.contentView = host
    defer { window.close() }
    host.layoutSubtreeIfNeeded()
    let views = registeredViews(in: host)
    let view = try #require(views.first)
    #expect(views.count == 1)
    #expect(Set(view.registeredDraggedTypes.map(\.rawValue)) == ["com.adobe.pdf", "public.file-url"])
    #expect(view.isFlipped)
    #expect(view.hitTest(NSPoint(x: view.frame.midX, y: view.frame.midY)) == nil)
    #expect(view.frame.size == frame.size)
}

@Test
@MainActor
func disabledViewTakesNoDrops() {
    let frame = CGRect(x: 0, y: 0, width: 100, height: 100)
    let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let host = NSHostingView(rootView: Color.red.onDrop(of: [.pdf], delegate: Recorder()).disabled(true))
    host.frame = frame
    window.contentView = host
    defer { window.close() }
    host.layoutSubtreeIfNeeded()
    #expect(registeredViews(in: host).isEmpty)
}
#endif
