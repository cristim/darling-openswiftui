//
//  AccessibilityTextContentTypeMergingTests.swift
//  OpenSwiftUITests

#if os(macOS)
@testable import OpenSwiftUI
import Testing

@MainActor
struct AccessibilityTextContentTypeMergingTests {
    private func merged(
        _ outer: AccessibilityAttachment, over inner: AccessibilityAttachment
    ) throws -> AccessibilityAttachment {
        let tree = AccessibilityAttachment.Tree.attachment(outer, .attachment(inner, .empty))
        guard case let .attachment(attachment, .empty) = tree.merged() else {
            throw NotMerged()
        }
        return attachment
    }

    private struct NotMerged: Error {}

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func modifierStoresAndOverwritesTextContentType() {
        let initial = Color.red.accessibilityTextContentType(.sourceCode)
        #expect(initial.modifier.storage.value.textContentType?.rawValue == .sourceCode)

        let overwritten = initial.accessibilityLabel("Editor").accessibilityTextContentType(.plain)
        #expect(overwritten.modifier.storage.value.textContentType?.rawValue == .plain)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func outerTextContentTypeOnlyAttachmentMergesIntoInnerLabel() throws {
        let mergedAttachment = try merged(
            AccessibilityAttachment(textContentType: .sourceCode),
            over: AccessibilityAttachment(label: .verbatim("Editor"))
        )
        #expect(mergedAttachment.textContentType?.rawValue == .sourceCode)
        #expect(mergedAttachment.hasContent)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func innerTextContentTypeOnlyAttachmentMergesUnderOuterLabel() throws {
        let mergedAttachment = try merged(
            AccessibilityAttachment(label: .verbatim("Editor")),
            over: AccessibilityAttachment(textContentType: .sourceCode)
        )
        #expect(mergedAttachment.textContentType?.rawValue == .sourceCode)
        #expect(mergedAttachment.hasContent)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func outerTextContentTypeWinsOverInner() throws {
        let mergedAttachment = try merged(
            AccessibilityAttachment(textContentType: .plain),
            over: AccessibilityAttachment(textContentType: .sourceCode)
        )
        #expect(mergedAttachment.textContentType?.rawValue == .plain)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func textContentTypeAndTraitsMergeTogether() throws {
        let mergedAttachment = try merged(
            AccessibilityAttachment(textContentType: .sourceCode, traits: .isHeader),
            over: AccessibilityAttachment(
                label: .verbatim("Editor"),
                traits: .isSelected,
                removedTraits: .isHeader
            )
        )
        #expect(mergedAttachment.textContentType?.rawValue == .sourceCode)
        #expect(mergedAttachment.traits == [.isHeader, .isSelected])
        #expect(mergedAttachment.removedTraits.isEmpty)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func standaloneTextContentTypeAttachmentIsRetainedWithoutNeedingAnElement() throws {
        let tree = AccessibilityAttachment.Tree.attachment(
            AccessibilityAttachment(textContentType: .sourceCode), .empty
        )
        guard case let .attachment(attachment, .empty) = tree.merged() else {
            throw NotMerged()
        }
        #expect(attachment.textContentType?.rawValue == .sourceCode)
        #expect(!attachment.hasContent)
        #expect(!attachment.needsElement)
    }
}
#endif
