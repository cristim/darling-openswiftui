//
//  AccessibilityContentClosureTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import Testing

@available(OpenSwiftUI_v6_0, *)
private struct TextCarryingModifier: ViewModifier {
    let decoy: Text

    func body(content: Content) -> some View {
        content
    }
}

@available(OpenSwiftUI_v6_0, *)
private struct UnrecognizedCustomLabelView: View {
    var body: some View {
        Text("Custom")
    }
}

@available(OpenSwiftUI_v6_0, *)
@MainActor
@Suite("AccessibilityContentClosureModifiers")
struct AccessibilityContentClosureTests {
    @Test
    func extractAndResolveCombinedTextAndPlaceholder() {
        let env = EnvironmentValues()
        let placeholder = PlaceholderContentView<Text>()
        let tuple = TupleView((placeholder, Text("Unread")))
        let extraction = AccessibilityContentPart.extractResult(from: tuple, baseType: Text.self)
        #expect(extraction.parts.count == 2)
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: extraction,
                placeholderText: "42",
                in: env
            ) == "42, Unread"
        )
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: extraction,
                placeholderText: nil,
                in: env
            ) == "Unread"
        )
    }

    @Test
    func emptyOptionalAndUnrecognizedViewsHaveDistinctSemantics() {
        let env = EnvironmentValues()
        let emptyExtraction = AccessibilityContentPart.extractResult(from: EmptyView(), baseType: Text.self)
        #expect(emptyExtraction.parts.isEmpty && emptyExtraction.sawExplicitEmpty)
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: emptyExtraction,
                placeholderText: "Existing",
                in: env
            ) == ""
        )

        let noneText: Text? = nil
        let noneExtraction = AccessibilityContentPart.extractResult(from: noneText, baseType: Text.self)
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: noneExtraction,
                placeholderText: "Existing",
                in: env
            ) == ""
        )

        let customExtraction = AccessibilityContentPart.extractResult(
            from: UnrecognizedCustomLabelView(),
            baseType: Text.self
        )
        #expect(customExtraction.sawUnrecognizedView)
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: customExtraction,
                placeholderText: "Existing",
                in: env
            ) == nil
        )
    }

    @Test
    func modifiedContentAndConditionalContentExtraction() {
        let env = EnvironmentValues()
        let withDecoy = Text("Primary").modifier(TextCarryingModifier(decoy: Text("Leaked")))
        let decoyExtraction = AccessibilityContentPart.extractResult(from: withDecoy, baseType: Text.self)
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: decoyExtraction,
                placeholderText: nil,
                in: env
            ) == "Primary"
        )

        let overridden = Text("Visible").accessibilityLabel("Override")
        let overrideExtraction = AccessibilityContentPart.extractResult(from: overridden, baseType: Text.self)
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: overrideExtraction,
                placeholderText: nil,
                in: env
            ) == "Override"
        )

        let hidden = Text("Secret").accessibilityHidden(true)
        let hiddenExtraction = AccessibilityContentPart.extractResult(from: hidden, baseType: Text.self)
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: hiddenExtraction,
                placeholderText: nil,
                in: env
            ) == ""
        )

        let condTrue: _ConditionalContent<Text, Text> = ViewBuilder.buildEither(first: Text("Yes"))
        let condFalse: _ConditionalContent<Text, Text> = ViewBuilder.buildEither(second: Text("No"))
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: AccessibilityContentPart.extractResult(from: condTrue, baseType: Text.self),
                placeholderText: nil,
                in: env
            ) == "Yes"
        )
        #expect(
            AccessibilityContentPart.resolveCombined(
                extraction: AccessibilityContentPart.extractResult(from: condFalse, baseType: Text.self),
                placeholderText: nil,
                in: env
            ) == "No"
        )
    }

    #if os(macOS)
    private func attachmentLabel(_ label: AccessibilityAttachment.Label?) -> String? {
        guard case let .verbatim(text) = label else { return nil }
        return text
    }

    private func mergedTree<V: View>(for view: V) -> AccessibilityAttachment.Tree {
        let host = NSHostingView(rootView: view)
        host.viewGraph.addPreference(AccessibilityAttachment.Key.self)
        return Update.ensure {
            host.updateGraph()
            return host.viewGraph.preferenceValue(AccessibilityAttachment.Key.self).merged()
        }
    }

    @Test
    func hostedViewMergesLabelValueAndHintClosuresIntoAttachmentTree() {
        let view = Text("42")
            .accessibilityLabel("Count")
            .accessibilityLabel { label in
                label
                Text("Unread")
            }
            .accessibilityValue("10")
            .accessibilityValue { value in
                Text("Level")
                value
            }
            .accessibilityHint { _ in
                Text("Opens inbox")
            }

        guard case let .attachment(attachment, _) = mergedTree(for: view) else {
            Issue.record("Expected merged root AccessibilityAttachment")
            return
        }
        #expect(attachmentLabel(attachment.label) == "Count, Unread")
        #expect(attachmentLabel(attachment.value) == "Level, 10")
        #expect(attachmentLabel(attachment.hint) == "Opens inbox")
    }

    @Test
    func hostedViewEmptyOverrideHiddenAndIgnoreDoNotLeakInnerLabels() {
        let afterEmpty = Text("Badge")
            .accessibilityLabel("Old")
            .accessibilityLabel { _ in EmptyView() }
            .accessibilityLabel { label in
                label
                Text("New")
            }
        guard case let .attachment(emptyAtt, _) = mergedTree(for: afterEmpty) else {
            Issue.record("Expected root attachment after EmptyView override")
            return
        }
        #expect(attachmentLabel(emptyAtt.label) == "New")

        let afterHidden = Text("Secret")
            .accessibilityLabel("Secret")
            .accessibilityHidden(true)
            .accessibilityLabel { label in
                label
                Text("Outer")
            }
        guard case let .attachment(hiddenAtt, _) = mergedTree(for: afterHidden) else {
            Issue.record("Expected root attachment after hidden")
            return
        }
        #expect(attachmentLabel(hiddenAtt.label) == "Outer")

        let afterIgnore = Text("Inner")
            .accessibilityLabel("Dropped")
            .accessibilityElement(children: .ignore)
            .accessibilityLabel { label in
                label
                Text("Outer")
            }
        guard case let .attachment(ignoreAtt, _) = mergedTree(for: afterIgnore) else {
            Issue.record("Expected root attachment after ignore")
            return
        }
        #expect(attachmentLabel(ignoreAtt.label) == "Outer")
    }

    @Test
    func hostedViewContainerBranchDoesNotHarvestSiblingsUnlessCombined() {
        let uncombined = VStack {
            Text("A").accessibilityLabel("First")
            Text("B").accessibilityLabel("Second")
        }
        .accessibilityLabel { label in
            label
            Text("Outer")
        }
        guard case let .attachment(uncombinedAtt, _) = mergedTree(for: uncombined) else {
            Issue.record("Expected container attachment")
            return
        }
        #expect(attachmentLabel(uncombinedAtt.label) == "Outer")

        let combined = VStack {
            Text("A").accessibilityLabel("First")
            Text("B").accessibilityLabel("Second")
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel { label in
            label
            Text("Outer")
        }
        guard case let .attachment(combinedAtt, _) = mergedTree(for: combined) else {
            Issue.record("Expected combined container attachment")
            return
        }
        #expect(attachmentLabel(combinedAtt.label) == "First, Second, Outer")
    }
    #endif
}
