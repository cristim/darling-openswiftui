// Copyright (C) 2026 Darling contributors

import OpenCoreGraphicsShims
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct AccessibilityAttachmentModifiersTests {
    @Test
    @available(OpenSwiftUI_v2_0, *)
    func sortPriorityStoresAndMerges() {
        let base = Color.red.accessibilitySortPriority(2.5)
        #expect(base.modifier.storage.value.sortPriority == 2.5)

        let updated = base.accessibilitySortPriority(10.0)
        #expect(updated.modifier.storage.value.sortPriority == 10.0)

        let inner = AccessibilityAttachment(label: .verbatim("Inner"), sortPriority: 1.0)
        let outerNoPriority = AccessibilityAttachment(hint: .verbatim("Hint"))
        #expect(inner.overridden(by: outerNoPriority).sortPriority == 1.0)

        let outerWithPriority = AccessibilityAttachment(sortPriority: 5.0)
        #expect(inner.overridden(by: outerWithPriority).sortPriority == 5.0)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func respondsToUserInteractionDefaultsTrueAndMerges() {
        let defaultTrue = Color.red.accessibilityRespondsToUserInteraction()
        #expect(defaultTrue.modifier.storage.value.respondsToUserInteraction == true)

        let explicitFalse = defaultTrue.accessibilityRespondsToUserInteraction(false)
        #expect(explicitFalse.modifier.storage.value.respondsToUserInteraction == false)

        let inner = AccessibilityAttachment(respondsToUserInteraction: false)
        let outer = AccessibilityAttachment(respondsToUserInteraction: true)
        #expect(inner.overridden(by: outer).respondsToUserInteraction == true)
        #expect(inner.overridden(by: AccessibilityAttachment()).respondsToUserInteraction == false)
    }

    @Test
    @available(OpenSwiftUI_v2_0, *)
    func inputLabelsSupportTextKeyAndStringOverloads() throws {
        let fromText = Color.red.accessibilityInputLabels([Text("Play"), Text(verbatim: "Start")])
        let textLabels = try #require(fromText.modifier.storage.value.inputLabels)
        #expect(textLabels.count == 2)
        if case let .text(first) = textLabels[0] {
            #expect(first == Text("Play"))
        } else {
            Issue.record("Expected .text label")
        }

        let fromKeys = Color.red.accessibilityInputLabels([LocalizedStringKey("Go")])
        let keyLabels = try #require(fromKeys.modifier.storage.value.inputLabels)
        if case let .localized(key) = keyLabels[0] {
            #expect(key == LocalizedStringKey("Go"))
        } else {
            Issue.record("Expected .localized label")
        }

        let strings: [String] = ["Alpha", "Beta"]
        let fromStrings = Color.red.accessibilityInputLabels(strings)
        let strLabels = try #require(fromStrings.modifier.storage.value.inputLabels)
        if case let .verbatim(s) = strLabels[1] {
            #expect(s == "Beta")
        } else {
            Issue.record("Expected .verbatim label")
        }

        let chained = fromText.accessibilityInputLabels(["Override"])
        let chainedLabels = try #require(chained.modifier.storage.value.inputLabels)
        #expect(chainedLabels.count == 1)
        if case let .localized(key) = chainedLabels[0] {
            #expect(key == LocalizedStringKey("Override"))
        } else {
            Issue.record("Expected [LocalizedStringKey] overload to win over @_disfavoredOverload [String]")
        }
    }

    @Test
    @available(OpenSwiftUI_v2_0, *)
    func scrollActionAndActivationPointStoreAndMerge() throws {
        var scrolledEdge: Edge?
        let view = Color.red
            .accessibilityScrollAction { scrolledEdge = $0 }
            .accessibilityActivationPoint(CGPoint(x: 12, y: 34))

        let action = try #require(view.modifier.storage.value.scrollAction)
        action(.bottom)
        #expect(scrolledEdge == .bottom)
        #expect(view.modifier.storage.value.activationPoint == .point(CGPoint(x: 12, y: 34)))

        let unitView = view.accessibilityActivationPoint(.center)
        #expect(unitView.modifier.storage.value.activationPoint == .unitPoint(.center))

        var secondEdge: Edge?
        let inner = AccessibilityAttachment(scrollAction: { scrolledEdge = $0 }, activationPoint: .unitPoint(.top))
        let outer = AccessibilityAttachment(scrollAction: { secondEdge = $0 }, activationPoint: .point(CGPoint(x: 1, y: 2)))
        let merged = inner.overridden(by: outer)
        merged.scrollAction?(.leading)
        #expect(secondEdge == .leading)
        #expect(merged.activationPoint == .point(CGPoint(x: 1, y: 2)))
    }

    @Test
    @available(OpenSwiftUI_v2_0, *)
    func namedAccessibilityActionOverloadsWorkOnViewAndModifiedContent() {
        var fired: [String] = []
        let dynamicName = "Archive"
        let view = Color.red
            .accessibilityAction(named: dynamicName) { fired.append("string") }
            .accessibilityAction(named: Text("Pin")) { fired.append("text") }
            .accessibilityAction(named: LocalizedStringKey("Mute")) { fired.append("key") }

        let actions = view.modifier.storage.value.actions
        #expect(actions.count == 3)
        // Last attached action is listed first.
        actions[0].handler()
        actions[1].handler()
        actions[2].handler()
        #expect(fired == ["key", "text", "string"])
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func conditionalIsEnabledModifiersPreserveOrSkipAttachment() {
        let disabledLabel = Color.red.accessibilityLabel(Text("HiddenLabel"), isEnabled: false)
        #expect(disabledLabel.modifier.storage.value.label == nil)

        let enabledLabel = Color.red.accessibilityLabel(Text("ShownLabel"), isEnabled: true)
        if case let .text(label) = enabledLabel.modifier.storage.value.label {
            #expect(label == Text("ShownLabel"))
        } else {
            Issue.record("Expected enabled label")
        }

        let preserved = enabledLabel.accessibilityLabel(Text("Ignored"), isEnabled: false)
        if case let .text(label) = preserved.modifier.storage.value.label {
            #expect(label == Text("ShownLabel"))
        } else {
            Issue.record("Expected previous label preserved when isEnabled is false")
        }

        let valueEnabled = Color.red.accessibilityValue(Text("50%"), isEnabled: true)
        if case let .text(val) = valueEnabled.modifier.storage.value.value {
            #expect(val == Text("50%"))
        } else {
            Issue.record("Expected enabled value")
        }

        let hintDisabled = Color.red.accessibilityHint(Text("Ignored"), isEnabled: false)
        #expect(hintDisabled.modifier.storage.value.hint == nil)

        let hintEnabled = Color.red.accessibilityHint(LocalizedStringKey("TapHint"), isEnabled: true)
        if case let .localized(key) = hintEnabled.modifier.storage.value.hint {
            #expect(key == LocalizedStringKey("TapHint"))
        } else {
            Issue.record("Expected enabled localized hint")
        }

        let viewHiddenDisabled = Color.red.accessibilityHidden(true, isEnabled: false)
        #expect(viewHiddenDisabled.modifier.storage.value.isHidden == false)
        #expect(viewHiddenDisabled.modifier.storage.value.needsElement == false)

        let viewHiddenEnabled = Color.red.accessibilityHidden(true, isEnabled: true)
        #expect(viewHiddenEnabled.modifier.storage.value.isHidden == true)

        let hiddenDisabled = Color.red.accessibilityHidden(true).accessibilityHidden(false, isEnabled: false)
        #expect(hiddenDisabled.modifier.storage.value.isHidden == true)

        let hiddenToggled = hiddenDisabled.accessibilityHidden(false, isEnabled: true)
        #expect(hiddenToggled.modifier.storage.value.isHidden == false)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func auxiliaryPropertiesDoNotCreateStandaloneElementsAndMergeInTree() {
        let auxOnly = AccessibilityAttachment(
            sortPriority: 2.0,
            respondsToUserInteraction: false,
            inputLabels: [.verbatim("Alt")],
            activationPoint: .unitPoint(.center)
        )
        #expect(!auxOnly.needsElement)

        let inner = AccessibilityAttachment(label: .verbatim("Button"))
        let tree = AccessibilityAttachment.Tree.attachment(
            auxOnly,
            .attachment(inner, .empty)
        ).merged()

        if case let .attachment(merged, .empty) = tree {
            #expect(merged.needsElement)
            #expect(merged.sortPriority == 2.0)
            #expect(merged.respondsToUserInteraction == false)
            #expect(merged.inputLabels?.count == 1)
            #expect(merged.activationPoint == .unitPoint(.center))
        } else {
            Issue.record("Expected outer auxiliary attachment to merge into inner element")
        }
    }
}
