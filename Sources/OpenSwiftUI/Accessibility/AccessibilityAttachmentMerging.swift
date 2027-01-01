//
//  AccessibilityAttachmentMerging.swift
//  OpenSwiftUI

import OpenAttributeGraphShims

extension AccessibilityAttachment {
    /// `outer` was applied after `self` to the same view.
    func overridden(by outer: AccessibilityAttachment) -> AccessibilityAttachment {
        var result = self
        result.isHidden = outer.isHidden
        result.isAutomationHidden = outer.isAutomationHidden ?? isAutomationHidden
        result.customAttributes = customAttributes.merging(outer.customAttributes) { _, new in new }
        result.identifier = outer.identifier ?? identifier
        result.label = outer.label ?? label
        result.hint = outer.hint ?? hint
        result.value = outer.value ?? value
        result.textContentType = outer.textContentType ?? textContentType
        #if os(macOS)
        result.role = outer.role ?? role
        #endif
        result.sortPriority = outer.sortPriority ?? sortPriority
        result.respondsToUserInteraction = outer.respondsToUserInteraction ?? respondsToUserInteraction
        result.inputLabels = outer.inputLabels ?? inputLabels
        result.scrollAction = outer.scrollAction ?? scrollAction
        result.activationPoint = outer.activationPoint ?? activationPoint
        result.frame = outer.frame ?? frame
        result.traits = traits.union(outer.traits).subtracting(outer.removedTraits)
        result.removedTraits = removedTraits.union(outer.removedTraits).subtracting(outer.traits)
        let hasOuterDefault = outer.actions.contains { $0.name == nil }
        result.actions = outer.actions + actions.filter { $0.name != nil || !hasOuterDefault }
        result.showMenu = outer.showMenu ?? showMenu
        result.escape = outer.escape ?? escape
        result.delete = outer.delete ?? delete
        result.adjust = outer.adjust ?? adjust
        result.focusRequests = outer.focusRequests + focusRequests
        return result
    }
}

extension AccessibilityAttachment.Tree {
    /// Folds the attachments that separate modifiers made for one view into one.
    /// Modifiers that do not lay their content out again hand it the same geometry
    /// attributes. A container and its child each have their own.
    func merged() -> AccessibilityAttachment.Tree {
        switch self {
        case .empty:
            return self
        case let .branch(children):
            return .branch(children.map { $0.merged() })
        case let .attachment(attachment, child):
            let child = child.merged()
            // Traits, text content type, and auxiliary metadata alone make no element,
            // but merge into the one of the same view.
            guard attachment.needsElement || attachment.isHidden
                    || !attachment.traits.isEmpty || !attachment.removedTraits.isEmpty
                    || attachment.textContentType != nil
                    || attachment.sortPriority != nil
                    || attachment.respondsToUserInteraction != nil
                    || attachment.inputLabels != nil
                    || attachment.scrollAction != nil
                    || attachment.activationPoint != nil
                    || attachment.isAutomationHidden != nil
                    || !attachment.customAttributes.isEmpty
            else { return child }
            // Both identifiers stay reachable, so two of them keep two elements.
            guard case let .attachment(inner, grandchild) = child, inner.view == attachment.view,
                  attachment.behavior == nil,
                  !inner.isHidden,
                  attachment.identifier == nil || inner.identifier == nil
            else {
                return .attachment(attachment, child)
            }
            return .attachment(inner.overridden(by: attachment), grandchild)
        }
    }
}
