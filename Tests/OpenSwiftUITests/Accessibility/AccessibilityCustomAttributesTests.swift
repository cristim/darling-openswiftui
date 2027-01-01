//
//  AccessibilityCustomAttributesTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct AccessibilityCustomAttributesTests {
    @Test
    @available(OpenSwiftUI_v3_0, *)
    func customAttributesOnViewAndModifiedContent() {
        let strView = Text("Item").accessibilityCustomAttribute("roleHint", value: "episode")
        #expect(strView.modifier.storage.value.customAttributes == ["roleHint": .string("episode")])
        #expect(!strView.modifier.storage.value.hasContent)
        #expect(!strView.modifier.storage.value.needsElement)

        let boolView = Text("Item").accessibilityCustomAttribute("isSelected", value: true)
        #expect(boolView.modifier.storage.value.customAttributes == ["isSelected": .bool(true)])

        // Chaining on ModifiedContent preserves existing keys, overwrites updated keys,
        // keeps single AccessibilityAttachmentModifier type, and does not mutate strView.
        let chained = strView
            .accessibilityCustomAttribute("isPlaying", value: false)
            .accessibilityCustomAttribute("roleHint", value: "chapter")
        #expect(type(of: chained) == type(of: strView))
        #expect(chained.modifier.storage.value.customAttributes == [
            "roleHint": .string("chapter"),
            "isPlaying": .bool(false),
        ])
        #expect(strView.modifier.storage.value.customAttributes == ["roleHint": .string("episode")])
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func automationHiddenOnViewAndModifiedContent() {
        let enabled = Text("Item").automationHidden(true)
        #expect(enabled.modifier.storage.value.isAutomationHidden == true)
        #expect(!enabled.modifier.storage.value.hasContent)
        #expect(!enabled.modifier.storage.value.needsElement)

        let explicitlyShown = Text("Item").automationHidden(false)
        #expect(explicitlyShown.modifier.storage.value.isAutomationHidden == false)

        let disabled = Text("Item").automationHidden(true, isEnabled: false)
        #expect(disabled.modifier.storage.value.isAutomationHidden == nil)

        // ModifiedContent chain: isEnabled=false leaves existing value intact
        let unchanged = enabled.automationHidden(false, isEnabled: false)
        #expect(type(of: unchanged) == type(of: enabled))
        #expect(unchanged.modifier.storage.value.isAutomationHidden == true)

        // ModifiedContent default isEnabled=true updates value without mutating enabled
        let toggledDefault = unchanged.automationHidden(false)
        #expect(type(of: toggledDefault) == type(of: enabled))
        #expect(toggledDefault.modifier.storage.value.isAutomationHidden == false)
        #expect(enabled.modifier.storage.value.isAutomationHidden == true)

        // Explicit isEnabled=true also updates value
        let reHidden = toggledDefault.automationHidden(true, isEnabled: true)
        #expect(reHidden.modifier.storage.value.isAutomationHidden == true)

        // Chaining onto an existing label attachment
        let labeled = Text("Button")
            .accessibilityLabel("Play")
            .automationHidden(true, isEnabled: true)
        #expect(labeled.modifier.storage.value.isAutomationHidden == true)
        #expect(labeled.modifier.storage.value.label != nil)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func mergingPreservesAndOverridesCustomAttributesAndAutomationHidden() {
        let inner = AccessibilityAttachment(
            isAutomationHidden: true,
            customAttributes: ["a": .string("old"), "b": .bool(true)],
            identifier: "id-1"
        )
        let outer = AccessibilityAttachment(
            customAttributes: ["a": .string("new"), "c": .bool(false)]
        )
        let merged = inner.overridden(by: outer)
        #expect(merged.isAutomationHidden == true)
        #expect(merged.customAttributes == [
            "a": .string("new"),
            "b": .bool(true),
            "c": .bool(false),
        ])

        let outerUnhide = AccessibilityAttachment(isAutomationHidden: false)
        #expect(merged.overridden(by: outerUnhide).isAutomationHidden == false)

        // Tree.merged() drops the empty attachment from automationHidden(_, isEnabled: false)
        let emptyAttachment = Text("Item").automationHidden(true, isEnabled: false).modifier.storage.value
        let emptyTree: AccessibilityAttachment.Tree = .attachment(emptyAttachment, .empty)
        if case .empty = emptyTree.merged() {
            // expected
        } else {
            Issue.record("Tree.merged() kept empty attachment from automationHidden(_, isEnabled: false)")
        }

        // Tree.merged() keeps standalone custom-attribute and automation-hidden attachments
        let attrTree: AccessibilityAttachment.Tree = .attachment(outer, .empty)
        if case let .attachment(kept, _) = attrTree.merged() {
            #expect(kept.customAttributes["a"] == .string("new"))
        } else {
            Issue.record("Tree.merged() dropped attachment with customAttributes")
        }

        let autoTree: AccessibilityAttachment.Tree = .attachment(outerUnhide, .empty)
        if case let .attachment(kept, _) = autoTree.merged() {
            #expect(kept.isAutomationHidden == false)
        } else {
            Issue.record("Tree.merged() dropped attachment with isAutomationHidden")
        }

        // Tree.merged() folds outer customAttributes and isAutomationHidden into inner element on same view
        let outerWithAuto = AccessibilityAttachment(
            isAutomationHidden: false,
            customAttributes: ["a": .string("new"), "c": .bool(false)]
        )
        let foldedTree: AccessibilityAttachment.Tree = .attachment(
            outerWithAuto,
            .attachment(inner, .empty)
        )
        if case let .attachment(folded, .empty) = foldedTree.merged() {
            #expect(folded.identifier == "id-1")
            #expect(folded.isAutomationHidden == false)
            #expect(folded.customAttributes["a"] == .string("new"))
            #expect(folded.customAttributes["b"] == .bool(true))
            #expect(folded.customAttributes["c"] == .bool(false))
        } else {
            Issue.record("Tree.merged() failed to fold customAttributes and isAutomationHidden into inner element")
        }
    }
}
