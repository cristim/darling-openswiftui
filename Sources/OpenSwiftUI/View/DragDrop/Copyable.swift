// Copyright (C) 2026 Darling Developers

#if os(macOS)
import AppKit
public import CoreTransferable
import Dispatch
import Foundation
public import OpenSwiftUICore

@available(OpenSwiftUI_v4_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension View {
    /// Supplies transferable items to the macOS Copy command when this view is focused.
    nonisolated public func copyable<T: Transferable>(
        _ payload: @autoclosure @escaping () -> [T]
    ) -> some View {
        onCommand(#selector(InteropResponder.copy(_:))) {
            let items = payload()
            guard !items.isEmpty else { return }
            let providers = items.map { item -> NSItemProvider in
                let provider = NSItemProvider()
                provider.register(item)
                return provider
            }
            writeCopyableProviders(providers, to: .general)
        }
    }
}

private final class LoadedCopyRepresentations: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [Int: [String: Data]] = [:]

    func set(_ data: Data?, for type: String, at index: Int) {
        guard let data else { return }
        lock.lock()
        storage[index, default: [:]][type] = data
        lock.unlock()
    }

    func data(for type: String, at index: Int) -> Data? {
        lock.lock()
        defer { lock.unlock() }
        return storage[index]?[type]
    }
}

private func copyableFileURLData(_ item: Any?) -> Data? {
    if let data = item as? Data { return data }
    if let url = item as? URL { return url.dataRepresentation }
    if let nsurl = item as? NSURL { return (nsurl as URL).dataRepresentation }
    if let string = item as? String { return Data(string.utf8) }
    return nil
}

/// Loads all registered representations from `providers` in declared type order and writes them to `pasteboard`.
func writeCopyableProviders(
    _ providers: [NSItemProvider],
    to pasteboard: NSPasteboard,
    completion: (@MainActor () -> Void)? = nil
) {
    nonisolated(unsafe) let providers = providers
    nonisolated(unsafe) let pasteboard = pasteboard
    DispatchQueue.global(qos: .userInitiated).async {
        let typesByProvider: [[String]] = providers.map { provider in
            (provider.registeredTypeIdentifiers as [Any]).compactMap { $0 as? String }
        }
        let loaded = LoadedCopyRepresentations()
        let group = DispatchGroup()
        for (index, provider) in providers.enumerated() {
            for type in typesByProvider[index] {
                group.enter()
                if type == "public.file-url" {
                    // Darling's loadDataRepresentation returns file contents for file-url; loadItem yields the URL.
                    provider.loadItem(forTypeIdentifier: type, options: nil) { item, _ in
                        loaded.set(copyableFileURLData(item), for: type, at: index)
                        group.leave()
                    }
                } else {
                    _ = provider.loadDataRepresentation(forTypeIdentifier: type) { data, _ in
                        loaded.set(data, for: type, at: index)
                        group.leave()
                    }
                }
            }
        }
        group.notify(queue: .main) {
            MainActor.assumeIsolated {
                let pasteboardItems: [NSPasteboardItem] = typesByProvider.enumerated().compactMap { index, types in
                    let reps = types.compactMap { type in
                        loaded.data(for: type, at: index).map { (type: type, data: $0) }
                    }
                    guard !reps.isEmpty else { return nil }
                    let item = NSPasteboardItem()
                    for rep in reps {
                        _ = item.setData(rep.data, forType: NSPasteboard.PasteboardType(rawValue: rep.type))
                    }
                    return item
                }
                if !pasteboardItems.isEmpty {
                    pasteboard.clearContents()
                    pasteboard.writeObjects(pasteboardItems)
                }
                completion?()
            }
        }
    }
}
#endif
