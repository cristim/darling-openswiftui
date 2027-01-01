//
//  AnchorWritingModifier.swift
//  OpenSwiftUICore
//
//  Status: Complete
//  GUESS: the stored properties and initializer of _AnchorWritingModifier;
//  only its name and that it has two generic parameters are known.

import OpenAttributeGraphShims
import OpenCoreGraphicsShims

// MARK: - _AnchorWritingModifier

/// A modifier that sets a preference to a value made from an anchor in the
/// coordinate space of the content.
@available(OpenSwiftUI_v1_0, *)
@frozen
public struct _AnchorWritingModifier<AnchorValue, Key>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Key: PreferenceKey {
    public typealias Body = Never

    public var anchor: Anchor<AnchorValue>.Source

    public var transform: (Anchor<AnchorValue>) -> Key.Value

    @inlinable
    public init(anchor: Anchor<AnchorValue>.Source, transform: @escaping (Anchor<AnchorValue>) -> Key.Value) {
        self.anchor = anchor
        self.transform = transform
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var newInputs = inputs
        newInputs.preferences.remove(Key.self)
        var outputs = body(_Graph(), newInputs)
        outputs.preferences.makePreferenceWriter(
            inputs: inputs.preferences,
            key: Key.self,
            value: Attribute(AnchorPreference(
                modifier: modifier.value,
                position: inputs.animatedPosition(),
                size: inputs.animatedCGSize(),
                transform: inputs.transform
            ))
        )
        return outputs
    }
}

@available(*, unavailable)
extension _AnchorWritingModifier: Sendable {}

// MARK: - AnchorPreference

private struct AnchorPreference<AnchorValue, Key>: Rule, AsyncAttribute where Key: PreferenceKey {
    @Attribute var modifier: _AnchorWritingModifier<AnchorValue, Key>
    @Attribute var position: ViewOrigin
    @Attribute var size: CGSize
    @Attribute var transform: ViewTransform

    var value: Key.Value {
        let anchor = modifier.anchor.prepare(
            geometry: AnchorGeometry(
                position: $position,
                size: $size,
                transform: $transform
            )
        )
        return $modifier.syncMainIfReferences { modifier in
            withObservation {
                modifier.transform(anchor)
            }
        }
    }
}

// MARK: - _AnchorTransformModifier

/// A modifier that edits a preference with an anchor in the coordinate space of
/// the content.
@available(OpenSwiftUI_v1_0, *)
@frozen
public struct _AnchorTransformModifier<AnchorValue, Key>: ViewModifier, MultiViewModifier, PrimitiveViewModifier where Key: PreferenceKey {
    public typealias Body = Never

    public var anchor: Anchor<AnchorValue>.Source

    public var transform: (inout Key.Value, Anchor<AnchorValue>) -> Void

    @inlinable
    public init(anchor: Anchor<AnchorValue>.Source, transform: @escaping (inout Key.Value, Anchor<AnchorValue>) -> Void) {
        self.anchor = anchor
        self.transform = transform
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        var outputs = body(_Graph(), inputs)
        outputs.preferences.makePreferenceTransformer(
            inputs: inputs.preferences,
            key: Key.self,
            transform: Attribute(AnchorTransform(
                modifier: modifier.value,
                position: inputs.animatedPosition(),
                size: inputs.animatedCGSize(),
                transform: inputs.transform
            ))
        )
        return outputs
    }
}

@available(*, unavailable)
extension _AnchorTransformModifier: Sendable {}

// MARK: - AnchorTransform

private struct AnchorTransform<AnchorValue, Key>: Rule, AsyncAttribute where Key: PreferenceKey {
    @Attribute var modifier: _AnchorTransformModifier<AnchorValue, Key>
    @Attribute var position: ViewOrigin
    @Attribute var size: CGSize
    @Attribute var transform: ViewTransform

    var value: (inout Key.Value) -> Void {
        let anchor = modifier.anchor.prepare(
            geometry: AnchorGeometry(
                position: $position,
                size: $size,
                transform: $transform
            )
        )
        let transform = modifier.transform
        return { transform(&$0, anchor) }
    }
}

// MARK: - View + anchorPreference

@available(OpenSwiftUI_v1_0, *)
extension View {
    /// Sets the preference `key` to what `transform` makes of an anchor for a
    /// geometry value of this view. Readers resolve the anchor in their own
    /// coordinate space.
    ///
    /// - Parameters:
    ///   - key: The preference key.
    ///   - value: The geometry the anchor stands for.
    ///   - transform: Turns the anchor into the preference value.
    ///
    /// See https://developer.apple.com/documentation/swiftui/view/anchorpreference(key:value:transform:)
    nonisolated public func anchorPreference<A, K>(
        key _: K.Type = K.self,
        value: Anchor<A>.Source,
        transform: @escaping (Anchor<A>) -> K.Value
    ) -> some View where K: PreferenceKey {
        modifier(_AnchorWritingModifier<A, K>(anchor: value, transform: transform))
    }

    /// Like `anchorPreference`, but `transform` edits the value the content already
    /// has for `key`.
    ///
    /// - Parameters:
    ///   - key: The preference key.
    ///   - value: The geometry the anchor stands for.
    ///   - transform: Edits the value, given the anchor.
    ///
    /// See https://developer.apple.com/documentation/swiftui/view/transformanchorpreference(key:value:transform:)
    @inlinable
    nonisolated public func transformAnchorPreference<A, K>(
        key _: K.Type = K.self,
        value: Anchor<A>.Source,
        transform: @escaping (inout K.Value, Anchor<A>) -> Void
    ) -> some View where K: PreferenceKey {
        modifier(_AnchorTransformModifier<A, K>(anchor: value, transform: transform))
    }
}
