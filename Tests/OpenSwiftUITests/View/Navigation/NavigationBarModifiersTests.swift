//
//  NavigationBarModifiersTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import Foundation
import OpenAttributeGraphShims
#endif
@testable import OpenSwiftUI
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

private func applyNavigationBarModifiers() -> (some View, some View, some View, some View, some View, some View) {
    let dynamicTitle = "Dynamic"
    let v1 = Text("Body").navigationBarBackButtonHidden()
    let v2 = Text("Body").navigationBarHidden(true)
    let v3 = Text("Body").navigationBarTitle(dynamicTitle)
    let v4 = Text("Body").navigationBarTitle("Localized")
    let v5 = Text("Body").navigationBarTitle(Text(verbatim: "Explicit"))
    let v6 = Text("Body").navigationBarItems(trailing: Text("Done"))
    return (v1, v2, v3, v4, v5, v6)
}

@Suite(.serialized, .tags(.aigc))
struct NavigationBarModifiersTests {
    @Test
    func backButtonHiddenAndBarHiddenAttachPreferences() throws {
        #expect(NavigationBarBackButtonHiddenKey.defaultValue == nil)
        #expect(NavigationBarHiddenKey.defaultValue == nil)
        #expect(NavigationBarBackButtonHiddenKey._isReadableByHost)
        #expect(NavigationBarHiddenKey._isReadableByHost)

        let (backHiddenDefault, barHidden, _, _, _, trailingFromHelper) = applyNavigationBarModifiers()

        let backMod = try #require(
            backHiddenDefault as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationBarBackButtonHiddenKey>>
        )
        #expect(backMod.modifier.value == true)

        let backVisible = Text("Body").navigationBarBackButtonHidden(false)
        let backVisibleMod = try #require(
            backVisible as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationBarBackButtonHiddenKey>>
        )
        #expect(backVisibleMod.modifier.value == false)

        let hiddenMod = try #require(
            barHidden as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationBarHiddenKey>>
        )
        #expect(hiddenMod.modifier.value == true)

        let trailingHelperMod = try #require(
            trailingFromHelper as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationBarItemsKey>>
        )
        #expect(trailingHelperMod.modifier.value?.makeTrailing != nil)

        var reducedBack: Bool? = nil
        NavigationBarBackButtonHiddenKey.reduce(value: &reducedBack) { true }
        NavigationBarBackButtonHiddenKey.reduce(value: &reducedBack) { false }
        #expect(reducedBack == true)

        var reducedBar: Bool? = nil
        NavigationBarHiddenKey.reduce(value: &reducedBar) { false }
        NavigationBarHiddenKey.reduce(value: &reducedBar) { true }
        #expect(reducedBar == false)
    }

    @Test
    func navigationBarTitleOverloadsAttachNavigationTitlePreference() throws {
        let (_, _, fromString, fromKey, fromText, _) = applyNavigationBarModifiers()

        let stringMod = try #require(
            fromString as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationTitleKey>>
        )
        #expect(stringMod.modifier.value?.title == Text(verbatim: "Dynamic"))
        #expect(stringMod.modifier.value?.title != Text("Dynamic"))

        let keyMod = try #require(
            fromKey as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationTitleKey>>
        )
        #expect(keyMod.modifier.value?.title == Text("Localized"))
        #expect(keyMod.modifier.value?.title != Text(verbatim: "Localized"))

        let textMod = try #require(
            fromText as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationTitleKey>>
        )
        #expect(textMod.modifier.value?.title == Text(verbatim: "Explicit"))
    }

    @Test
    @MainActor
    func navigationBarItemsAttachAndReduceLeadingAndTrailingViews() throws {
        #expect(NavigationBarItemsKey.defaultValue == nil)
        #expect(NavigationBarItemsKey._isReadableByHost)

        let leadingOnly = Text("Body").navigationBarItems(leading: Text("Back"))
        let leadingMod = try #require(
            leadingOnly as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationBarItemsKey>>
        )
        let leadingStorage = try #require(leadingMod.modifier.value)
        #expect(leadingStorage.makeLeading != nil)
        #expect(leadingStorage.makeTrailing == nil)
        _ = leadingStorage.makeLeading?()

        let trailingOnly = Text("Body").navigationBarItems(trailing: Text("Done"))
        let trailingMod = try #require(
            trailingOnly as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationBarItemsKey>>
        )
        let trailingStorage = try #require(trailingMod.modifier.value)
        #expect(trailingStorage.makeLeading == nil)
        #expect(trailingStorage.makeTrailing != nil)
        _ = trailingStorage.makeTrailing?()

        let both = Text("Body").navigationBarItems(leading: Text("Cancel"), trailing: Text("Save"))
        let bothMod = try #require(
            both as? ModifiedContent<Text, _PreferenceWritingModifier<NavigationBarItemsKey>>
        )
        let bothStorage = try #require(bothMod.modifier.value)
        #expect(bothStorage.makeLeading != nil)
        #expect(bothStorage.makeTrailing != nil)

        // Verify first-writer-wins precedence, nil preservation, and short-circuiting.
        @MainActor final class Log {
            var tags: [String] = []
        }
        let log = Log()
        let firstLeading = NavigationBarItemsStorage(
            makeLeading: { log.tags.append("L1"); return AnyView(EmptyView()) },
            makeTrailing: nil
        )
        let secondBoth = NavigationBarItemsStorage(
            makeLeading: { log.tags.append("L2"); return AnyView(EmptyView()) },
            makeTrailing: { log.tags.append("T2"); return AnyView(EmptyView()) }
        )
        var merged: NavigationBarItemsStorage? = nil
        NavigationBarItemsKey.reduce(value: &merged) { firstLeading }
        NavigationBarItemsKey.reduce(value: &merged) { nil }
        NavigationBarItemsKey.reduce(value: &merged) { secondBoth }
        var extraEvaluated = false
        NavigationBarItemsKey.reduce(value: &merged) {
            extraEvaluated = true
            return bothStorage
        }
        #expect(!extraEvaluated)
        _ = merged?.makeLeading?()
        _ = merged?.makeTrailing?()
        #expect(log.tags == ["L1", "T2"])
    }

    #if os(macOS)
    @Test(.disabled(if: attributeGraphVendor == .oag))
    @MainActor
    func navigationBarTitleUpdatesHostingWindowTitle() async throws {
        _ = NSApplication.shared
        let title = "Navigation Bar Title"
        let frame = CGRect(x: 0, y: 0, width: 240, height: 120)
        let window = NSWindow(
            contentRect: frame,
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let host = NSHostingView(rootView: Text("Content").navigationBarTitle(title))
        host.sizingOptions = []
        host.frame = frame
        window.contentView = host
        let end = Date().addingTimeInterval(3)
        while window.title != title, Date() < end {
            host.layoutSubtreeIfNeeded()
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        #expect(window.title == title)
    }
    #endif
}
