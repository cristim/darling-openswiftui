//
//  WidgetConfiguration.swift
//  OpenSwiftUI
//
//  Written from the public SwiftUI interface.
//  Status: WIP (no host shows widgets yet)

import OpenAttributeGraphShims
import OpenSwiftUICore

// MARK: - Widget

/// Something an app shows outside its windows, described by its configuration.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@MainActor
@preconcurrency
public protocol Widget {

    associatedtype Body: WidgetConfiguration

    init()

    var body: Body { get }
}

// MARK: - WidgetConfiguration

/// The content of a widget and how it is updated.
///
/// A configuration is composed of other configurations in its `body`. The
/// last one makes its own outputs, as ``EmptyWidgetConfiguration`` does.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@MainActor
@preconcurrency
public protocol WidgetConfiguration {

    associatedtype Body: WidgetConfiguration

    var body: Body { get }

    nonisolated static func _makeWidgetConfiguration(
        widget: _GraphValue<Self>,
        inputs: _WidgetInputs
    ) -> _WidgetOutputs
}

@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
extension WidgetConfiguration {

    nonisolated public static func _makeWidgetConfiguration(
        widget: _GraphValue<Self>,
        inputs: _WidgetInputs
    ) -> _WidgetOutputs {
        precondition(
            Metadata(Self.self).isValueType,
            "widget configurations must be value types: \(Self.self)"
        )
        let fields = DynamicPropertyCache.fields(of: Self.self)
        var inputs = inputs
        let (body, buffer) = WidgetConfigurationBodyAccessor<Self>()
            .makeBody(container: widget, inputs: &inputs.base, fields: fields)
        defer {
            buffer?.traceMountedProperties(to: widget, fields: fields)
        }
        return Body._makeWidgetConfiguration(widget: body, inputs: inputs)
    }
}

@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
extension Never: WidgetConfiguration {}

// MARK: - EmptyWidgetConfiguration

/// A configuration without a widget.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@frozen
public struct EmptyWidgetConfiguration: WidgetConfiguration {
    @inlinable
    nonisolated public init() {}

    nonisolated public static func _makeWidgetConfiguration(
        widget: _GraphValue<EmptyWidgetConfiguration>,
        inputs: _WidgetInputs
    ) -> _WidgetOutputs {
        .init()
    }

    public var body: Never {
        preconditionFailure("an empty widget configuration has no body")
    }
}

// MARK: - _WidgetInputs

/// Inputs used for creating attributes of a widget configuration.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
public struct _WidgetInputs {
    package var base: _GraphInputs

    package init(base: _GraphInputs) {
        self.base = base
    }
}

@available(*, unavailable)
extension _WidgetInputs: Sendable {}

// MARK: - _WidgetOutputs

/// Outputs of the attributes of a widget configuration.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
public struct _WidgetOutputs {
    package init() {}
}

@available(*, unavailable)
extension _WidgetOutputs: Sendable {}

// MARK: - WidgetConfigurationBodyAccessor

@available(tvOS, unavailable)
private struct WidgetConfigurationBodyAccessor<Content>: BodyAccessor where Content: WidgetConfiguration {
    typealias Container = Content

    typealias Body = Content.Body

    func updateBody(of container: Content, changed: Bool) {
        guard changed else {
            return
        }
        setBody {
            container.body
        }
    }
}
