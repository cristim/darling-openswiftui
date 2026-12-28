//
//  WidgetConfigurationTests.swift
//  OpenSwiftUITests

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly) @testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly) @testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct WidgetConfigurationTests {
    /// Stands for a configuration a framework provides: it has no body and makes its own outputs.
    private struct Leaf: WidgetConfiguration {
        nonisolated(unsafe) static var made: [String] = []

        var kind: String

        nonisolated static func _makeWidgetConfiguration(
            widget: _GraphValue<Leaf>,
            inputs: _WidgetInputs
        ) -> _WidgetOutputs {
            made.append(widget.value.value.kind)
            return .init()
        }

        var body: Never { preconditionFailure("never asked") }
    }

    private struct Inner: WidgetConfiguration {
        @Environment(\.isEnabled) var isEnabled
        var kind: String

        var body: some WidgetConfiguration { Leaf(kind: "\(kind).\(isEnabled)") }
    }

    private struct Outer: WidgetConfiguration {
        var body: some WidgetConfiguration { Inner(kind: "outer") }
    }

    private struct Ending: WidgetConfiguration {
        var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
    }

    private struct Example: Widget {
        var body: some WidgetConfiguration { Outer() }
    }

    private func make<C: WidgetConfiguration>(_ configuration: C) {
        let host = GraphHost(data: .init())
        host.globalSubgraph.apply {
            // Not the default, so that it shows whether the environment arrives.
            var environment = EnvironmentValues()
            environment.isEnabled = false
            var inputs = host.graphInputs
            inputs.environment = Attribute(value: environment)
            _ = C._makeWidgetConfiguration(
                widget: _GraphValue(Attribute(value: configuration)),
                inputs: _WidgetInputs(base: inputs)
            )
        }
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    func bodiesAreFollowedToTheProvidedConfiguration() {
        Leaf.made = []
        make(Example().body)
        #expect(Leaf.made == ["outer.false"])
    }

    @Test
    func emptyConfigurationEndsAComposition() {
        make(Ending())
        #expect(EmptyWidgetConfiguration.Body.self == Never.self)
    }

    @Test
    func placementsAreEqualByKind() {
        let widget = ContainerBackgroundPlacement(name: "widget")
        #expect(widget == ContainerBackgroundPlacement(name: "widget"))
        #expect(widget != ContainerBackgroundPlacement(name: "other"))
        #expect(Set([widget, widget]).count == 1)
        #if os(macOS)
        if #available(macOS 15.0, *) {
            #expect(ContainerBackgroundPlacement.window != widget)
        }
        #endif
    }

    @Test
    func containerBackgroundKeepsTheView() {
        let view = EmptyView().containerBackground(Color.red, for: ContainerBackgroundPlacement(name: "widget"))
        #expect(view is EmptyView)
        let other = EmptyView().containerBackground(for: ContainerBackgroundPlacement(name: "widget")) { Color.red }
        #expect(other is EmptyView)
    }
}
