//
//  ToolbarBarAppearanceTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

private struct CustomToolbarBody: ToolbarContent {
    var body: some ToolbarContent {
        ToolbarItem(id: "custom", placement: .bottomBar, showsByDefault: true) {
            Color.orange
        }
    }
}

@MainActor
@Suite(.disabled(if: attributeGraphVendor == .oag), .tags(.aigc))
struct ToolbarBarAppearanceTests {
    @Test
    func toolbarVisibilityAndBackgroundPreferences() {
        let root = Color.red
            .toolbar(.hidden, for: .windowToolbar, .windowToolbar)
            .toolbarVisibility(.visible, for: .navigationBar, .bottomBar)
            .toolbarBackground(.hidden, for: .windowToolbar)
            .toolbarBackground(Color.blue, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .tabBar)

        let host = NSHostingView(rootView: root)
        let appearance = Update.ensure {
            host.viewGraph.addPreference(ToolbarBarAppearancePreferenceKey.self)
            host.updateGraph()
            return host.viewGraph.preferenceValues()[ToolbarBarAppearancePreferenceKey.self].value
        }

        #expect(appearance[.windowToolbar]?.visibility == .hidden)
        #expect(appearance[.windowToolbar]?.backgroundVisibility == .hidden)
        #expect(appearance[.navigationBar]?.visibility == .visible)
        #expect(appearance[.navigationBar]?.backgroundStyle == AnyShapeStyle(Color.blue).storage)
        #expect(appearance[.bottomBar]?.visibility == .visible)
        #expect(appearance[.tabBar]?.backgroundVisibility == .visible)
    }

    @Test
    func emptyBarsDefaultsToAutomaticAndInnerWinsPerField() {
        let root = Color.red
            .toolbar(.hidden)
            .toolbarBackground(.hidden)
            .toolbarBackground(Color.green)
            .toolbar(.visible, for: .automatic)
            .toolbarBackground(.visible, for: .automatic)
            .toolbarBackground(Color.yellow, for: .automatic)

        let host = NSHostingView(rootView: root)
        let appearance = Update.ensure {
            host.viewGraph.addPreference(ToolbarBarAppearancePreferenceKey.self)
            host.updateGraph()
            return host.viewGraph.preferenceValues()[ToolbarBarAppearancePreferenceKey.self].value
        }

        #expect(appearance[.automatic]?.visibility == .hidden)
        #expect(appearance[.automatic]?.backgroundVisibility == .hidden)
        #expect(appearance[.automatic]?.backgroundStyle == AnyShapeStyle(Color.green).storage)
    }

    @Test
    func siblingVStackReductionMergesPreferences() {
        let root = VStack {
            Color.red
                .toolbar(.hidden, for: .navigationBar)
                .toolbarRole(.browser)
                .toolbar(removing: .title)
            Color.blue
                .toolbar(.visible, for: .bottomBar)
                .toolbarBackground(Color.purple, for: .navigationBar)
                .toolbarRole(.editor)
                .toolbar(removing: .sidebarToggle)
        }

        let host = NSHostingView(rootView: root)
        let (appearance, role, removed) = Update.ensure {
            host.viewGraph.addPreference(ToolbarBarAppearancePreferenceKey.self)
            host.viewGraph.addPreference(ToolbarRolePreferenceKey.self)
            host.viewGraph.addPreference(ToolbarRemovedDefaultItemsKey.self)
            host.updateGraph()
            let prefs = host.viewGraph.preferenceValues()
            return (
                prefs[ToolbarBarAppearancePreferenceKey.self].value,
                prefs[ToolbarRolePreferenceKey.self].value,
                prefs[ToolbarRemovedDefaultItemsKey.self].value
            )
        }

        #expect(appearance[.navigationBar]?.visibility == .hidden)
        #expect(appearance[.navigationBar]?.backgroundStyle == AnyShapeStyle(Color.purple).storage)
        #expect(appearance[.bottomBar]?.visibility == .visible)
        #expect(role == .browser)
        #expect(removed == [.title, .sidebarToggle])
    }

    @Test
    func toolbarRoleAndRemovingNilIsNoOp() {
        let nestedRoot = Color.red
            .toolbarRole(.browser)
            .toolbarRole(.editor)
            .toolbar(removing: .title)
            .toolbar(removing: nil)

        let host = NSHostingView(rootView: nestedRoot)
        let (role, removed) = Update.ensure {
            host.viewGraph.addPreference(ToolbarRolePreferenceKey.self)
            host.viewGraph.addPreference(ToolbarRemovedDefaultItemsKey.self)
            host.updateGraph()
            let prefs = host.viewGraph.preferenceValues()
            return (
                prefs[ToolbarRolePreferenceKey.self].value,
                prefs[ToolbarRemovedDefaultItemsKey.self].value
            )
        }
        #expect(role == .browser)
        #expect(removed == [.title])

        let nilOnlyHost = NSHostingView(rootView: Color.red.toolbar(removing: nil))
        let nilOnly = Update.ensure {
            nilOnlyHost.viewGraph.addPreference(ToolbarRemovedDefaultItemsKey.self)
            nilOnlyHost.updateGraph()
            return nilOnlyHost.viewGraph.preferenceValues()[ToolbarRemovedDefaultItemsKey.self].value
        }
        #expect(nilOnly.isEmpty)
    }

    @Test
    @available(OpenSwiftUI_v7_0, *)
    func toolbarItemPlacementsAndSharedBackgroundVisibility() {
        let placements: [ToolbarItemPlacement] = [
            .automatic, .navigation, .primaryAction, .destructiveAction, .confirmationAction,
            .secondaryAction, .status, .keyboard,
            .topBarLeading, .topBarTrailing, .navigationBarLeading, .navigationBarTrailing,
            .bottomBar, ._title,
        ]
        #expect(Set(placements).count == 14)

        let showOptional = true
        let pickFirst = false
        let composed = ToolbarContentBuilder.buildBlock(
            ToolbarItem(id: "inner", placement: .topBarLeading, showsByDefault: true) { Color.red }
                .sharedBackgroundVisibility(.visible),
            ToolbarItem(id: "outer", placement: .topBarTrailing, showsByDefault: true) { Color.blue },
            showOptional ? ToolbarItem(id: "opt", placement: .navigationBarLeading, showsByDefault: true) { Color.green } : nil,
            pickFirst
                ? _ConditionalToolbarContent<ToolbarItem<String, Color>, ToolbarItem<String, Color>>.first(
                    ToolbarItem(id: "c1", placement: .navigationBarTrailing, showsByDefault: true) { Color.yellow }
                )
                : .second(
                    ToolbarItem(id: "c2", placement: .status, showsByDefault: true) { Color.purple }
                ),
            CustomToolbarBody()
        )
        .sharedBackgroundVisibility(.hidden)

        let elements = toolbarElements(composed)
        #expect(elements.map(\.id) == ["inner", "outer", "opt", "c2", "custom"])
        #expect(elements.map(\.sharedBackgroundVisibility) == [.visible, .hidden, .hidden, .hidden, .hidden])
    }
}
#endif
