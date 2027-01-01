//
//  DefaultScrollAnchorTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
private func scrollView(in view: NSView) -> NSScrollView? {
    (view as? NSScrollView) ?? view.subviews.lazy.compactMap { scrollView(in: $0) }.first
}

@MainActor
@Suite(.tags(.aigc))
struct DefaultScrollAnchorTests {
    private func showVertical(anchor: UnitPoint?) throws -> (NSHostingView<AnyView>, NSScrollView) {
        _ = NSApplication.shared
        let view = AnyView(
            ScrollView(.vertical) {
                VStack(spacing: 0) {
                    ForEach(0 ..< 20, id: \.self) { i in
                        Text("Row \(i)").frame(width: 100, height: 30)
                    }
                }
            }
            .defaultScrollAnchor(anchor)
            .frame(width: 120, height: 150)
        )
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(x: 0, y: 0, width: 120, height: 150)
        host.layoutSubtreeIfNeeded()
        return (host, try #require(scrollView(in: host)))
    }

    @Test
    func verticalAnchorsPositionInitialOffset() throws {
        let (hTop, svTop) = try showVertical(anchor: .top)
        let (hMid, svMid) = try showVertical(anchor: .center)
        let (hBot, svBot) = try showVertical(anchor: .bottom)
        let (hNil, svNil) = try showVertical(anchor: nil)

        let maxY = max(0, (svBot.documentView?.frame.height ?? 0) - svBot.contentView.bounds.height)
        #expect(maxY > 100)
        #expect(abs(svTop.contentView.bounds.origin.y) < 1)
        #expect(abs(svNil.contentView.bounds.origin.y) < 1)
        #expect(abs(svMid.contentView.bounds.origin.y - maxY * 0.5) < 2)
        #expect(abs(svBot.contentView.bounds.origin.y - maxY) < 2)

        // Subsequent layout after scrolling does not re-anchor over user position.
        svBot.contentView.scroll(to: CGPoint(x: 0, y: 10))
        hBot.needsLayout = true
        hBot.layoutSubtreeIfNeeded()
        #expect(abs(svBot.contentView.bounds.origin.y - 10) < 2)

        withExtendedLifetime((hTop, hMid, hBot, hNil)) {}
    }

    @Test
    func horizontalTrailingAnchorStartsAtTrailingEdge() throws {
        _ = NSApplication.shared
        let view = ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(0 ..< 10, id: \.self) { i in
                    Text("Col \(i)").frame(width: 60, height: 40)
                }
            }
        }
        .defaultScrollAnchor(.trailing)
        .frame(width: 150, height: 60)

        let host = NSHostingView(rootView: view)
        host.frame = CGRect(x: 0, y: 0, width: 150, height: 60)
        host.layoutSubtreeIfNeeded()
        let sv = try #require(scrollView(in: host))
        let maxX = max(0, (sv.documentView?.frame.width ?? 0) - sv.contentView.bounds.width)
        #expect(maxX > 100)
        #expect(abs(sv.contentView.bounds.origin.x - maxX) < 2)
        withExtendedLifetime(host) {}
    }
}
#endif
