//
//  CopyableTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import CoreTransferable
import Foundation
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct CopyableTests {
    @Test
    func copyableDoesNotEvaluatePayloadEagerly() {
        var called = 0
        let view = Text("Hello").copyable({
            called += 1
            return ["one", "two"]
        }())
        _ = view
        #expect(called == 0)
    }

    @Test
    func writeCopyableProvidersWritesTransferableDataToPasteboard() async {
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let provider = NSItemProvider()
        provider.register("copied-text")

        await withCheckedContinuation { continuation in
            writeCopyableProviders([provider], to: pasteboard) {
                continuation.resume()
            }
        }
        let text = pasteboard.string(forType: .string)
        #expect(text == "copied-text")
    }
}
#endif
