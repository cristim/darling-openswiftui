//
//  AccessibilityCustomAttributes.swift
//  OpenSwiftUI

public import OpenSwiftUICore

// GUESS: custom accessibility attributes and automation visibility are stored on
// `AccessibilityAttachment` and folded across modifiers, but are not yet bridged
// to AppKit accessibility elements.

@available(OpenSwiftUI_v3_0, *)
extension View {
    /// Attaches a custom string accessibility attribute to this view.
    nonisolated public func accessibilityCustomAttribute(
        _ name: String,
        value: String
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(customAttributes: [name: .string(value)]))
    }

    /// Attaches a custom boolean accessibility attribute to this view.
    nonisolated public func accessibilityCustomAttribute(
        _ name: String,
        value: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(customAttributes: [name: .bool(value)]))
    }

    /// Hides or shows this view for UI automation when `isEnabled` is `true`.
    nonisolated public func automationHidden(
        _ hidden: Bool,
        isEnabled: Bool = true
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(isAutomationHidden: isEnabled ? hidden : nil))
    }
}

@available(OpenSwiftUI_v3_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Attaches a custom string accessibility attribute to this modified view.
    nonisolated public func accessibilityCustomAttribute(
        _ name: String,
        value: String
    ) -> Self {
        updatingAttachment { $0.customAttributes[name] = .string(value) }
    }

    /// Attaches a custom boolean accessibility attribute to this modified view.
    nonisolated public func accessibilityCustomAttribute(
        _ name: String,
        value: Bool
    ) -> Self {
        updatingAttachment { $0.customAttributes[name] = .bool(value) }
    }

    /// Hides or shows this modified view for UI automation when `isEnabled` is `true`.
    nonisolated public func automationHidden(
        _ hidden: Bool,
        isEnabled: Bool = true
    ) -> Self {
        guard isEnabled else { return self }
        return updatingAttachment { $0.isAutomationHidden = hidden }
    }
}
