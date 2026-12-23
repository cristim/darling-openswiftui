// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
@_spi(ForOpenSwiftUIOnly)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import Testing

private struct Pane: NSViewRepresentable {
    let view: NSView
    func makeNSView(context: Context) -> NSView { view }
    func updateNSView(_ view: NSView, context: Context) {}
}

@MainActor
private struct Fixture {
    let window: NSWindow
    let host: NSHostingView<AnyView>

    init(_ content: some View) {
        _ = NSApplication.shared
        let frame = CGRect(x: 0, y: 0, width: 200, height: 307)
        window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        host = NSHostingView(rootView: AnyView(content))
        host.sizingOptions = []
        window.contentView = host
        host.layoutSubtreeIfNeeded()
    }

    func frame(_ view: NSView) -> CGRect { view.convert(view.bounds, to: host) }

    func drag(from y: CGFloat, by distance: CGFloat) throws {
        host.updateViewGraph { $0.instantiateIfNeeded() }
        let recognizer = try #require(host.gestureRecognizers.first as? AppKitGestureRecognizer)
        func event(_ type: NSEvent.EventType, _ y: CGFloat, _ number: Int) throws -> NSEvent {
            try #require(NSEvent.mouseEvent(
                with: type, location: host.convert(CGPoint(x: 100, y: y), to: nil), modifierFlags: [],
                timestamp: 1 + Double(number) / 10, windowNumber: window.windowNumber, context: nil,
                eventNumber: number, clickCount: 1, pressure: 1
            ))
        }
        let down = try event(.leftMouseDown, y, 1)
        let halfway = try event(.leftMouseDragged, y + distance / 2, 2)
        let moved = try event(.leftMouseDragged, y + distance, 3)
        let up = try event(.leftMouseUp, y + distance, 4)
        Update.perform { recognizer.mouseDown(with: down) }
        for event in [halfway, moved] {
            Update.perform { recognizer.mouseDragged(with: event) }
            // The divider moves before the next event arrives.
            host.layoutSubtreeIfNeeded()
        }
        Update.perform { recognizer.mouseUp(with: up) }
        host.layoutSubtreeIfNeeded()
    }
}

@MainActor
@Suite(.serialized)
struct VSplitViewDiagnostics {
    private func trial(_ name: String, spin: Bool) throws {
        for content in ["color", "split"] {
            var log: [String] = []
            let top = NSView(), bottom = NSView()
            let view = content == "color"
                ? AnyView(Color.red.gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { log.append("changed \($0.translation.height)") }
                    .onEnded { log.append("ended \($0.translation.height)") }))
                : AnyView(VSplitView { Pane(view: top); Pane(view: bottom) })
            let fixture = Fixture(view)
            defer { fixture.window.close() }
            fixture.host.updateViewGraph { $0.instantiateIfNeeded() }
            let recognizer = try #require(fixture.host.gestureRecognizers.first as? AppKitGestureRecognizer)
            for (n, (type, y)) in [(NSEvent.EventType.leftMouseDown, 153.0), (.leftMouseDragged, 173), (.leftMouseDragged, 193), (.leftMouseUp, 193)].enumerated() {
                let event = try #require(NSEvent.mouseEvent(
                    with: type, location: fixture.host.convert(CGPoint(x: 100, y: y), to: nil), modifierFlags: [],
                    timestamp: 1 + Double(n) / 10, windowNumber: fixture.window.windowNumber, context: nil,
                    eventNumber: n + 1, clickCount: 1, pressure: 1))
                Update.perform {
                    switch type {
                    case .leftMouseDown: recognizer.mouseDown(with: event)
                    case .leftMouseUp: recognizer.mouseUp(with: event)
                    default: recognizer.mouseDragged(with: event)
                    }
                }
                let direct = "\(fixture.host.needsLayout)"
                if spin { RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05)) }
                fixture.host.layoutSubtreeIfNeeded()
                print("DIAG \(name) \(content) y=\(y) window=\(event.locationInWindow.y) state=\(recognizer.state.rawValue) needsLayout=\(direct) top=\(fixture.frame(top).height) log=\(log)")
            }
        }
    }

    @Test
    func diagnose() throws {
        try trial("plain", spin: false)
        try trial("spin", spin: true)
        try Semantics.v6.test { try trial("v6", spin: false) }
        try Semantics.v6.test { try trial("v6spin", spin: true) }
    }
}

@MainActor
@Suite(.serialized)
struct VSplitViewTests {
    @Test
    func panesShareTheHeightAndADragMovesIt() throws {
        let top = NSView(), bottom = NSView()
        let fixture = Fixture(VSplitView { Pane(view: top); Pane(view: bottom) })
        defer { fixture.window.close() }
        #expect(fixture.frame(top) == CGRect(x: 0, y: 0, width: 200, height: 150))
        #expect(fixture.frame(bottom) == CGRect(x: 0, y: 157, width: 200, height: 150))
        try fixture.drag(from: 153, by: 40)
        #expect(fixture.frame(top) == CGRect(x: 0, y: 0, width: 200, height: 190))
        #expect(fixture.frame(bottom) == CGRect(x: 0, y: 197, width: 200, height: 110))
    }

    @Test
    func aDragStopsAtTheMinimumHeight() throws {
        let top = NSView(), bottom = NSView()
        let fixture = Fixture(VSplitView {
            Pane(view: top)
            Pane(view: bottom).frame(minHeight: 100)
        })
        defer { fixture.window.close() }
        try fixture.drag(from: 153, by: 120)
        #expect(fixture.frame(top).height == 200)
        #expect(fixture.frame(bottom).height == 100)
    }

    @Test
    func limitsOfOnePaneGoToTheOthers() {
        let free = SplitPane(minimum: 0, maximum: .infinity)
        let small = SplitPane(minimum: 0, maximum: 20)
        let large = SplitPane(minimum: 80, maximum: .infinity)
        #expect([free, small, free].sharing(120, weights: [1, 1, 1]) == [50, 20, 50])
        #expect([free, large, free].sharing(120, weights: [1, 1, 1]) == [20, 80, 20])
        #expect([free, free].sharing(120, weights: [3, 1]) == [90, 30])
        #expect([large, large].sharing(120, weights: [1, 1]) == [80, 80])
        #expect([small, small].sharing(120, weights: [1, 1]) == [20, 20])
        #expect([free, free].sharing(120, weights: [0, 0]) == [60, 60])
    }

    @Test
    func movingADividerKeepsTheOtherPanes() {
        let panes = [
            SplitPane(minimum: 10, maximum: 60, height: 40),
            SplitPane(minimum: 30, maximum: .infinity, height: 50),
            SplitPane(minimum: 0, maximum: .infinity, height: 70),
        ]
        #expect(panes.movingDivider(below: 0, by: 5) == [45, 45, 70])
        #expect(panes.movingDivider(below: 0, by: 100) == [60, 30, 70])
        #expect(panes.movingDivider(below: 0, by: -100) == [10, 80, 70])
        #expect(panes.movingDivider(below: 1, by: -100) == [40, 30, 90])
    }
}
#endif
