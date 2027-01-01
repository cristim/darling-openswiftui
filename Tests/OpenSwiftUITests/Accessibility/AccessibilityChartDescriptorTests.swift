//
//  AccessibilityChartDescriptorTests.swift
//  OpenSwiftUITests

#if canImport(Accessibility)

import Accessibility
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import Testing

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
private struct DefaultUpdateChartRepresentable: AXChartDescriptorRepresentable {
    var title: String

    func makeChartDescriptor() -> AXChartDescriptor {
        let xAxis = AXCategoricalDataAxisDescriptor(
            title: "Category",
            categoryOrder: ["A", "B"]
        )
        let yAxis = AXNumericDataAxisDescriptor(
            title: "Value",
            range: 0 ... 10,
            gridlinePositions: []
        ) { "\($0)" }
        let points = [
            AXDataPoint(x: "A", y: 3),
            AXDataPoint(x: "B", y: 7),
        ]
        let series = AXDataSeriesDescriptor(
            name: "Series",
            isContinuous: false,
            dataPoints: points
        )
        return AXChartDescriptor(
            title: title,
            summary: "Two points",
            xAxis: xAxis,
            yAxis: yAxis,
            additionalAxes: [],
            series: [series]
        )
    }
}

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
private final class RecordingChartRepresentable: AXChartDescriptorRepresentable {
    var title: String
    var summary: String
    var makeCount = 0
    var updateCount = 0

    init(title: String, summary: String) {
        self.title = title
        self.summary = summary
    }

    func makeChartDescriptor() -> AXChartDescriptor {
        makeCount += 1
        let xAxis = AXCategoricalDataAxisDescriptor(
            title: "Day",
            categoryOrder: ["Mon", "Tue"]
        )
        let series = AXDataSeriesDescriptor(
            name: "Count",
            isContinuous: true,
            dataPoints: [AXDataPoint(x: "Mon", y: 1), AXDataPoint(x: "Tue", y: 2)]
        )
        return AXChartDescriptor(
            title: title,
            summary: summary,
            xAxis: xAxis,
            yAxis: nil,
            additionalAxes: [],
            series: [series]
        )
    }

    func updateChartDescriptor(_ descriptor: AXChartDescriptor) {
        updateCount += 1
        descriptor.title = title
        descriptor.summary = summary
    }
}

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
private func makeViaProtocol<R: AXChartDescriptorRepresentable>(_ rep: R) -> AXChartDescriptor {
    rep.makeChartDescriptor()
}

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
private func updateViaProtocol<R: AXChartDescriptorRepresentable>(
    _ rep: R,
    descriptor: AXChartDescriptor
) {
    rep.updateChartDescriptor(descriptor)
}

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
private func makeChartView<R: AXChartDescriptorRepresentable>(_ rep: R) -> some View {
    Text("Chart").accessibilityChartDescriptor(rep)
}

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
@MainActor
@Suite("AccessibilityChartDescriptor")
struct AccessibilityChartDescriptorTests {
    @Test
    func defaultUpdateIsNoOpViaProtocolDispatch() {
        var rep = DefaultUpdateChartRepresentable(title: "Initial")
        let descriptor = makeViaProtocol(rep)
        #expect(descriptor.title == "Initial")
        #expect(descriptor.summary == "Two points")
        #expect(descriptor.series.count == 1)

        // Mutate both the representable and the descriptor, then invoke through
        // generic protocol witness dispatch to prove the default update is a no-op.
        rep.title = "MutatedRepresentable"
        descriptor.title = "RetainedTitle"
        updateViaProtocol(rep, descriptor: descriptor)
        #expect(descriptor.title == "RetainedTitle")
        #expect(descriptor.summary == "Two points")
    }

    @Test
    func viewModifierAttachesRepresentableFromNonisolatedContext() {
        let rep = DefaultUpdateChartRepresentable(title: "Nonisolated")
        let view = makeChartView(rep)
        let mirror = Mirror(reflecting: view)
        let modifier = mirror.children.first { $0.label == "modifier" }?.value
            as? AccessibilityChartDescriptorModifier<DefaultUpdateChartRepresentable>
        #expect(modifier != nil)
        #expect(modifier?.representable.title == "Nonisolated")
    }

    #if os(macOS)
    @Test
    func hostedViewLifecycleLazyCreatesOnceAndUpdatesInPlace() throws {
        let rep1 = RecordingChartRepresentable(title: "v1", summary: "first")
        let host = NSHostingView(
            rootView: Text("Chart").accessibilityChartDescriptor(rep1).id(1)
        )
        host.viewGraph.addPreference(AccessibilityChartDescriptorKey.self)

        let provider1 = try #require(Update.ensure {
            host.updateGraph()
            return host.viewGraph.preferenceValue(AccessibilityChartDescriptorKey.self)
        })
        // Rendering alone must not eagerly build the descriptor.
        #expect(rep1.makeCount == 0)
        #expect(rep1.updateCount == 0)

        let first = try #require(provider1.chartDescriptor())
        #expect(rep1.makeCount == 1)
        #expect(rep1.updateCount == 0)
        #expect(first.title == "v1")
        #expect(first.summary == "first")

        // Same view identity: @State preserves storage and updates descriptor in place.
        let rep2 = RecordingChartRepresentable(title: "v2", summary: "second")
        host.rootView = Text("Chart").accessibilityChartDescriptor(rep2).id(1)
        let provider2 = try #require(Update.ensure {
            host.updateGraph()
            return host.viewGraph.preferenceValue(AccessibilityChartDescriptorKey.self)
        })
        #expect(rep2.makeCount == 0)
        #expect(rep2.updateCount == 0)
        #expect(provider2.storage === provider1.storage)
        #expect(provider2 != provider1)

        let second = try #require(provider2.chartDescriptor())
        #expect(second === first)
        #expect(rep2.makeCount == 0)
        #expect(rep2.updateCount == 1)
        #expect(second.title == "v2")
        #expect(second.summary == "second")

        // Changing view identity resets @State storage and creates a new descriptor.
        let rep3 = RecordingChartRepresentable(title: "v3", summary: "third")
        host.rootView = Text("Chart").accessibilityChartDescriptor(rep3).id(2)
        let provider3 = try #require(Update.ensure {
            host.updateGraph()
            return host.viewGraph.preferenceValue(AccessibilityChartDescriptorKey.self)
        })
        #expect(provider3.storage !== provider1.storage)

        let third = try #require(provider3.chartDescriptor())
        #expect(third !== first)
        #expect(rep3.makeCount == 1)
        #expect(rep3.updateCount == 0)
        #expect(third.title == "v3")
        #expect(third.summary == "third")
    }
    #endif
}

#endif
