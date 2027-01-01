// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
import Foundation
import OpenAttributeGraphShims
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

private final class Model {
    var setCount: ((Int) -> Void)?
    var appearances = 0
}

@available(macOS 12.0, *)
private struct Rows: View {
    let model: Model
    @State private var count = 3

    var body: some View {
        List {
            Color.red
                .frame(height: 20)
                .onAppear { model.appearances += 1 }
                .badge(count)
            Color.blue.frame(height: 20).badge(0)
            Color.gray.frame(height: 20)
            Divider().accessibilityIdentifier("divider")
        }
        .listStyle(.plain)
        .onAppear { model.setCount = { count = $0 } }
    }
}

@MainActor
private func elements(in view: NSView) -> [NSAccessibilityElement] {
    func walk(_ element: Any) -> [NSAccessibilityElement] {
        guard let element = element as? NSAccessibilityElement else { return [] }
        return [element] + (element.accessibilityChildren() ?? []).flatMap(walk)
    }
    return (view.accessibilityChildren() ?? []).flatMap(walk) + view.subviews.flatMap { elements(in: $0) }
}

@MainActor
private func labels(in view: NSView) -> [String] {
    elements(in: view).compactMap { $0.accessibilityLabel() }.filter { !$0.isEmpty }
}

/// How red and how dark the pixels around each badge "3" of the hosted view are, from the top row down.
@MainActor
private func badges(of content: some View, expectedCount: Int) throws -> [(red: Int, ink: CGFloat)] {
    _ = NSApplication.shared
    let frame = CGRect(x: 0, y: 0, width: 200, height: 160)
    let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.appearance = NSAppearance(named: .aqua)
    defer { window.close() }
    let host = NSHostingView(rootView: content)
    host.frame = frame
    window.contentView = host
    let end = Date().addingTimeInterval(3)
    repeat {
        host.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.02))
    } while elements(in: host).filter { $0.accessibilityLabel() == "3" }.count < expectedCount && Date() < end
    host.layoutSubtreeIfNeeded()
    let image = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
    host.cacheDisplay(in: host.bounds, to: image)
    let scale = CGFloat(image.pixelsWide) / host.bounds.width
    let rects = elements(in: host)
        .filter { $0.accessibilityLabel() == "3" }
        .map { host.convert(window.convertFromScreen($0.accessibilityFrame()), from: nil) }
        .sorted { $0.minY < $1.minY }
    return rects.map { rect in
        let area = rect.insetBy(dx: -4, dy: 0)
        let minX = max(0, Int(area.minX * scale))
        let maxX = min(image.pixelsWide, Int(area.maxX * scale))
        let minY = max(0, Int(area.minY * scale))
        let maxY = min(image.pixelsHigh, Int(area.maxY * scale))
        guard minX < maxX, minY < maxY else { return (0, 0) }
        var red = 0
        var ink: CGFloat = 0
        for x in minX ..< maxX {
            for y in minY ..< maxY {
                guard let color = image.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                if color.redComponent > 0.6, color.greenComponent < 0.45, color.blueComponent < 0.45 {
                    red += 1
                }
                // An undrawn pixel is transparent.
                let luma = (color.redComponent + color.greenComponent + color.blueComponent) / 3
                ink += color.alphaComponent * (1 - luma)
            }
        }
        return (red, ink)
    }
}

@available(OpenSwiftUI_v5_0, *)
private struct ProminentRows: View {
    var body: some View {
        List {
            Color.clear.frame(height: 30).badge(3).badgeProminence(.increased)
            Color.clear.frame(height: 30).badge(3)
            Color.clear.frame(height: 30).badge(3).badgeProminence(.decreased)
        }
        .listStyle(.plain)
    }
}

@MainActor
@Suite(.serialized, .disabled(if: attributeGraphVendor == .oag), .tags(.aigc))
struct ListBadgeTests {
    @Test
    func theProminenceOfARowDecidesHowItsBadgeIsDrawn() throws {
        guard #available(OpenSwiftUI_v5_0, *) else { return }
        let rows = try badges(of: ProminentRows(), expectedCount: 3)
        try #require(rows.count == 3)
        #expect(rows[0].red > 20)
        #expect(rows[1].red == 0 && rows[2].red == 0)
        #expect(rows[2].ink > 0 && rows[2].ink < rows[1].ink * 0.8)
    }

    @Test
    func theProminenceOfTheListReachesItsBadges() throws {
        guard #available(OpenSwiftUI_v5_0, *) else { return }
        let list = List { Color.clear.frame(height: 30).badge(3) }.listStyle(.plain)
        #expect(try badges(of: list, expectedCount: 1).map { $0.red > 20 } == [false])
        #expect(try badges(of: list.badgeProminence(.increased), expectedCount: 1).map { $0.red > 20 } == [true])
    }

    @Test
    func rowsShowNonZeroBadgesAndKeepTheirState() {
        guard #available(macOS 12.0, *) else { return }
        _ = NSApplication.shared
        let model = Model()
        let frame = CGRect(x: 0, y: 0, width: 200, height: 160)
        let window = NSWindow(contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: Rows(model: model))
        host.frame = frame
        window.contentView = host

        func settle(until expected: Set<String>) {
            let end = Date().addingTimeInterval(3)
            repeat {
                host.layoutSubtreeIfNeeded()
                RunLoop.current.run(until: Date().addingTimeInterval(0.02))
            } while Set(labels(in: host)) != expected && Date() < end
            #expect(Set(labels(in: host)) == expected)
        }

        settle(until: ["3"])
        let right = window.convertToScreen(host.convert(host.bounds, to: nil)).maxX
        let badge = elements(in: host).first { $0.accessibilityLabel() == "3" }
        let edge = badge?.accessibilityFrame().maxX ?? 0
        #expect(edge > right - 24 && edge <= right + 1)
        // A vertical divider would be narrow and tall.
        let divider = elements(in: host).first { $0.accessibilityIdentifier() == "divider" }
        let size = divider?.accessibilityFrame().size ?? .zero
        #expect(size.height > 0 && size.height <= 2 && size.width > 100)
        model.setCount?(0)
        settle(until: [])
        model.setCount?(12)
        settle(until: ["12"])
        #expect(model.appearances == 1)
    }
}
#endif
