//
//  MenuButtonStyleTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
@testable import OpenSwiftUI
import Testing

@MainActor
@Suite
struct MenuButtonStyleTests {
    @Test
    func menuButtonStyleEnvironmentAndModifier() {
        var env = EnvironmentValues()
        #expect(env.menuButtonStyle is DefaultMenuButtonStyle)
        env.menuButtonStyle = PullDownMenuButtonStyle()
        #expect(env.menuButtonStyle is PullDownMenuButtonStyle)

        let view = Text("Actions").menuButtonStyle(PullDownMenuButtonStyle())
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(x: 0, y: 0, width: 200, height: 40)
        host.layoutSubtreeIfNeeded()
        #expect(host.frame.width == 200)
    }
}
#endif
