// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
public import AppKit
public import OpenSwiftUICore

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Sets the role that assistive technologies see for this element.
    nonisolated public func accessibilityRole(
        _ role: NSAccessibility.Role
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(role: role))
    }
}

@available(OpenSwiftUI_v1_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Sets the role that assistive technologies see for this element.
    nonisolated public func accessibilityRole(_ role: NSAccessibility.Role) -> ModifiedContent<Content, Modifier> {
        updatingAttachment { $0.role = role }
    }
}
#endif
