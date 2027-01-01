//
//  MenuPresentationChangedTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@available(OpenSwiftUI_v2_0, *)
private struct PassthroughMenuStyle: MenuStyle {
    func makeBody(configuration: Configuration) -> some View {
        Menu(configuration)
    }
}

@MainActor
private final class PresentationRecorder {
    var log: [String] = []
    var replacementEvents: [Bool] = []
    var popUpCalled = false
}

@MainActor
private func findMenuAnchorView(in view: NSView) -> MenuAnchorView? {
    if let anchor = view as? MenuAnchorView {
        return anchor
    }
    for subview in view.subviews {
        if let found = findMenuAnchorView(in: subview) {
            return found
        }
    }
    return nil
}

@MainActor
private func makeLeftMouseDownEvent(in window: NSWindow, at location: NSPoint) throws -> NSEvent {
    try #require(
        NSEvent.mouseEvent(
            with: .leftMouseDown,
            location: location,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: window.windowNumber,
            context: nil,
            eventNumber: 1,
            clickCount: 1,
            pressure: 1
        )
    )
}

@MainActor
@Suite(.serialized, .tags(.aigc))
struct MenuPresentationChangedTests {
    @Test
    @available(OpenSwiftUI_v3_0, *)
    func menuMouseDownFiresPresentationLifecycleInOrderAndPairsOnSwap() throws {
        _ = NSApplication.shared

        let recorder = PresentationRecorder()
        let menu = Menu(onPresentationChanged: { presented in
            MainActor.assumeIsolated {
                recorder.log.append(presented ? "true" : "false")
            }
        }) {
            Button("Action") {}
        } label: {
            Text("Options")
        }

        let frame = CGRect(x: 0, y: 0, width: 120, height: 40)
        let window = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: menu)
        host.frame = frame
        window.contentView = host
        defer { window.close() }
        host.layoutSubtreeIfNeeded()

        let anchor = try #require(findMenuAnchorView(in: host))
        anchor.popUpMenu = { _, _ in
            recorder.log.append("popUp")
            // Swapping the callback while the menu is open must still deliver `false` to the original closure.
            anchor.onPresentationChanged = { presented in
                MainActor.assumeIsolated {
                    recorder.replacementEvents.append(presented)
                }
            }
            return true
        }

        let event = try makeLeftMouseDownEvent(in: window, at: NSPoint(x: 10, y: 10))
        anchor.mouseDown(with: event)

        #expect(recorder.log == ["true", "popUp", "false"])
        #expect(recorder.replacementEvents.isEmpty)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func styledMenuPreservesOnPresentationChangedOnMouseDown() throws {
        _ = NSApplication.shared

        let recorder = PresentationRecorder()
        let menu = Menu(onPresentationChanged: { presented in
            MainActor.assumeIsolated {
                recorder.log.append(presented ? "true" : "false")
            }
        }) {
            Button("Item") {}
        } label: {
            Text("Styled")
        }
        .menuStyle(PassthroughMenuStyle())

        let frame = CGRect(x: 0, y: 0, width: 120, height: 40)
        let window = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: menu)
        host.frame = frame
        window.contentView = host
        defer { window.close() }
        host.layoutSubtreeIfNeeded()

        let anchor = try #require(findMenuAnchorView(in: host))
        anchor.popUpMenu = { _, _ in
            recorder.log.append("popUp")
            return true
        }

        let event = try makeLeftMouseDownEvent(in: window, at: NSPoint(x: 10, y: 10))
        anchor.mouseDown(with: event)

        #expect(recorder.log == ["true", "popUp", "false"])
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func disabledMenuDoesNotInvokeOnPresentationChanged() throws {
        _ = NSApplication.shared

        let recorder = PresentationRecorder()
        let menu = Menu(onPresentationChanged: { presented in
            MainActor.assumeIsolated {
                recorder.log.append(presented ? "true" : "false")
            }
        }) {
            Button("Item") {}
        } label: {
            Text("Disabled")
        }
        .disabled(true)

        let frame = CGRect(x: 0, y: 0, width: 120, height: 40)
        let window = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: menu)
        host.frame = frame
        window.contentView = host
        defer { window.close() }
        host.layoutSubtreeIfNeeded()

        let anchor = try #require(findMenuAnchorView(in: host))
        anchor.popUpMenu = { _, _ in
            recorder.popUpCalled = true
            return true
        }

        let event = try makeLeftMouseDownEvent(in: window, at: NSPoint(x: 10, y: 10))
        anchor.mouseDown(with: event)

        #expect(recorder.log.isEmpty)
        #expect(!recorder.popUpCalled)
    }
}
#endif
