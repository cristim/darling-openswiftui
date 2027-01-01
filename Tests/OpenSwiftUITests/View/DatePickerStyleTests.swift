// Copyright (C) 2026 Darling contributors

#if !os(tvOS) && !os(watchOS)
import Foundation
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

#if os(macOS)
import AppKit
#endif

private struct RecordingDatePickerStyle: DatePickerStyle {
    let onMakeBody: (DatePickerStyleConfiguration) -> Void

    func makeBody(configuration: Configuration) -> some View {
        onMakeBody(configuration)
        return configuration.label
    }
}

@MainActor
@Suite(.serialized, .tags(.aigc))
struct DatePickerStyleTests {
    @Test
    @available(OpenSwiftUI_v2_0, *)
    func rangeAndTitledInitializersStoreBoundsAndDisambiguateTitle() {
        var date = Date(timeIntervalSinceReferenceDate: 100_000)
        let binding = Binding(get: { date }, set: { date = $0 })
        let low = Date(timeIntervalSinceReferenceDate: 50_000)
        let high = Date(timeIntervalSinceReferenceDate: 150_000)
        let dynTitle = "DynamicRange"

        let unboundedStr = DatePicker(dynTitle, selection: binding)
        #expect(unboundedStr.minimumDate == nil)
        #expect(unboundedStr.maximumDate == nil)
        #expect(unboundedStr.label == Text(verbatim: "DynamicRange"))
        #expect(unboundedStr.label != Text("DynamicRange"))

        let closedKey = DatePicker("RangeKey", selection: binding, in: low ... high)
        #expect(closedKey.minimumDate == low)
        #expect(closedKey.maximumDate == high)
        #expect(closedKey.label == Text(LocalizedStringKey("RangeKey")))

        let closedStr = DatePicker(dynTitle, selection: binding, in: low ... high)
        #expect(closedStr.minimumDate == low)
        #expect(closedStr.maximumDate == high)
        #expect(closedStr.label == Text(verbatim: "DynamicRange"))
        #expect(closedStr.label != Text("DynamicRange"))

        let fromLow = DatePicker(selection: binding, in: low...) { Text("From") }
        #expect(fromLow.minimumDate == low)
        #expect(fromLow.maximumDate == nil)

        let throughHigh = DatePicker(selection: binding, in: ...high) { Text("Through") }
        #expect(throughHigh.minimumDate == nil)
        #expect(throughHigh.maximumDate == high)

        let fromKey = DatePicker("FromKey", selection: binding, in: low...)
        #expect(fromKey.minimumDate == low)
        #expect(fromKey.maximumDate == nil)
        #expect(fromKey.label == Text(LocalizedStringKey("FromKey")))

        let fromStr = DatePicker(dynTitle, selection: binding, in: low...)
        #expect(fromStr.minimumDate == low)
        #expect(fromStr.maximumDate == nil)
        #expect(fromStr.label == Text(verbatim: "DynamicRange"))

        let throughKey = DatePicker("ThroughKey", selection: binding, in: ...high)
        #expect(throughKey.minimumDate == nil)
        #expect(throughKey.maximumDate == high)
        #expect(throughKey.label == Text(LocalizedStringKey("ThroughKey")))

        let throughStr = DatePicker(dynTitle, selection: binding, in: ...high)
        #expect(throughStr.minimumDate == nil)
        #expect(throughStr.maximumDate == high)
        #expect(throughStr.label == Text(verbatim: "DynamicRange"))
    }

    @Test
    @available(OpenSwiftUI_v2_0, *)
    func compactStyleAndCustomStyleProtocolConformanceWork() {
        var date = Date(timeIntervalSinceReferenceDate: 100_000)
        let binding = Binding(get: { date }, set: { date = $0 })
        let low = Date(timeIntervalSinceReferenceDate: 50_000)
        let high = Date(timeIntervalSinceReferenceDate: 200_000)

        let compact = CompactDatePickerStyle()
        let staticCompact: CompactDatePickerStyle = .compact
        let _: any DatePickerStyle = compact
        let _: any DatePickerStyle = staticCompact

        var capturedMin: Date?
        var capturedMax: Date?
        var capturedComponents: DatePickerComponents?
        let custom = RecordingDatePickerStyle { config in
            capturedMin = config.minimumDate
            capturedMax = config.maximumDate
            capturedComponents = config.displayedComponents
            config.$selection.wrappedValue = high
        }

        let config = DatePickerStyleConfiguration(
            label: AnyView(Text("When")),
            selection: binding,
            displayedComponents: [.date],
            minimumDate: low,
            maximumDate: high
        )
        _ = custom.makeBody(configuration: config)
        #expect(capturedMin == low)
        #expect(capturedMax == high)
        #expect(capturedComponents == [.date])
        #expect(date == high)

        // Default _body(configuration:) returns EmptyView for styles using _Body == EmptyView.
        let legacyPicker = DatePicker(selection: binding) { _DatePickerStyleLabel() }
        let legacyBody: EmptyView = custom._body(configuration: legacyPicker)
        _ = legacyBody
    }

    #if os(macOS)
    @Test
    @available(OpenSwiftUI_v2_0, *)
    func customDatePickerStyleReceivesConfigurationThroughDatePickerBody() throws {
        _ = NSApplication.shared
        var date = Date(timeIntervalSinceReferenceDate: 100_000)
        let binding = Binding(get: { date }, set: { date = $0 })
        let low = Date(timeIntervalSinceReferenceDate: 50_000)
        let high = Date(timeIntervalSinceReferenceDate: 250_000)

        var invoked = false
        var capturedMin: Date?
        var capturedMax: Date?
        var capturedComponents: DatePickerComponents?
        var capturedSelection: Date?
        var capturedBinding: Binding<Date>?
        let custom = RecordingDatePickerStyle { config in
            invoked = true
            capturedMin = config.minimumDate
            capturedMax = config.maximumDate
            capturedComponents = config.displayedComponents
            capturedSelection = capturedSelection ?? config.selection
            capturedBinding = config.$selection
        }

        let host = NSHostingView(
            rootView: DatePicker("Event", selection: binding, in: low ... high, displayedComponents: [.date])
                .datePickerStyle(custom)
        )
        host.frame = CGRect(x: 0, y: 0, width: 300, height: 80)
        host.layoutSubtreeIfNeeded()

        #expect(invoked)
        #expect(capturedMin == low)
        #expect(capturedMax == high)
        #expect(capturedComponents == [.date])
        #expect(capturedSelection == Date(timeIntervalSinceReferenceDate: 100_000))
        try #require(capturedBinding).wrappedValue = high
        #expect(date == high)
        #expect(firstDatePicker(in: host) == nil)
        withExtendedLifetime(host) {}
    }

    @Test
    @available(OpenSwiftUI_v2_0, *)
    func partialRangesAndCompactStyleConfigureAppKitPicker() throws {
        _ = NSApplication.shared
        var date = Date(timeIntervalSinceReferenceDate: 100_000)
        let binding = Binding(get: { date }, set: { date = $0 })
        let low = Date(timeIntervalSinceReferenceDate: 150_000)
        let high = Date(timeIntervalSinceReferenceDate: 80_000)

        let hostLow = NSHostingView(
            rootView: DatePicker("After", selection: binding, in: low...).datePickerStyle(.compact)
        )
        hostLow.frame = CGRect(x: 0, y: 0, width: 400, height: 100)
        hostLow.layoutSubtreeIfNeeded()
        let pickerLow = try #require(firstDatePicker(in: hostLow))
        #expect(pickerLow.datePickerStyle == .textFieldAndStepper)
        #expect(pickerLow.minDate == low)
        #expect(pickerLow.maxDate == nil)
        #expect(pickerLow.dateValue == low)

        let hostHigh = NSHostingView(
            rootView: DatePicker("Before", selection: binding, in: ...high)
        )
        hostHigh.frame = CGRect(x: 0, y: 0, width: 400, height: 100)
        hostHigh.layoutSubtreeIfNeeded()
        let pickerHigh = try #require(firstDatePicker(in: hostHigh))
        #expect(pickerHigh.minDate == nil)
        #expect(pickerHigh.maxDate == high)
        #expect(pickerHigh.dateValue == high)
        withExtendedLifetime((hostLow, hostHigh)) {}
    }

    private func firstDatePicker(in view: NSView) -> NSDatePicker? {
        if let picker = view as? NSDatePicker {
            return picker
        }
        for subview in view.subviews {
            if let match = firstDatePicker(in: subview) {
                return match
            }
        }
        return nil
    }
    #endif
}
#endif
