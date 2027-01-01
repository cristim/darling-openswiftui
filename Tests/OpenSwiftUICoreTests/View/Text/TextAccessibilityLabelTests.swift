//
//  TextAccessibilityLabelTests.swift
//  OpenSwiftUICoreTests
//
//  Copyright (C) 2026 Darling contributors

@_spi(ForOpenSwiftUIOnly) @testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

private func applyAllLabelOverloads(_ base: Text) -> (Text, Text, Text) {
    let dynamic = "Archive"
    return (
        base.accessibilityLabel(Text(verbatim: "Unread")),
        base.accessibilityLabel("Inbox"),
        base.accessibilityLabel(dynamic)
    )
}

@Suite(.tags(.aigc))
struct TextAccessibilityLabelTests {
    private func label(_ text: Text) -> String? {
        text.storedAccessibilityLabel?.resolveString(in: EnvironmentValues())
    }

    @Test
    func theLabelIsStoredInTheText() {
        #expect(label(Text(verbatim: "*")) == nil)
        #expect(label(Text(verbatim: "*").accessibilityLabel("Inbox")) == "Inbox")
        #expect(label(Text(verbatim: "*").accessibilityLabel("Inbox").bold()) == "Inbox")
        #expect(label(Text(verbatim: "*").accessibilityLabel("Inbox").accessibilityLabel("Archive")) == "Archive")
    }

    @Test
    func theDisplayedTextStays() {
        let text = Text(verbatim: "*").accessibilityLabel("Inbox")
        #expect(text.resolveString(in: EnvironmentValues()) == "*")
        #expect(!text.isStyled())
    }

    @Test
    func theLabelIsPartOfEquality() {
        let text = Text(verbatim: "*").accessibilityLabel("Inbox")
        #expect(text == Text(verbatim: "*").accessibilityLabel("Inbox"))
        #expect(text != Text(verbatim: "*").accessibilityLabel("Archive"))
        #expect(text != Text(verbatim: "*"))
    }

    @Test
    func textOverloadStoresLabelAndPreservesDisplayedText() {
        let customLabel = Text(verbatim: "Unread") + Text(verbatim: " message")
        let labeled = Text(verbatim: "*").accessibilityLabel(customLabel)
        #expect(labeled.storedAccessibilityLabel == customLabel)
        #expect(label(labeled) == "Unread message")
        #expect(labeled.resolveString(in: EnvironmentValues()) == "*")
        #expect(!labeled.isStyled())
        #expect(labeled.isStyled(options: .includeAccessibility))

        let styledLabel = Text(verbatim: "Unread").bold()
        let withStyledLabel = Text(verbatim: "*").accessibilityLabel(styledLabel)
        #expect(!withStyledLabel.isStyled())
        #expect(withStyledLabel.isStyled(options: .includeAccessibility))
        #expect(withStyledLabel.storedAccessibilityLabel?.isStyled() == true)

        let overridden = labeled.bold().accessibilityLabel(Text(verbatim: "Read"))
        #expect(overridden.storedAccessibilityLabel == Text(verbatim: "Read"))
        #expect(label(overridden) == "Read")

        #expect(labeled == Text(verbatim: "*").accessibilityLabel(customLabel))
        #expect(labeled != Text(verbatim: "*").accessibilityLabel(Text(verbatim: "Other")))
        #expect(labeled != Text(verbatim: "*"))
    }

    @Test
    func stringProtocolOverloadResolvesVerbatimWithoutShadowingLocalizedStringKey() {
        let dynamic = "Archive"
        let fromString = Text(verbatim: "*").accessibilityLabel(dynamic)
        #expect(fromString.storedAccessibilityLabel == Text(verbatim: "Archive"))
        #expect(fromString.storedAccessibilityLabel != Text("Archive"))
        #expect(label(fromString) == "Archive")
        #expect(fromString.resolveString(in: EnvironmentValues()) == "*")
        #expect(!fromString.isStyled())
        #expect(fromString.isStyled(options: .includeAccessibility))

        let full = "Archive/Sub"
        let slice = full.prefix(7)
        let fromSlice = Text(verbatim: "*").accessibilityLabel(slice)
        #expect(fromSlice.storedAccessibilityLabel == Text(verbatim: "Archive"))
        #expect(fromSlice == fromString)

        let fromLiteral = Text(verbatim: "*").accessibilityLabel("Archive")
        #expect(fromLiteral.storedAccessibilityLabel == Text("Archive"))
        #expect(fromLiteral.storedAccessibilityLabel != Text(verbatim: "Archive"))
        #expect(fromLiteral != fromString)

        let count = 3
        let fromInterpolated = Text(verbatim: "*").accessibilityLabel("Count \(count)")
        #expect(fromInterpolated.storedAccessibilityLabel == Text("Count \(count)"))
        #expect(fromInterpolated.storedAccessibilityLabel != Text(verbatim: "Count 3"))

        let (t1, t2, t3) = applyAllLabelOverloads(Text(verbatim: "*"))
        #expect(label(t1) == "Unread")
        #expect(label(t2) == "Inbox")
        #expect(label(t3) == "Archive")
    }

    @Test
    func emptyLabelsAndOtherAccessibilityAttributesComposeCorrectly() {
        let env = EnvironmentValues()
        let emptyFromText = Text(verbatim: "*").accessibilityLabel(Text(verbatim: ""))
        let emptyFromString = Text(verbatim: "*").accessibilityLabel(String(""))
        #expect(emptyFromText.storedAccessibilityLabel == Text(verbatim: ""))
        #expect(emptyFromString.storedAccessibilityLabel == Text(verbatim: ""))
        #expect(AccessibilityCore.textResolvesToEmpty(emptyFromText, in: env))
        #expect(AccessibilityCore.textResolvesToEmpty(emptyFromString, in: env))

        let nonEmptyOverEmpty = Text(verbatim: "").accessibilityLabel(Text(verbatim: "Badge"))
        #expect(!AccessibilityCore.textResolvesToEmpty(nonEmptyOverEmpty, in: env))

        let headingFirst = Text(verbatim: "*")
            .modified(with: .anyTextModifier(AccessibilityTextModifier(.init(headingLevel: .h2))))
            .accessibilityLabel(Text(verbatim: "Section"))
        let labelFirst = Text(verbatim: "*")
            .accessibilityLabel(Text(verbatim: "Section"))
            .modified(with: .anyTextModifier(AccessibilityTextModifier(.init(headingLevel: .h2))))
        #expect(headingFirst.storedAccessibilityLabel == Text(verbatim: "Section"))
        #expect(labelFirst.storedAccessibilityLabel == Text(verbatim: "Section"))

        var styleA = Text.Style()
        for mod in headingFirst.modifiers.reversed() {
            if case let .anyTextModifier(textMod) = mod {
                textMod.modify(style: &styleA, environment: env)
            }
        }
        var styleB = Text.Style()
        for mod in labelFirst.modifiers.reversed() {
            if case let .anyTextModifier(textMod) = mod {
                textMod.modify(style: &styleB, environment: env)
            }
        }
        #expect(styleA.accessibility?.headingLevel == .h2)
        #expect(styleA.accessibility?.label == Text(verbatim: "Section"))
        #expect(styleB.accessibility?.headingLevel == .h2)
        #expect(styleB.accessibility?.label == Text(verbatim: "Section"))
    }
}
