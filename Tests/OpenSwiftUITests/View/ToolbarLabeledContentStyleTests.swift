// Copyright (C) 2026 Lubos Dolezel

@testable import OpenSwiftUI
import OpenSwiftUICore
import Testing

#if os(macOS)
import AppKit
#endif

@MainActor
@Suite(.serialized)
struct ToolbarLabeledContentStyleTests {
    @Test
    func toolbarLabeledContentStyleHasNonNeverBody() {
        #expect(ToolbarLabeledContentStyle.Body.self != Never.self)
    }

    #if os(macOS)
    @Test
    @available(macOS 13.0, *)
    func toolbarContextHidesLabelByDefault() {
        let view = LabeledContent {
            Color.red.frame(width: 24, height: 20)
        } label: {
            Color.blue.frame(width: 40, height: 20)
        }
        .styleContext(.toolbar)

        #expect(size(of: view) == CGSize(width: 24, height: 20))
    }

    @Test
    @available(macOS 15.0, *)
    func toolbarContextShowsLabelWhenVisible() {
        let view = LabeledContent {
            Color.red.frame(width: 24, height: 20)
        } label: {
            Color.blue.frame(width: 40, height: 20)
        }
        .labelsVisibility(.visible)
        .styleContext(.toolbar)

        let measured = size(of: view)
        #expect(measured.width >= 64)
        #expect(measured.height == 20)
    }

    @Test
    @available(macOS 15.0, *)
    func toolbarContextHidesLabelWhenExplicitlyHidden() {
        let explicitlyHidden = LabeledContent {
            Color.red.frame(width: 24, height: 20)
        } label: {
            Color.blue.frame(width: 40, height: 20)
        }
        .labelsVisibility(.hidden)
        .styleContext(.toolbar)

        let labelsHiddenView = LabeledContent {
            Color.red.frame(width: 24, height: 20)
        } label: {
            Color.blue.frame(width: 40, height: 20)
        }
        .labelsHidden()
        .styleContext(.toolbar)

        #expect(size(of: explicitlyHidden) == CGSize(width: 24, height: 20))
        #expect(size(of: labelsHiddenView) == CGSize(width: 24, height: 20))
    }

    @Test
    @available(macOS 15.0, *)
    func toolbarFixedSizeLabeledContentMatchesToolbarBridge() {
        let hidden = LabeledContent {
            Color.red.frame(width: 24, height: 20)
        } label: {
            Color.blue.frame(width: 40, height: 20)
        }
        .styleContext(.toolbar)
        .fixedSize()

        let visible = LabeledContent {
            Color.red.frame(width: 24, height: 20)
        } label: {
            Color.blue.frame(width: 40, height: 20)
        }
        .labelsVisibility(.visible)
        .styleContext(.toolbar)
        .fixedSize()

        #expect(size(of: hidden) == CGSize(width: 24, height: 20))
        let visibleSize = size(of: visible)
        #expect(visibleSize.width >= 64)
        #expect(visibleSize.height == 20)
    }

    private func size<Content: View>(of view: Content) -> CGSize {
        _ = NSApplication.shared
        return NSHostingController(rootView: view).sizeThatFits(in: CGSize(width: 200, height: 100))
    }
    #endif
}
