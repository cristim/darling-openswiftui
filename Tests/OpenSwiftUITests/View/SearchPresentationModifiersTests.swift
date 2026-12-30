//
//  SearchPresentationModifiersTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import OpenAttributeGraphShims
#endif
@_spi(ForOpenSwiftUIOnly)
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct SearchPresentationModifiersTests {
    @Test
    @available(OpenSwiftUI_v3_0, *)
    func searchFieldPlacementsAndDisplayModes() {
        #expect(SearchFieldPlacement.automatic.role == .automatic)
        #expect(SearchFieldPlacement.toolbar.role == .toolbar)
        #expect(SearchFieldPlacement.navigationBarDrawer.role == .navigationBarDrawer(.automatic))
        #expect(SearchFieldPlacement.navigationBarDrawer(displayMode: .automatic).role == .navigationBarDrawer(.automatic))
        #expect(SearchFieldPlacement.navigationBarDrawer(displayMode: .always).role == .navigationBarDrawer(.always))
        #expect(SearchFieldPlacement.NavigationBarDrawerDisplayMode.automatic.kind == .automatic)
        #expect(SearchFieldPlacement.NavigationBarDrawerDisplayMode.always.kind == .always)
        #expect(SearchFieldPlacement.toolbar.role != SearchFieldPlacement.automatic.role)
        #expect(
            SearchFieldPlacement.navigationBarDrawer(displayMode: .always).role
                != SearchFieldPlacement.navigationBarDrawer(displayMode: .automatic).role
        )
    }

    @Test
    @available(OpenSwiftUI_v5_1, *)
    func searchPresentationToolbarBehaviorWritesEnvironment() throws {
        #expect(SearchPresentationToolbarBehavior.automatic.kind == .automatic)
        #expect(SearchPresentationToolbarBehavior.avoidHidingContent.kind == .avoidHidingContent)

        var env = EnvironmentValues()
        #expect(env.searchPresentationToolbarBehavior.kind == .automatic)

        let view = Color.red.searchPresentationToolbarBehavior(.avoidHidingContent)
        let mod = try #require(
            view as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<SearchPresentationToolbarBehavior>>
        )
        #expect(mod.modifier.value.kind == .avoidHidingContent)
        env[keyPath: mod.modifier.keyPath] = mod.modifier.value
        #expect(env.searchPresentationToolbarBehavior.kind == .avoidHidingContent)

        let resetView = Color.red.searchPresentationToolbarBehavior(.automatic)
        let resetMod = try #require(
            resetView as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<SearchPresentationToolbarBehavior>>
        )
        env[keyPath: resetMod.modifier.keyPath] = resetMod.modifier.value
        #expect(env.searchPresentationToolbarBehavior.kind == .automatic)
    }

    @Test
    @available(OpenSwiftUI_v7_0, *)
    func searchToolbarBehaviorWritesEnvironment() throws {
        #expect(SearchToolbarBehavior.automatic.kind == .automatic)
        #expect(SearchToolbarBehavior.minimize.kind == .minimize)
        #expect(SearchToolbarBehavior.expandsWhenPresented.kind == .expandsWhenPresented)

        var env = EnvironmentValues()
        #expect(env.searchToolbarBehavior.kind == .automatic)

        let expanded = Color.red.searchToolbarBehavior(.expandsWhenPresented)
        let expandedMod = try #require(
            expanded as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<SearchToolbarBehavior>>
        )
        #expect(expandedMod.modifier.value.kind == .expandsWhenPresented)
        env[keyPath: expandedMod.modifier.keyPath] = expandedMod.modifier.value
        #expect(env.searchToolbarBehavior.kind == .expandsWhenPresented)

        let minimized = Color.red.searchToolbarBehavior(.minimize)
        let minimizedMod = try #require(
            minimized as? ModifiedContent<Color, _EnvironmentKeyWritingModifier<SearchToolbarBehavior>>
        )
        env[keyPath: minimizedMod.modifier.keyPath] = minimizedMod.modifier.value
        #expect(env.searchToolbarBehavior.kind == .minimize)
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func searchableIsPresentedOverloadsWrapSearchableTextModifier() throws {
        var query = "swift"
        var presented = true
        let textBinding = Binding(get: { query }, set: { query = $0 })
        let presentedBinding = Binding(get: { presented }, set: { presented = $0 })

        let optionalPromptView = Color.red.searchable(
            text: textBinding,
            isPresented: presentedBinding,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text("Find")
        )
        let optionalMod = try #require(
            optionalPromptView as? ModifiedContent<Color, SearchableTextModifier>
        )
        #expect(optionalMod.modifier.text.wrappedValue == "swift")
        #expect(optionalMod.modifier.isPresented?.wrappedValue == true)
        #expect(optionalMod.modifier.placement.role == .navigationBarDrawer(.always))
        #expect(optionalMod.modifier.prompt == Text("Find"))

        let defaultPromptView = Color.red.searchable(
            text: textBinding,
            isPresented: presentedBinding
        )
        let defaultMod = try #require(
            defaultPromptView as? ModifiedContent<Color, SearchableTextModifier>
        )
        #expect(defaultMod.modifier.placement.role == .automatic)
        #expect(defaultMod.modifier.prompt == nil)

        let stringPromptView = Color.red.searchable(
            text: textBinding,
            isPresented: presentedBinding,
            placement: .toolbar,
            prompt: Substring("Filter")
        )
        let stringMod = try #require(
            stringPromptView as? ModifiedContent<Color, SearchableTextModifier>
        )
        #expect(stringMod.modifier.placement.role == .toolbar)
        #expect(stringMod.modifier.prompt == Text(Substring("Filter")))

        let literalPromptView = Color.red.searchable(
            text: textBinding,
            isPresented: presentedBinding,
            placement: .toolbar,
            prompt: "Filter"
        )
        let literalMod = try #require(
            literalPromptView as? ModifiedContent<Color, SearchableTextModifier>
        )
        #expect(literalMod.modifier.prompt == Text(LocalizedStringKey("Filter")))
        #expect(literalMod.modifier.prompt != Text(String("Filter")))

        let localizedPromptView = Color.red.searchable(
            text: textBinding,
            isPresented: presentedBinding,
            placement: .navigationBarDrawer,
            prompt: LocalizedStringKey("SearchKey")
        )
        let localizedMod = try #require(
            localizedPromptView as? ModifiedContent<Color, SearchableTextModifier>
        )
        #expect(localizedMod.modifier.placement.role == .navigationBarDrawer(.automatic))
        #expect(localizedMod.modifier.prompt == Text(LocalizedStringKey("SearchKey")))

        presented = false
        #expect(optionalMod.modifier.isPresented?.wrappedValue == false)
    }

    #if os(macOS)
    @Test(.disabled(if: attributeGraphVendor == .oag))
    @available(OpenSwiftUI_v5_0, *)
    func searchableIsPresentedControlsToolbarSearchField() {
        let hostHidden = NSHostingView(
            rootView: Color.red.searchable(
                text: .constant("abc"),
                isPresented: .constant(false),
                placement: .toolbar,
                prompt: "Filter"
            )
        )
        let hiddenItems = Update.ensure {
            hostHidden.viewGraph.addPreference(ToolbarPreferenceKey.self)
            hostHidden.updateGraph()
            return hostHidden.viewGraph.preferenceValues()[ToolbarPreferenceKey.self].value
        }
        #expect(hiddenItems.isEmpty)

        let hostShown = NSHostingView(
            rootView: Color.red.searchable(
                text: .constant("abc"),
                isPresented: .constant(true),
                placement: .toolbar,
                prompt: "Filter"
            )
        )
        let shownItems = Update.ensure {
            hostShown.viewGraph.addPreference(ToolbarPreferenceKey.self)
            hostShown.updateGraph()
            return hostShown.viewGraph.preferenceValues()[ToolbarPreferenceKey.self].value
        }
        #expect(shownItems.count == 1)
    }
    #endif
}
