//
//  AccessibilityAdjustableAction.swift
//  OpenSwiftUI

import OpenSwiftUICore

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Adds an action that changes the value of this view by one step.
    nonisolated public func accessibilityAdjustableAction(
        _ handler: @escaping (AccessibilityAdjustmentDirection) -> Void
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(adjust: handler))
    }
}

@available(OpenSwiftUI_v1_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Adds an action that changes the value of this view by one step.
    nonisolated public func accessibilityAdjustableAction(
        _ handler: @escaping (AccessibilityAdjustmentDirection) -> Void
    ) -> Self {
        updatingAttachment { $0.adjust = handler }
    }
}
