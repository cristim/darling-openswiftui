// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
import OpenAttributeGraphShims
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@available(OpenSwiftUI_v4_0, *)
private final class Seen {
    var sizes: [SidebarRowSize] = []
    var undoManagers: [UndoManager?] = []
}

private final class AnchorSeen {
    var names: [String] = []
    var rect: CGRect?
}

@available(OpenSwiftUI_v4_0, *)
private struct Reader: View {
    @Environment(\.sidebarRowSize) private var size
    @Environment(\.undoManager) private var undoManager
    let seen: Seen

    var body: some View {
        seen.sizes.append(size)
        seen.undoManagers.append(undoManager)
        return Color.red
    }
}

private struct NamesKey: PreferenceKey {
    static var defaultValue: (names: [String], anchor: Anchor<CGRect>?) { ([], nil) }

    static func reduce(value: inout (names: [String], anchor: Anchor<CGRect>?), nextValue: () -> (names: [String], anchor: Anchor<CGRect>?)) {
        let next = nextValue()
        value.names += next.names
        value.anchor = next.anchor ?? value.anchor
    }
}

@MainActor
private func window() -> NSWindow {
    _ = NSApplication.shared
    let window = NSWindow(
        contentRect: CGRect(x: 0, y: 0, width: 200, height: 100), styleMask: [.titled], backing: .buffered, defer: false
    )
    window.isReleasedWhenClosed = false
    return window
}

@MainActor
private func settle(_ view: NSView, until condition: () -> Bool) {
    let end = Date().addingTimeInterval(3)
    repeat {
        view.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.02))
    } while !condition() && Date() < end
}

@MainActor
@Suite(.serialized, .disabled(if: attributeGraphVendor == .oag), .tags(.aigc))
struct EnvironmentValuesAndAnchorTests {
    private func read(_ view: some View) {
        _ = NSApplication.shared
        _ = NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: 100, height: 100))
    }

    @Test
    func sidebarRowSizeIsMediumUnlessSet() {
        guard #available(OpenSwiftUI_v4_0, *) else { return }
        let plain = Seen()
        read(Reader(seen: plain))
        #expect(plain.sizes.last == .medium)

        let large = Seen()
        read(Reader(seen: large).environment(\.sidebarRowSize, .large))
        #expect(large.sizes.last == .large)
    }

    @Test
    func theUndoManagerIsThatOfTheHostingWindow() throws {
        guard #available(OpenSwiftUI_v4_0, *) else { return }
        let seen = Seen()
        read(Reader(seen: seen))
        #expect(seen.undoManagers.last == .some(nil))

        let first = window()
        let second = window()
        defer {
            first.close()
            second.close()
        }
        let host = NSHostingView(rootView: Reader(seen: seen))
        for window in [first, second] {
            let expected = try #require(window.undoManager)
            window.contentView = host
            settle(host) { seen.undoManagers.last.flatMap { $0 } === expected }
            #expect(seen.undoManagers.last.flatMap { $0 } === expected)
            window.contentView = NSView()
            host.layout()
            #expect(seen.undoManagers.last == .some(nil))
        }
        #expect(first.undoManager !== second.undoManager)
    }

    @Test
    func anAnchorTransformModifierEditsTheValueOfItsContent() {
        let seen = AnchorSeen()
        let view = Color.red
            .frame(width: 40, height: 20)
            .preference(key: NamesKey.self, value: (["inner"], nil))
            .modifier(_AnchorTransformModifier<CGRect, NamesKey>(anchor: .bounds) { value, anchor in
                value.names.append("outer")
                value.anchor = anchor
            })
            .overlayPreferenceValue(NamesKey.self) { value in
                GeometryReader { proxy -> Color in
                    seen.names = value.names
                    seen.rect = value.anchor.map { proxy[$0] }
                    return Color.clear
                }
            }
        let window = window()
        defer { window.close() }
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
        window.contentView = host
        settle(host) { seen.names.count == 2 && seen.rect != nil }
        #expect(seen.names == ["inner", "outer"])
        #expect(seen.rect?.size == CGSize(width: 40, height: 20))
    }
}
#endif
