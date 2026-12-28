// Diagnosis only, not for a pull request: which environment a row sees.
#if os(macOS)
import AppKit
@testable import OpenSwiftUI
import OpenSwiftUICore
import Testing

@MainActor
private func dump(_ name: String, _ values: EnvironmentValues) {
    print("PROBE \(name): tint \(values.tintColor.map(String.init(describing:)) ?? "nil") plist \(values.plist.description.prefix(3000))")
}

@available(macOS 14.0, *)
private struct EnvironmentProbe: View {
    let name: String
    @Environment(\.self) private var values

    var body: some View {
        dump(name, values)
        return Text(verbatim: name)
    }
}

/// Sets red on each child and, in the second half, on a stack around it.
@available(macOS 14.0, *)
private struct PlacingRoot: _VariadicView.UnaryViewRoot {
    let scrolls: Bool

    @ViewBuilder
    func body(children: _VariadicView.Children) -> some View {
        if scrolls {
            ScrollView { rows(children) }
        } else {
            rows(children)
        }
    }

    private func rows(_ children: _VariadicView.Children) -> some View {
        VStack {
            ForEach(children) { $0.environment(\.tint, AnyShapeStyle(Color.red)) }
            ForEach(children) { child in VStack { child }.environment(\.tint, AnyShapeStyle(Color.red)) }
        }
    }
}

@MainActor
@Suite(.serialized)
struct ListEnvironmentProbeTests {
    @available(macOS 14.0, *)
    private func show(_ content: some View) {
        _ = NSApplication.shared
        let frame = CGRect(x: 0, y: 0, width: 240, height: 200)
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: content)
        host.frame = frame
        window.contentView = host
        defer { window.close() }
        for _ in 0..<5 {
            host.layoutSubtreeIfNeeded()
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.05))
        }
    }

    @Test(arguments: [false, true], [false, true])
    @available(macOS 14.0, *)
    func variadicRoot(scrolls: Bool, isTinted: Bool) {
        let tree = _VariadicView.Tree(PlacingRoot(scrolls: scrolls)) {
            EnvironmentProbe(name: "variadic scrolls=\(scrolls) tinted=\(isTinted)")
        }
        if isTinted { show(tree.environment(\.tint, AnyShapeStyle(Color.green))) } else { show(tree) }
    }

    @Test(arguments: [false, true])
    @available(macOS 14.0, *)
    func list(isTinted: Bool) {
        let list = List { EnvironmentProbe(name: "list row tinted=\(isTinted)").listItemTint(.red) }
        if isTinted { show(list.environment(\.tint, AnyShapeStyle(Color.green))) } else { show(list) }
    }
}
#endif
