//
//  AccessibilityContentClosureModifiers.swift
//  OpenSwiftUI
//
//  Copyright (C) 2026 Darling contributors

import OpenAttributeGraphShims
import OpenCoreGraphicsShims
@_spi(ForOpenSwiftUIOnly)
@_spi(Private)
public import OpenSwiftUICore

// MARK: - AccessibilityContentSlot

@available(OpenSwiftUI_v6_0, *)
enum AccessibilityContentSlot: Equatable, Sendable {
    case label
    case value
    case hint

    func read(from attachment: AccessibilityAttachment) -> AccessibilityAttachment.Label? {
        switch self {
        case .label: attachment.label
        case .value: attachment.value
        case .hint: attachment.hint
        }
    }

    func write(_ value: AccessibilityAttachment.Label, to attachment: inout AccessibilityAttachment) {
        switch self {
        case .label: attachment.label = value
        case .value: attachment.value = value
        case .hint: attachment.hint = value
        }
    }
}

// MARK: - AccessibilityContentPart

@available(OpenSwiftUI_v6_0, *)
struct AccessibilityContentExtraction {
    var parts: [AccessibilityContentPart]
    var sawExplicitEmpty: Bool
    var sawUnrecognizedView: Bool

    init(
        parts: [AccessibilityContentPart] = [],
        sawExplicitEmpty: Bool = false,
        sawUnrecognizedView: Bool = false
    ) {
        self.parts = parts
        self.sawExplicitEmpty = sawExplicitEmpty
        self.sawUnrecognizedView = sawUnrecognizedView
    }
}

@available(OpenSwiftUI_v6_0, *)
@MainActor
private protocol AccessibilityContentExtractable {
    func extractAccessibilityContent<Base>(
        baseType: Base.Type,
        depth: Int
    ) -> AccessibilityContentExtraction
}

@available(OpenSwiftUI_v6_0, *)
extension Optional: AccessibilityContentExtractable where Wrapped: View {
    @MainActor
    fileprivate func extractAccessibilityContent<Base>(
        baseType: Base.Type,
        depth: Int
    ) -> AccessibilityContentExtraction {
        switch self {
        case .none:
            AccessibilityContentExtraction(sawExplicitEmpty: true)
        case let .some(wrapped):
            AccessibilityContentPart.extractResult(from: wrapped, baseType: baseType, depth: depth + 1)
        }
    }
}

@available(OpenSwiftUI_v6_0, *)
extension ModifiedContent: AccessibilityContentExtractable where Content: View, Modifier: ViewModifier {
    @MainActor
    fileprivate func extractAccessibilityContent<Base>(
        baseType: Base.Type,
        depth: Int
    ) -> AccessibilityContentExtraction {
        if let attachmentModifier = modifier as? AccessibilityAttachmentModifier {
            let attachment = attachmentModifier.storage.value
            if attachment.isHidden {
                return AccessibilityContentExtraction(sawExplicitEmpty: true)
            }
            if let label = attachment.label {
                return AccessibilityContentExtraction(parts: [.attachmentLabel(label)])
            }
        }
        return AccessibilityContentPart.extractResult(from: content, baseType: baseType, depth: depth + 1)
    }
}

@available(OpenSwiftUI_v6_0, *)
extension TupleView: AccessibilityContentExtractable {
    @MainActor
    fileprivate func extractAccessibilityContent<Base>(
        baseType: Base.Type,
        depth: Int
    ) -> AccessibilityContentExtraction {
        let mirror = Mirror(reflecting: value)
        guard mirror.displayStyle == .tuple else {
            return AccessibilityContentPart.extractResult(from: value, baseType: baseType, depth: depth + 1)
        }
        var combined = AccessibilityContentExtraction()
        for child in mirror.children {
            let sub = AccessibilityContentPart.extractResult(from: child.value, baseType: baseType, depth: depth + 1)
            combined.parts.append(contentsOf: sub.parts)
            combined.sawExplicitEmpty = combined.sawExplicitEmpty || sub.sawExplicitEmpty
            combined.sawUnrecognizedView = combined.sawUnrecognizedView || sub.sawUnrecognizedView
        }
        return combined
    }
}

@available(OpenSwiftUI_v6_0, *)
extension _ConditionalContent: AccessibilityContentExtractable {
    @MainActor
    fileprivate func extractAccessibilityContent<Base>(
        baseType: Base.Type,
        depth: Int
    ) -> AccessibilityContentExtraction {
        switch storage {
        case let .trueContent(trueContent):
            AccessibilityContentPart.extractResult(from: trueContent, baseType: baseType, depth: depth + 1)
        case let .falseContent(falseContent):
            AccessibilityContentPart.extractResult(from: falseContent, baseType: baseType, depth: depth + 1)
        }
    }
}

@available(OpenSwiftUI_v6_0, *)
extension Group: AccessibilityContentExtractable where Content: View {
    @MainActor
    fileprivate func extractAccessibilityContent<Base>(
        baseType: Base.Type,
        depth: Int
    ) -> AccessibilityContentExtraction {
        AccessibilityContentPart.extractResult(from: content, baseType: baseType, depth: depth + 1)
    }
}

@available(OpenSwiftUI_v6_0, *)
enum AccessibilityContentPart {
    case placeholder
    case text(Text)
    case attachmentLabel(AccessibilityAttachment.Label)

    @MainActor
    static func extractResult<Base>(
        from value: Any,
        baseType: Base.Type,
        depth: Int = 0
    ) -> AccessibilityContentExtraction {
        guard depth < 16 else {
            return AccessibilityContentExtraction(sawUnrecognizedView: true)
        }
        if value is PlaceholderContentView<Base> {
            return AccessibilityContentExtraction(parts: [.placeholder])
        }
        if let text = value as? Text {
            return AccessibilityContentExtraction(parts: [.text(text)])
        }
        if value is EmptyView {
            return AccessibilityContentExtraction(sawExplicitEmpty: true)
        }
        if let extractable = value as? any AccessibilityContentExtractable {
            return extractable.extractAccessibilityContent(baseType: baseType, depth: depth)
        }
        return AccessibilityContentExtraction(sawUnrecognizedView: true)
    }

    static func resolveCombined(
        extraction: AccessibilityContentExtraction,
        placeholderText: String?,
        in environment: EnvironmentValues
    ) -> String? {
        if extraction.parts.isEmpty {
            if extraction.sawExplicitEmpty && !extraction.sawUnrecognizedView {
                return ""
            }
            return nil
        }
        var pieces: [String] = []
        var sawNonPlaceholder = false
        for part in extraction.parts {
            switch part {
            case .placeholder:
                if let placeholderText, !placeholderText.isEmpty {
                    pieces.append(placeholderText)
                }
            case let .text(text):
                sawNonPlaceholder = true
                let resolved = (text.storedAccessibilityLabel ?? text).resolveString(in: environment)
                if !resolved.isEmpty {
                    pieces.append(resolved)
                }
            case let .attachmentLabel(label):
                sawNonPlaceholder = true
                if case let .verbatim(resolved) = label.resolved(in: environment), !resolved.isEmpty {
                    pieces.append(resolved)
                }
            }
        }
        if pieces.isEmpty {
            return sawNonPlaceholder ? "" : nil
        }
        return pieces.joined(separator: ", ")
    }
}

// MARK: - AccessibilityContentClosureModifier

@available(OpenSwiftUI_v6_0, *)
nonisolated struct AccessibilityContentClosureModifier<Base: View, LabelContent: View>: PrimitiveViewModifier, MultiViewModifier {
    let slot: AccessibilityContentSlot
    let labelContent: LabelContent

    init(slot: AccessibilityContentSlot, labelContent: LabelContent) {
        self.slot = slot
        self.labelContent = labelContent
    }

    nonisolated static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var outputs = body(_Graph(), inputs)
        outputs.preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: AccessibilityAttachment.Key.self,
            transform: Attribute(ContentPreference(
                modifier: modifier.value,
                environment: inputs.environment,
                size: inputs.animatedSize(),
                position: inputs.animatedPosition(),
                transform: inputs.transform,
                view: [inputs.position.identifier, inputs.size.identifier]
            ))
        )
        return outputs
    }

    nonisolated static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        makeMultiViewList(modifier: modifier, inputs: inputs, body: body)
    }

    private struct ContentPreference: Rule {
        @Attribute var modifier: AccessibilityContentClosureModifier<Base, LabelContent>
        @Attribute var environment: EnvironmentValues
        @Attribute var size: ViewSize
        @Attribute var position: ViewOrigin
        @Attribute var transform: ViewTransform
        let view: [AnyAttribute]

        var value: (inout AccessibilityAttachment.Tree) -> Void {
            let slot = modifier.slot
            let labelContent = modifier.labelContent
            let extraction = MainActor.assumeIsolated {
                AccessibilityContentPart.extractResult(from: labelContent, baseType: Base.self)
            }
            let env = environment
            var rect = CGRect(origin: .zero, size: size.value)
            rect.convert(to: .global, transform: transform.withPosition(position))
            let viewIDs = view
            return { tree in
                let placeholderText = Self.extractExistingText(
                    from: tree,
                    slot: slot,
                    viewIDs: viewIDs,
                    in: env
                )
                guard let combined = AccessibilityContentPart.resolveCombined(
                    extraction: extraction,
                    placeholderText: placeholderText,
                    in: env
                ) else {
                    return
                }
                var attachment = AccessibilityAttachment()
                slot.write(.verbatim(combined), to: &attachment)
                attachment.view = viewIDs
                attachment.frame = rect
                tree = .attachment(attachment, tree)
            }
        }

        private static func extractExistingText(
            from tree: AccessibilityAttachment.Tree,
            slot: AccessibilityContentSlot,
            viewIDs: [AnyAttribute],
            in environment: EnvironmentValues
        ) -> String? {
            switch tree {
            case .empty, .branch:
                return nil
            case let .attachment(attachment, child):
                if attachment.isHidden {
                    return nil
                }
                guard attachment.view == viewIDs else {
                    return nil
                }
                if let label = slot.read(from: attachment) {
                    if case let .verbatim(text) = label.resolved(in: environment) {
                        return text.isEmpty ? nil : text
                    }
                    return nil
                }
                if let behavior = attachment.behavior {
                    guard behavior == .combine else {
                        return nil
                    }
                    let combined = attachment.combined(with: child.merged().combinableAttachments)
                    if let label = slot.read(from: combined),
                       case let .verbatim(text) = label.resolved(in: environment)
                    {
                        return text.isEmpty ? nil : text
                    }
                    return nil
                }
                return extractExistingText(from: child, slot: slot, viewIDs: viewIDs, in: environment)
            }
        }
    }
}

// MARK: - View Extension

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Adds a label to the view that describes its contents, using a view
    /// builder that receives a placeholder representing the view's default
    /// accessibility label.
    nonisolated public func accessibilityLabel<V>(
        @ViewBuilder content: (_ label: PlaceholderContentView<Self>) -> V
    ) -> some View where V: View {
        modifier(
            AccessibilityContentClosureModifier<Self, V>(
                slot: .label,
                labelContent: content(PlaceholderContentView<Self>())
            )
        )
    }

    /// Adds a textual description of the value that the view contains, using
    /// a view builder that receives a placeholder representing the view's
    /// default accessibility value.
    nonisolated public func accessibilityValue<V>(
        @ViewBuilder content: (_ value: PlaceholderContentView<Self>) -> V
    ) -> some View where V: View {
        modifier(
            AccessibilityContentClosureModifier<Self, V>(
                slot: .value,
                labelContent: content(PlaceholderContentView<Self>())
            )
        )
    }

    /// Communicates to the user what happens after performing the view's action,
    /// using a view builder that receives a placeholder representing the view's
    /// default accessibility hint.
    nonisolated public func accessibilityHint<V>(
        @ViewBuilder content: (_ hint: PlaceholderContentView<Self>) -> V
    ) -> some View where V: View {
        modifier(
            AccessibilityContentClosureModifier<Self, V>(
                slot: .hint,
                labelContent: content(PlaceholderContentView<Self>())
            )
        )
    }
}
