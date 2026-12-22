// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
public import Foundation
public import UniformTypeIdentifiers

/// An interface that a drop target implements to follow a drag over its view and to receive the drop.
@available(OpenSwiftUI_v1_0, *)
@preconcurrency @MainActor
public protocol DropDelegate {
    /// Whether the delegate takes the drop. When false, no other method is called for this drag.
    func validateDrop(info: DropInfo) -> Bool

    /// Receives the drop and returns whether it succeeded.
    func performDrop(info: DropInfo) -> Bool

    /// Tells the delegate that a validated drag entered the view.
    func dropEntered(info: DropInfo)

    /// Proposes an operation for the drag's current position. Nil keeps the last proposal.
    func dropUpdated(info: DropInfo) -> DropProposal?

    /// Tells the delegate that the drag left the view without being dropped.
    func dropExited(info: DropInfo)
}

@available(OpenSwiftUI_v1_0, *)
extension DropDelegate {
    public func validateDrop(info: DropInfo) -> Bool { true }

    public func dropEntered(info: DropInfo) {}

    public func dropUpdated(info: DropInfo) -> DropProposal? { nil }

    public func dropExited(info: DropInfo) {}
}

/// What a drop does with the dragged items.
@available(OpenSwiftUI_v1_0, *)
public enum DropOperation: Sendable {
    case cancel
    case forbidden
    case copy
    case move
}

/// The operation a drop delegate proposes.
@available(OpenSwiftUI_v1_0, *)
public struct DropProposal: Sendable {
    public let operation: DropOperation

    public init(operation: DropOperation) {
        self.operation = operation
    }
}

/// The state of a drag over a drop target.
@available(OpenSwiftUI_v1_0, *)
public struct DropInfo {
    /// The pointer's position in the drop target, from its top left corner.
    public var location: CGPoint { point }

    private let point: CGPoint
    private let pasteboard: NSPasteboard

    init(location: CGPoint, pasteboard: NSPasteboard) {
        point = location
        self.pasteboard = pasteboard
    }

    /// Whether at least one dragged item conforms to one of the types.
    @available(OpenSwiftUI_v2_0, *)
    public func hasItemsConforming(to contentTypes: [UTType]) -> Bool {
        contents.contains { content in
            content.typeIdentifiers.contains { conforms($0, toAnyOf: contentTypes) }
        }
    }

    /// Providers for the dragged items that conform to one of the types.
    ///
    /// The pasteboard is read before this returns, because it cannot be read after the drop.
    @available(OpenSwiftUI_v2_0, *)
    public func itemProviders(for contentTypes: [UTType]) -> [NSItemProvider] {
        contents.compactMap { content in
            let matches = content.typeIdentifiers.filter { conforms($0, toAnyOf: contentTypes) }
            guard !matches.isEmpty else { return nil }
            switch content {
            case let .file(url):
                return fileProvider(url, for: contentTypes)
            case let .item(item):
                return dataProvider(item, typeIdentifiers: matches)
            }
        }
    }

    private var contents: [DropContent] {
        let items = pasteboard.pasteboardItems ?? []
        var files = items.compactMap(fileURL(of:))
        // A list of file names can name more files than there are file URL items.
        let filenames = NSPasteboard.PasteboardType(rawValue: "NSFilenamesPboardType")
        if let paths = pasteboard.propertyList(forType: filenames) as? [String], paths.count > files.count {
            files = paths.map { URL(fileURLWithPath: $0) }
        }
        return files.map(DropContent.file) + items.filter { fileURL(of: $0) == nil }.map(DropContent.item)
    }

    private func fileURL(of item: NSPasteboardItem) -> URL? {
        let type = NSPasteboard.PasteboardType(rawValue: "public.file-url")
        let string: String? = item.string(forType: type)
        // A file reference URL (file:///.file/id=...) is turned into a path URL.
        #if OPENSWIFTUI_DARLING
        return string.flatMap { NSURL(string: $0)?.filePathURL() }
        #else
        return string.flatMap { NSURL(string: $0)?.filePathURL }
        #endif
    }

    @available(OpenSwiftUI_v2_0, *)
    private func fileProvider(_ url: URL, for contentTypes: [UTType]) -> NSItemProvider {
        // Not init(contentsOf:): Darling's loads the file's contents when asked for the data of public.file-url.
        let provider = NSItemProvider()
        provider.suggestedName = url.lastPathComponent
        provider.registerDataRepresentation(forTypeIdentifier: "public.file-url", visibility: .all) { completion in
            completion(url.dataRepresentation, nil)
            return nil
        }
        // Darling's provider matches type identifiers exactly.
        let fileType = DropContent.contentType(of: url)
        let types = [fileType] + ([.data] + contentTypes).filter { $0 != fileType && fileType.conforms(to: $0) }
        for type in types {
            provider.registerItem(forTypeIdentifier: type.identifier) { completion, _, _ in
                completion?(url as NSURL, nil)
            }
        }
        return provider
    }

    private func dataProvider(_ item: NSPasteboardItem, typeIdentifiers: [String]) -> NSItemProvider? {
        var provider: NSItemProvider?
        for identifier in typeIdentifiers {
            let read: Data? = item.data(forType: NSPasteboard.PasteboardType(rawValue: identifier))
            guard let data = read else { continue }
            if let provider {
                provider.registerItem(forTypeIdentifier: identifier) { completion, _, _ in
                    completion?(data as NSData, nil)
                }
            } else {
                provider = NSItemProvider(item: data as NSData, typeIdentifier: identifier)
            }
        }
        return provider
    }

    @available(OpenSwiftUI_v2_0, *)
    private func conforms(_ identifier: String, toAnyOf contentTypes: [UTType]) -> Bool {
        let type = UTType(identifier)
        return contentTypes.contains { $0.identifier == identifier || type?.conforms(to: $0) == true }
    }
}

/// One dragged thing: a file, or a pasteboard item that is not one.
private enum DropContent {
    case file(URL)
    case item(NSPasteboardItem)

    @available(OpenSwiftUI_v2_0, *)
    var typeIdentifiers: [String] {
        switch self {
        case let .file(url):
            ["public.file-url", Self.contentType(of: url).identifier]
        case let .item(item):
            // Imported without nullability from Darling's header.
            (item.types as [NSPasteboard.PasteboardType]).map(\.rawValue)
        }
    }

    @available(OpenSwiftUI_v2_0, *)
    static func contentType(of url: URL) -> UTType {
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue {
            return .folder
        }
        return UTType(filenameExtension: url.pathExtension) ?? .data
    }
}

/// Turns the events of one drop target's drags into calls of its delegate.
@available(OpenSwiftUI_v2_0, *)
@MainActor
final class DropDispatcher {
    var types: [UTType]
    var delegate: any DropDelegate
    // True from a validated entry until the drop or the exit.
    private var isInside = false
    private var proposal: DropProposal?

    init(types: [UTType], delegate: any DropDelegate) {
        self.types = types
        self.delegate = delegate
    }

    /// The pasteboard types to register for. A dragged file is offered as a file URL, whatever its content.
    static func draggedTypes(for types: [UTType]) -> [String] {
        types.map(\.identifier) + ["public.file-url"]
    }

    func entered(_ info: DropInfo) -> DropOperation {
        proposal = nil
        isInside = info.hasItemsConforming(to: types) && delegate.validateDrop(info: info)
        guard isInside else { return .cancel }
        delegate.dropEntered(info: info)
        return updated(info)
    }

    func updated(_ info: DropInfo) -> DropOperation {
        guard isInside else { return .cancel }
        proposal = delegate.dropUpdated(info: info) ?? proposal
        return proposal?.operation ?? .copy
    }

    func exited(_ info: DropInfo) {
        guard isInside else { return }
        isInside = false
        delegate.dropExited(info: info)
    }

    func perform(_ info: DropInfo) -> Bool {
        switch proposal?.operation ?? .copy {
        case .copy, .move:
            guard isInside else { return false }
            isInside = false
            return delegate.performDrop(info: info)
        case .cancel, .forbidden:
            return false
        }
    }
}
#endif
