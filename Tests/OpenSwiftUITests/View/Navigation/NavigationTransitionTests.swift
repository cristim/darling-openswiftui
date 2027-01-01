//
//  NavigationTransitionTests.swift
//  OpenSwiftUITests

import Foundation
@testable import OpenSwiftUI
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@available(OpenSwiftUI_v6_0, *)
private func makeNavigationTransitionViews(
    namespace: Namespace.ID,
    onConfigure: () -> Void
) -> (some View, some View, some View, some View) {
    let autoView = Text("Auto").navigationTransition(.automatic)
    let zoomView = Text("Detail").navigationTransition(.zoom(sourceID: "card-1", in: namespace))
    let defaultSource = Text("Source").matchedTransitionSource(id: "card-1", in: namespace)
    let styledSource = Text("Styled").matchedTransitionSource(id: 42, in: namespace) { config in
        onConfigure()
        return config
            .background(.red)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    return (autoView, zoomView, defaultSource, styledSource)
}

@Suite(.tags(.aigc))
struct NavigationTransitionTests {
    @Test
    @available(OpenSwiftUI_v6_0, *)
    func automaticAndZoomNavigationTransitionsStoreMetadata() {
        let auto: AutomaticNavigationTransition = .automatic
        #expect(type(of: auto) == AutomaticNavigationTransition.self)

        let ns = Namespace.ID(id: 1)
        let zoom: ZoomNavigationTransition = .zoom(sourceID: "item-7", in: ns)
        #expect(zoom.sourceID == AnyHashable("item-7"))
        #expect(zoom.namespace == ns)

        let intZoom: ZoomNavigationTransition = .zoom(sourceID: 99, in: ns)
        #expect(intZoom.sourceID == AnyHashable(99))
        #expect(intZoom.namespace == ns)
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func matchedTransitionSourceConfigurationResolvesChainedModifiers() {
        let empty = EmptyMatchedTransitionSourceConfiguration()
        let emptyStorage = resolveMatchedTransitionSourceStorage(empty)
        #expect(emptyStorage.backgroundColor == nil)
        #expect(emptyStorage.clipShape == nil)

        let shape = RoundedRectangle(cornerRadius: 16, style: .circular)
        let configured = empty
            .background(.blue)
            .clipShape(shape)
            .background(.green)
        let storage = resolveMatchedTransitionSourceStorage(configured)
        #expect(storage.backgroundColor == .green)
        #expect(storage.clipShape?.cornerSize == CGSize(width: 16, height: 16))
        #expect(storage.clipShape?.style == .circular)
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func viewModifiersAttachTraitsFromNonisolatedContext() throws {
        let ns = Namespace.ID(id: 7)
        var configureCalls = 0
        let (autoView, zoomView, defaultSource, styledSource) = makeNavigationTransitionViews(
            namespace: ns,
            onConfigure: { configureCalls += 1 }
        )
        #expect(configureCalls == 1)

        let autoMod = try #require(
            autoView as? ModifiedContent<Text, _TraitWritingModifier<NavigationTransitionTraitKey>>
        )
        #expect(autoMod.modifier.value is AutomaticNavigationTransition)

        let zoomMod = try #require(
            zoomView as? ModifiedContent<Text, _TraitWritingModifier<NavigationTransitionTraitKey>>
        )
        let zoom = try #require(zoomMod.modifier.value as? ZoomNavigationTransition)
        #expect(zoom.sourceID == AnyHashable("card-1"))
        #expect(zoom.namespace == ns)

        let defaultMod = try #require(
            defaultSource as? ModifiedContent<Text, _TraitWritingModifier<MatchedTransitionSourceTraitKey>>
        )
        let defaultRecord = try #require(defaultMod.modifier.value)
        #expect(defaultRecord.id == AnyHashable("card-1"))
        #expect(defaultRecord.namespace == ns)
        #expect(defaultRecord.storage.backgroundColor == nil)
        #expect(defaultRecord.storage.clipShape == nil)

        let styledMod = try #require(
            styledSource as? ModifiedContent<Text, _TraitWritingModifier<MatchedTransitionSourceTraitKey>>
        )
        let styledRecord = try #require(styledMod.modifier.value)
        #expect(styledRecord.id == AnyHashable(42))
        #expect(styledRecord.namespace == ns)
        #expect(styledRecord.storage.backgroundColor == .red)
        #expect(styledRecord.storage.clipShape?.cornerSize == CGSize(width: 12, height: 12))
        #expect(styledRecord.storage.clipShape?.style == .continuous)
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func traitKeysDefaultToNil() {
        #expect(NavigationTransitionTraitKey.defaultValue == nil)
        #expect(MatchedTransitionSourceTraitKey.defaultValue == nil)
    }
}
