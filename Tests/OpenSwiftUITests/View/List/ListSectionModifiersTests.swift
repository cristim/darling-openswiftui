//
//  ListSectionModifiersTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@available(OpenSwiftUI_v4_0, *)
private func applySeparatorModifiers() -> (some View, some View, some View, some View) {
    let v1 = Text("Section").listSectionSeparator(.hidden)
    let v2 = Text("Section").listSectionSeparator(.visible, edges: .top)
    let v3 = Text("Row").listRowSeparatorTint(.red)
    let v4 = Text("Row").listRowSeparatorTint(nil, edges: .bottom)
    return (v1, v2, v3, v4)
}

@available(OpenSwiftUI_v7_0, *)
private func applyEdgeLengthModifiers() -> (some View, some View, some View, some View) {
    let v1 = Text("Section").listSectionMargins(.horizontal, 16)
    let v2 = Text("Section").listSectionMargins(.all, nil)
    let v3 = Text("Row").listRowInsets(.vertical, 8)
    let v4 = Text("Row").listRowInsets(.leading, nil)
    return (v1, v2, v3, v4)
}

@Suite(.tags(.aigc))
struct ListSectionModifiersTests {
    @Test
    @available(OpenSwiftUI_v4_0, *)
    func listSectionSeparatorTransformsSpecifiedEdgesOnly() throws {
        let (allHidden, topVisible, _, _) = applySeparatorModifiers()

        var value = ListSectionSeparatorTraitKey.defaultValue
        #expect(value.top == .automatic)
        #expect(value.bottom == .automatic)

        let hiddenMod = try #require(
            allHidden as? ModifiedContent<Text, TraitTransformerModifier<ListSectionSeparatorTraitKey>>
        )
        hiddenMod.modifier.transform(&value)
        #expect(value.top == .hidden)
        #expect(value.bottom == .hidden)

        let topMod = try #require(
            topVisible as? ModifiedContent<Text, TraitTransformerModifier<ListSectionSeparatorTraitKey>>
        )
        topMod.modifier.transform(&value)
        #expect(value.top == .visible)
        #expect(value.bottom == .hidden)

        let emptyEdges = Text("Section").listSectionSeparator(.automatic, edges: [])
        let emptyMod = try #require(
            emptyEdges as? ModifiedContent<Text, TraitTransformerModifier<ListSectionSeparatorTraitKey>>
        )
        emptyMod.modifier.transform(&value)
        #expect(value.top == .visible)
        #expect(value.bottom == .hidden)

        let bottomOnly = Text("Section").listSectionSeparator(.automatic, edges: .bottom)
        let bottomMod = try #require(
            bottomOnly as? ModifiedContent<Text, TraitTransformerModifier<ListSectionSeparatorTraitKey>>
        )
        bottomMod.modifier.transform(&value)
        #expect(value.top == .visible)
        #expect(value.bottom == .automatic)
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func listRowSeparatorTintTransformsAndClearsSpecifiedEdges() throws {
        let (_, _, allRed, clearBottom) = applySeparatorModifiers()

        var value = ListRowSeparatorTintTraitKey.defaultValue
        #expect(value.top == nil)
        #expect(value.bottom == nil)

        let redMod = try #require(
            allRed as? ModifiedContent<Text, TraitTransformerModifier<ListRowSeparatorTintTraitKey>>
        )
        redMod.modifier.transform(&value)
        #expect(value.top == .red)
        #expect(value.bottom == .red)

        let clearMod = try #require(
            clearBottom as? ModifiedContent<Text, TraitTransformerModifier<ListRowSeparatorTintTraitKey>>
        )
        clearMod.modifier.transform(&value)
        #expect(value.top == .red)
        #expect(value.bottom == nil)

        let emptyEdges = Text("Row").listRowSeparatorTint(.green, edges: [])
        let emptyMod = try #require(
            emptyEdges as? ModifiedContent<Text, TraitTransformerModifier<ListRowSeparatorTintTraitKey>>
        )
        emptyMod.modifier.transform(&value)
        #expect(value.top == .red)
        #expect(value.bottom == nil)

        let topBlue = Text("Row").listRowSeparatorTint(.blue, edges: .top)
        let blueMod = try #require(
            topBlue as? ModifiedContent<Text, TraitTransformerModifier<ListRowSeparatorTintTraitKey>>
        )
        blueMod.modifier.transform(&value)
        #expect(value.top == .blue)
        #expect(value.bottom == nil)
    }

    @Test
    @available(OpenSwiftUI_v7_0, *)
    func listSectionMarginsAndRowInsetsTransformAllIndividualEdgesWithoutAmbiguity() throws {
        let (horizMargins, clearAllMargins, vertInsets, clearLeadingInset) = applyEdgeLengthModifiers()

        var margins = ListSectionMarginsTraitKey.defaultValue
        #expect(margins == ListEdgeLengthValues())

        let horizMod = try #require(
            horizMargins as? ModifiedContent<Text, TraitTransformerModifier<ListSectionMarginsTraitKey>>
        )
        horizMod.modifier.transform(&margins)
        #expect(margins.leading == 16)
        #expect(margins.trailing == 16)
        #expect(margins.top == nil)
        #expect(margins.bottom == nil)

        let topOnly = Text("Section").listSectionMargins(.top, 4)
        let topMod = try #require(
            topOnly as? ModifiedContent<Text, TraitTransformerModifier<ListSectionMarginsTraitKey>>
        )
        topMod.modifier.transform(&margins)
        #expect(margins.top == 4)
        #expect(margins.bottom == nil)

        let bottomOnly = Text("Section").listSectionMargins(.bottom, 10)
        let bottomMod = try #require(
            bottomOnly as? ModifiedContent<Text, TraitTransformerModifier<ListSectionMarginsTraitKey>>
        )
        bottomMod.modifier.transform(&margins)
        #expect(margins.top == 4)
        #expect(margins.bottom == 10)

        let trailingOnly = Text("Section").listSectionMargins(.trailing, 24)
        let trailingMod = try #require(
            trailingOnly as? ModifiedContent<Text, TraitTransformerModifier<ListSectionMarginsTraitKey>>
        )
        trailingMod.modifier.transform(&margins)
        #expect(margins.leading == 16)
        #expect(margins.trailing == 24)

        let emptyMargins = Text("Section").listSectionMargins([], 99)
        let emptyMarginsMod = try #require(
            emptyMargins as? ModifiedContent<Text, TraitTransformerModifier<ListSectionMarginsTraitKey>>
        )
        emptyMarginsMod.modifier.transform(&margins)
        #expect(margins == ListEdgeLengthValues(top: 4, leading: 16, bottom: 10, trailing: 24))

        let clearAllMod = try #require(
            clearAllMargins as? ModifiedContent<Text, TraitTransformerModifier<ListSectionMarginsTraitKey>>
        )
        clearAllMod.modifier.transform(&margins)
        #expect(margins == ListEdgeLengthValues())

        var insets = ListRowEdgeInsetsTraitKey.defaultValue
        let vertMod = try #require(
            vertInsets as? ModifiedContent<Text, TraitTransformerModifier<ListRowEdgeInsetsTraitKey>>
        )
        vertMod.modifier.transform(&insets)
        #expect(insets.top == 8)
        #expect(insets.bottom == 8)
        #expect(insets.leading == nil)
        #expect(insets.trailing == nil)

        let leadingSet = Text("Row").listRowInsets(.leading, 12)
        let leadingSetMod = try #require(
            leadingSet as? ModifiedContent<Text, TraitTransformerModifier<ListRowEdgeInsetsTraitKey>>
        )
        leadingSetMod.modifier.transform(&insets)
        #expect(insets.leading == 12)
        #expect(insets.trailing == nil)

        let trailingSet = Text("Row").listRowInsets(.trailing, 20)
        let trailingSetMod = try #require(
            trailingSet as? ModifiedContent<Text, TraitTransformerModifier<ListRowEdgeInsetsTraitKey>>
        )
        trailingSetMod.modifier.transform(&insets)
        #expect(insets.leading == 12)
        #expect(insets.trailing == 20)

        let clearLeadingMod = try #require(
            clearLeadingInset as? ModifiedContent<Text, TraitTransformerModifier<ListRowEdgeInsetsTraitKey>>
        )
        clearLeadingMod.modifier.transform(&insets)
        #expect(insets.leading == nil)
        #expect(insets.trailing == 20)
        #expect(insets.top == 8)
        #expect(insets.bottom == 8)

        let clearTop = Text("Row").listRowInsets(.top, nil)
        let clearTopMod = try #require(
            clearTop as? ModifiedContent<Text, TraitTransformerModifier<ListRowEdgeInsetsTraitKey>>
        )
        clearTopMod.modifier.transform(&insets)
        #expect(insets.top == nil)
        #expect(insets.bottom == 8)

        // Existing 1-arg EdgeInsets? overload remains unambiguous for `nil`.
        let nilInsetsView = Text("Row").listRowInsets(nil)
        let nilInsetsMod = try #require(
            nilInsetsView as? ModifiedContent<Text, _TraitWritingModifier<ListRowInsetsTraitKey>>
        )
        #expect(nilInsetsMod.modifier.value == nil)
    }
}
