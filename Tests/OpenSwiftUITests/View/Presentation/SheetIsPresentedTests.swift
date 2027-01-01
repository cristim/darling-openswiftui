//
//  SheetIsPresentedTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import Foundation
import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
private final class SheetPresentationCapture {
    var isPresented = true
    var outside: Bool?
    var inside: Bool?
}

@available(OpenSwiftUI_v3_0, *)
private struct SheetPresentationReaderView: View {
    @Environment(\.isSheetPresented) private var isSheetPresented
    let capture: SheetPresentationCapture
    let isInsideSheet: Bool

    var body: some View {
        let _ = {
            if isInsideSheet {
                capture.inside = isSheetPresented
            } else {
                capture.outside = isSheetPresented
            }
        }()
        Color.clear.frame(width: 20, height: 20)
    }
}

@MainActor
@Suite(.serialized, .tags(.aigc))
struct SheetIsPresentedTests {
    @Test
    @available(OpenSwiftUI_v3_0, *)
    func defaultIsSheetPresentedIsFalse() {
        let env = EnvironmentValues()
        #expect(env.isSheetPresented == false)
        #expect(env[keyPath: \.isSheetPresented] == false)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func isSheetPresentedIsTrueInsidePresentedSheet() async throws {
        _ = NSApplication.shared

        let capture = SheetPresentationCapture()
        let presented = Binding<Bool>(
            get: { capture.isPresented },
            set: { capture.isPresented = $0 }
        )
        let root = SheetPresentationReaderView(capture: capture, isInsideSheet: false)
            .sheet(isPresented: presented) {
                SheetPresentationReaderView(capture: capture, isInsideSheet: true)
            }

        let frame = CGRect(x: 0, y: 0, width: 80, height: 80)
        let window = NSWindow(
            contentRect: frame,
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: root)
        host.frame = frame
        window.contentView = host
        defer {
            capture.isPresented = false
            if let sheet = window.attachedSheet {
                window.endSheet(sheet)
            }
            window.close()
        }

        // Suspends: SheetHost.Anchor presents the sheet from DispatchQueue.main.async.
        let deadline = Date(timeIntervalSinceNow: 3.0)
        while capture.inside == nil && Date() < deadline {
            host.layoutSubtreeIfNeeded()
            try await Task.sleep(nanoseconds: 20_000_000)
        }

        #expect(capture.outside == false)
        #expect(capture.inside == true)
    }
}
#endif
