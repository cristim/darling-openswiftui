// Copyright (C) 2026 Lubos Dolezel
//
// The types that AccessibilityAttachment stores. They have a file of their own because a build that links the attachment
// and the rest of the module into two libraries has to put them with the attachment.

/// The direction in which an assistive technology changes the value of an element.
@available(OpenSwiftUI_v1_0, *)
public enum AccessibilityAdjustmentDirection: Sendable {
    case increment
    case decrement
}

struct FocusRequest {
    let location: ObjectIdentifier
    let value: AnyHashable
    let requested: Bool
    let matches: () -> Bool
    let update: (Bool) -> Void

    func hasSameTarget(as other: FocusRequest?) -> Bool {
        guard let other else { return false }
        return location == other.location && value == other.value
    }
}
