// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import Testing

@MainActor
private final class ProbeView: NSView {
    var id = 0
}

private struct Probe: NSViewRepresentable {
    let id: Int

    func makeNSView(context: Context) -> ProbeView {
        ProbeView(frame: .zero)
    }

    func updateNSView(_ view: ProbeView, context: Context) {
        view.id = id
    }
}

@MainActor
private final class RowProbeView: NSView {
    var born = 0
    var generation = 0
}

private struct RowProbe: NSViewRepresentable {
    let born: Int
    let generation: Int

    func makeNSView(context: Context) -> RowProbeView {
        RowProbeView(frame: .zero)
    }

    func updateNSView(_ view: RowProbeView, context: Context) {
        view.born = born
        view.generation = generation
    }
}

/// `born` is state: it stays the first generation for as long as the row keeps its identity.
private struct StatefulRow: View {
    let generation: Int
    @State private var born: Int

    init(generation: Int) {
        self.generation = generation
        _born = State(initialValue: generation)
    }

    var body: some View {
        RowProbe(born: born, generation: generation).frame(height: 30)
    }
}

@MainActor
private func rowProbe(in view: NSView) -> RowProbeView? {
    (view as? RowProbeView) ?? view.subviews.lazy.compactMap { rowProbe(in: $0) }.first
}

/// The number of filled layers that are one point high and as wide as a separator.
@MainActor
private func hairlines(in layer: CALayer) -> Int {
    let own = layer.bounds.height == 1 && layer.bounds.width >= 100 && layer.backgroundColor != nil ? 1 : 0
    return (layer.sublayers ?? []).reduce(own) { $0 + hairlines(in: $1) }
}

/// Shows `content` in a 200 by 200 window and returns the probes' frames from the top left corner.
@MainActor
private func probeFrames<Content: View>(_ content: Content) -> [Int: CGRect] {
    _ = NSApplication.shared
    let frame = CGRect(x: 0, y: 0, width: 200, height: 200)
    // A list without a style of its own is plain here, so that its rows start at the top.
    let host = NSHostingView(rootView: content.listStyle(.plain).frame(width: 200, height: 200))
    host.frame = frame
    let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = host
    defer { window.close() }
    host.layoutSubtreeIfNeeded()
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
    host.layoutSubtreeIfNeeded()

    var frames: [Int: CGRect] = [:]
    func visit(_ view: NSView) {
        if let probe = view as? ProbeView {
            let rect = probe.convert(probe.bounds, to: host)
            let y = host.isFlipped ? rect.minY : host.bounds.height - rect.maxY
            frames[probe.id] = CGRect(x: rect.minX, y: y, width: rect.width, height: rect.height)
        }
        view.subviews.forEach(visit)
    }
    visit(host)
    return frames
}

@MainActor
struct AppKitListRowTests {
    private let noSelection: Binding<Set<Int>>? = nil

    @Test
    func rowInsetsAddToTheMarginsOfOneRow() throws {
        let insets = EdgeInsets(top: 3, leading: 20, bottom: 7, trailing: 40)
        let frames = probeFrames(List(selection: noSelection) {
            Probe(id: 1).frame(height: 30).listRowInsets(insets)
            Probe(id: 2).frame(height: 30)
        })
        let inset = try #require(frames[1])
        let plain = try #require(frames[2])
        #expect(inset.minX - plain.minX == 20)
        #expect(plain.maxX - inset.maxX == 40)
        #expect(plain.minY - inset.maxY == 11)
        #expect(inset.minY == 3)
    }

    @Test
    func nilInsetsKeepTheMargins() throws {
        let frames = probeFrames(List(selection: noSelection) {
            Probe(id: 1).frame(height: 30).listRowInsets(nil)
            Probe(id: 2).frame(height: 30)
        })
        let first = try #require(frames[1])
        let second = try #require(frames[2])
        #expect(first.minX == second.minX && first.width == second.width)
        #expect(first.minY == 4 && second.minY == 42)
    }

    @Test
    @available(macOS 12.0, *)
    func rowsWithoutInsetsKeepTheMarginOfTheStyle() throws {
        func start<S: ListStyle>(_ style: S) throws -> CGFloat {
            let frames = probeFrames(List(selection: noSelection) {
                Probe(id: 1).frame(height: 30).listRowInsets(EdgeInsets())
            }.listStyle(style))
            return try #require(frames[1]).minX
        }
        #expect(try start(.plain) == 8)
        #expect(try start(.bordered) == 7)
        #expect(try start(.inset) == 16)
        #expect(try start(.sidebar) == 16)
    }

    @Test
    func rowsHaveAMinimumHeight() throws {
        func starts<S: ListStyle>(_ style: S, minimum: CGFloat? = nil) throws -> [CGFloat] {
            let list = List(selection: noSelection) {
                ForEach(1..<4, id: \.self) { Probe(id: $0).frame(height: 10).listRowInsets(EdgeInsets()) }
            }.listStyle(style)
            let frames = minimum.map { probeFrames(list.environment(\.defaultMinListRowHeight, $0)) } ?? probeFrames(list)
            return try (1..<4).map { try #require(frames[$0]).minY }
        }
        // The content is in the middle of a row.
        #expect(try starts(.plain) == [7, 31, 55])
        #expect(try starts(.plain, minimum: 50) == [20, 70, 120])
        #expect(try starts(.plain, minimum: 4) == [0, 10, 20])
        #expect(try starts(.inset) == [17, 41, 65])
        #expect(try starts(.automatic) == [17, 41, 65])
        let sidebar: [CGFloat] = if #available(macOS 26.0, *) { [21, 53, 85] } else { [19, 47, 75] }
        #expect(try starts(.sidebar) == sidebar)
        #expect(try starts(.sidebar, minimum: 50) == sidebar)
    }

    @Test
    @available(macOS 12.0, *)
    func sectionsHaveHeadersFootersAndGaps() throws {
        func frames<S: ListStyle>(_ style: S) -> [Int: CGRect] {
            probeFrames(List(selection: noSelection) {
                Section {
                    Probe(id: 2).frame(height: 16)
                } header: {
                    Probe(id: 1).frame(height: 14)
                } footer: {
                    Probe(id: 3).frame(height: 14)
                }
                Section { Probe(id: 4).frame(height: 16) }
                Section {} header: { Probe(id: 5).frame(height: 14) }
                Section {
                    Probe(id: 7).frame(height: 16)
                } header: {
                    Probe(id: 6).frame(height: 40)
                }
            }.listStyle(style))
        }
        func check(_ frames: [Int: CGRect], _ expected: [Int: CGFloat], _ location: SourceLocation = #_sourceLocation) {
            #expect(frames.keys.sorted() == expected.keys.sorted(), sourceLocation: location)
            for (id, y) in expected {
                // Half a point can be rounded away.
                #expect(abs((frames[id]?.minY ?? -100) - y) <= 0.5, "probe \(id)", sourceLocation: location)
            }
        }
        check(frames(.plain), [1: 7, 2: 32, 3: 59, 4: 84, 5: 111, 6: 136, 7: 184])
        check(frames(.bordered), [1: 8, 2: 33, 3: 60, 4: 105, 5: 152, 6: 197, 7: 245])
        check(frames(.inset), [1: 17, 2: 42, 3: 69, 4: 114, 5: 161, 6: 206, 7: 254])
        #expect(frames(.inset)[1]?.minX == 16)
        guard #available(macOS 26.0, *) else { return }
        // A sidebar has no footers.
        check(frames(.sidebar), [1: 12.5, 2: 37, 4: 82, 5: 121.5, 6: 151, 7: 199])
        #expect(frames(.sidebar)[1]?.minX == 14)
    }

    @Test
    @available(macOS 12.0, *)
    func gapsOfHeaderViewsAndEmptySectionsAddUp() throws {
        func starts<S: ListStyle>(_ style: S) throws -> [CGFloat] {
            let frames = probeFrames(List(selection: noSelection) {
                Probe(id: 1).frame(height: 16)
                Section {
                    Probe(id: 4).frame(height: 16)
                } header: {
                    Probe(id: 2).frame(height: 14)
                    Probe(id: 3).frame(height: 14)
                }
                Probe(id: 5).frame(height: 16)
                Section {}
                Section { Probe(id: 6).frame(height: 16) }
            }.listStyle(style))
            return try (1..<7).map { try #require(frames[$0]).minY }
        }
        #expect(try starts(.plain) == [4, 31, 59, 84, 108, 132])
        #expect(try starts(.inset) == [14, 61, 109, 134, 158, 222])
    }

    @Test
    @available(macOS 12.0, *)
    func headersAndFootersHaveASmallFont() throws {
        let frames = probeFrames(VStack(spacing: 0) {
            Text("Section").font(.subheadline.weight(.semibold)).background(Probe(id: 1))
            Text("Section").background(Probe(id: 2))
            List(selection: noSelection) {
                Section {
                    Text("Section").background(Probe(id: 3))
                } header: {
                    Text("Section").background(Probe(id: 4))
                } footer: {
                    Text("Section").background(Probe(id: 5))
                }
            }
        })
        let sizes = try (1..<6).map { try #require(frames[$0]).size }
        #expect(sizes[0] != sizes[1])
        #expect(sizes[2] == sizes[1])
        #expect(sizes[3] == sizes[0] && sizes[4] == sizes[0])
    }

    @Test
    func rowBackgroundFillsTheRowBehindItsInsets() throws {
        let frames = probeFrames(List(selection: noSelection) {
            Probe(id: 1).frame(height: 30)
                .listRowInsets(EdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 10))
                .listRowBackground(Probe(id: 2))
            Probe(id: 3).frame(height: 30).listRowBackground(nil as Probe?)
        })
        let content = try #require(frames[1])
        let background = try #require(frames[2])
        // Its own insets and the margin of every row.
        #expect(background == content.insetBy(dx: -18, dy: -5))
        #expect(frames[3]?.minY == background.maxY + 4)
    }

    @Test
    func separatorEdgesAreSetOneByOne() {
        var value = ListRowSeparatorTraitKey.defaultValue
        #expect(value == .init(top: .automatic, bottom: .automatic))
        func apply<V: View>(_ view: V) {
            let modifier = Mirror(reflecting: view).descendant("modifier", "transform")
            (modifier as? (inout ListRowSeparatorTraitKey.Value) -> Void)?(&value)
        }
        apply(Text("Row").listRowSeparator(.visible, edges: .top))
        #expect(value == .init(top: .visible, bottom: .automatic))
        apply(Text("Row").listRowSeparator(.hidden, edges: .bottom))
        #expect(value == .init(top: .visible, bottom: .hidden))
        apply(Text("Row").listRowSeparator(.automatic))
        #expect(value == .init())
    }

    @Test
    func separatorsKeepTheRowSizeAndFollowTheGuides() throws {
        let frames = probeFrames(VStack(spacing: 0) {
            ListRowSeparatorLayout(edges: [.top, .bottom]) {
                Probe(id: 1).frame(height: 30)
                    .alignmentGuide(.listRowSeparatorLeading) { _ in 25 }
                    .alignmentGuide(.listRowSeparatorTrailing) { $0.width - 5 }
                Probe(id: 2)
                Probe(id: 3)
            }
            Probe(id: 4).frame(height: 10)
        })
        let row = try #require(frames[1])
        #expect(row.width == 200 && row.height == 30)
        #expect(frames[2] == CGRect(x: 25, y: row.minY, width: 170, height: 1))
        #expect(frames[3] == CGRect(x: 25, y: row.maxY - 1, width: 170, height: 1))
        #expect(frames[4]?.minY == row.maxY)
    }

    @Test
    func separatorReachesARowAndKeepsItsState() throws {
        func content(_ generation: Int, _ separator: Visibility, _ tint: Color?) -> some View {
            List(selection: noSelection) {
                StatefulRow(generation: generation)
                    .listRowSeparator(separator, edges: .bottom)
                    .listItemTint(tint)
            }
            .frame(width: 200, height: 200)
        }
        _ = NSApplication.shared
        let frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        let host = NSHostingView(rootView: content(1, .hidden, nil))
        host.sizingOptions = []
        host.frame = frame
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.close() }

        func settle(_ generation: Int) throws -> RowProbeView {
            let end = Date(timeIntervalSinceNow: 3)
            repeat {
                host.layoutSubtreeIfNeeded()
                RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
            } while rowProbe(in: host)?.generation != generation && Date() < end
            let probe = try #require(rowProbe(in: host))
            #expect(probe.generation == generation)
            return probe
        }

        var probe = try settle(1)
        #expect(probe.born == 1)
        let layer = try #require(host.layer)
        let others = hairlines(in: layer)

        host.rootView = content(2, .visible, nil)
        probe = try settle(2)
        #expect(probe.born == 1)
        #expect(hairlines(in: layer) == others + 1)

        host.rootView = content(3, .visible, .red)
        probe = try settle(3)
        #expect(probe.born == 1)

        host.rootView = content(4, .hidden, nil)
        probe = try settle(4)
        #expect(probe.born == 1)
        #expect(hairlines(in: layer) == others)
    }
}
#endif
