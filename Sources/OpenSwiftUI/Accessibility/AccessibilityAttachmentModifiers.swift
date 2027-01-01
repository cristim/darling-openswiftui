// Copyright (C) 2026 Darling contributors

public import OpenCoreGraphicsShims
public import OpenSwiftUICore

// GUESS: what the modifiers here attach, labels and values among it, is not given to assistive technology.
// MARK: - Sort Priority, Input Labels, Scroll Action, Activation Point

@available(OpenSwiftUI_v2_0, *)
extension View {
    /// Sets the sort priority order for this view's accessibility element,
    /// relative to other elements at the same level.
    nonisolated public func accessibilitySortPriority(
        _ sortPriority: Double
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(sortPriority: sortPriority))
    }

    /// Sets alternate input labels with which users identify a control.
    nonisolated public func accessibilityInputLabels(
        _ inputLabels: [Text]
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(inputLabels: inputLabels.map(AccessibilityAttachment.Label.text)))
    }

    /// Sets alternate localized input labels with which users identify a control.
    nonisolated public func accessibilityInputLabels(
        _ inputLabelKeys: [LocalizedStringKey]
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(inputLabels: inputLabelKeys.map(AccessibilityAttachment.Label.localized)))
    }

    /// Sets alternate string input labels with which users identify a control.
    @_disfavoredOverload
    nonisolated public func accessibilityInputLabels<S: StringProtocol>(
        _ inputLabels: [S]
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(inputLabels: inputLabels.map { .verbatim(String($0)) }))
    }

    /// Adds an accessibility scroll action to the view.
    nonisolated public func accessibilityScrollAction(
        _ handler: @escaping (Edge) -> Void
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(scrollAction: handler))
    }

    /// Sets the activation point for an element in local coordinates.
    nonisolated public func accessibilityActivationPoint(
        _ activationPoint: CGPoint
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(activationPoint: .point(activationPoint)))
    }

    /// Sets the activation point for an element in unit coordinates.
    nonisolated public func accessibilityActivationPoint(
        _ activationPoint: UnitPoint
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(activationPoint: .unitPoint(activationPoint)))
    }
}

@available(OpenSwiftUI_v2_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Sets the sort priority order for this view's accessibility element,
    /// relative to other elements at the same level.
    nonisolated public func accessibilitySortPriority(_ sortPriority: Double) -> Self {
        updatingAttachment { $0.sortPriority = sortPriority }
    }

    /// Sets alternate input labels with which users identify a control.
    nonisolated public func accessibilityInputLabels(_ inputLabels: [Text]) -> Self {
        updatingAttachment { $0.inputLabels = inputLabels.map(AccessibilityAttachment.Label.text) }
    }

    /// Sets alternate localized input labels with which users identify a control.
    nonisolated public func accessibilityInputLabels(_ inputLabelKeys: [LocalizedStringKey]) -> Self {
        updatingAttachment { $0.inputLabels = inputLabelKeys.map(AccessibilityAttachment.Label.localized) }
    }

    /// Sets alternate string input labels with which users identify a control.
    @_disfavoredOverload
    nonisolated public func accessibilityInputLabels<S: StringProtocol>(_ inputLabels: [S]) -> Self {
        updatingAttachment { $0.inputLabels = inputLabels.map { .verbatim(String($0)) } }
    }

    /// Adds an accessibility scroll action to the view.
    nonisolated public func accessibilityScrollAction(_ handler: @escaping (Edge) -> Void) -> Self {
        updatingAttachment { $0.scrollAction = handler }
    }

    /// Sets the activation point for an element in local coordinates.
    nonisolated public func accessibilityActivationPoint(_ activationPoint: CGPoint) -> Self {
        updatingAttachment { $0.activationPoint = .point(activationPoint) }
    }

    /// Sets the activation point for an element in unit coordinates.
    nonisolated public func accessibilityActivationPoint(_ activationPoint: UnitPoint) -> Self {
        updatingAttachment { $0.activationPoint = .unitPoint(activationPoint) }
    }
}

// MARK: - User Interaction

@available(OpenSwiftUI_v3_0, *)
extension View {
    /// Explicitly sets whether this accessibility element responds to user interaction
    /// and would thus be interacted with by technologies such as Switch Control,
    /// Voice Control, or Full Keyboard Access.
    nonisolated public func accessibilityRespondsToUserInteraction(
        _ respondsToUserInteraction: Bool = true
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(respondsToUserInteraction: respondsToUserInteraction))
    }
}

@available(OpenSwiftUI_v3_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Explicitly sets whether this accessibility element responds to user interaction.
    nonisolated public func accessibilityRespondsToUserInteraction(
        _ respondsToUserInteraction: Bool = true
    ) -> Self {
        updatingAttachment { $0.respondsToUserInteraction = respondsToUserInteraction }
    }
}

// MARK: - Conditional (isEnabled) Modifiers

@available(OpenSwiftUI_v6_0, *)
extension View {
    nonisolated public func accessibilityLabel(
        _ label: Text,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(label: isEnabled ? .text(label) : nil))
    }

    nonisolated public func accessibilityLabel(
        _ labelKey: LocalizedStringKey,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(label: isEnabled ? .localized(labelKey) : nil))
    }

    nonisolated public func accessibilityValue(
        _ valueDescription: Text,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(value: isEnabled ? .text(valueDescription) : nil))
    }

    nonisolated public func accessibilityValue(
        _ valueKey: LocalizedStringKey,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(value: isEnabled ? .localized(valueKey) : nil))
    }

    @_disfavoredOverload
    nonisolated public func accessibilityValue<S: StringProtocol>(
        _ value: S,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(value: isEnabled ? .verbatim(String(value)) : nil))
    }

    nonisolated public func accessibilityHint(
        _ hint: Text,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(hint: isEnabled ? .text(hint) : nil))
    }

    nonisolated public func accessibilityHint(
        _ hintKey: LocalizedStringKey,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(hint: isEnabled ? .localized(hintKey) : nil))
    }

    @_disfavoredOverload
    nonisolated public func accessibilityHint<S: StringProtocol>(
        _ hint: S,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(hint: isEnabled ? .verbatim(String(hint)) : nil))
    }

    nonisolated public func accessibilityHidden(
        _ hidden: Bool,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        attaching(AccessibilityAttachment(isHidden: isEnabled ? hidden : false))
    }
}

@available(OpenSwiftUI_v6_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    nonisolated public func accessibilityLabel(_ label: Text, isEnabled: Bool) -> Self {
        isEnabled ? accessibilityLabel(label) : self
    }

    nonisolated public func accessibilityLabel(_ labelKey: LocalizedStringKey, isEnabled: Bool) -> Self {
        isEnabled ? accessibilityLabel(labelKey) : self
    }

    @_disfavoredOverload
    nonisolated public func accessibilityLabel<S: StringProtocol>(_ label: S, isEnabled: Bool) -> Self {
        isEnabled ? accessibilityLabel(label) : self
    }

    nonisolated public func accessibilityValue(_ valueDescription: Text, isEnabled: Bool) -> Self {
        isEnabled ? accessibilityValue(valueDescription) : self
    }

    @_disfavoredOverload
    nonisolated public func accessibilityValue<S: StringProtocol>(_ value: S, isEnabled: Bool) -> Self {
        isEnabled ? accessibilityValue(value) : self
    }

    nonisolated public func accessibilityHint(_ hintKey: LocalizedStringKey, isEnabled: Bool) -> Self {
        isEnabled ? accessibilityHint(hintKey) : self
    }

    @_disfavoredOverload
    nonisolated public func accessibilityHint<S: StringProtocol>(_ hint: S, isEnabled: Bool) -> Self {
        isEnabled ? accessibilityHint(hint) : self
    }

    nonisolated public func accessibilityHidden(_ hidden: Bool, isEnabled: Bool) -> Self {
        isEnabled ? accessibilityHidden(hidden) : self
    }
}
