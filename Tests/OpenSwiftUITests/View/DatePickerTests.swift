// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
import OpenSwiftUI
import Testing

@MainActor
private func datePickers(in view: NSView) -> [NSDatePicker] {
    ((view as? NSDatePicker).map { [$0] } ?? []) + view.subviews.flatMap { datePickers(in: $0) }
}

@MainActor
private final class Model {
    var date = Date(timeIntervalSinceReferenceDate: 100_000)
    var latest = Date.distantFuture
    var binding: Binding<Date> { Binding(get: { self.date }, set: { self.date = min($0, self.latest) }) }
}

@MainActor
@Suite(.serialized)
struct DatePickerTests {
    private func show(_ content: some View) throws -> (NSView, NSDatePicker) {
        _ = NSApplication.shared
        let host = NSHostingView(rootView: content)
        host.frame = CGRect(x: 0, y: 0, width: 400, height: 100)
        host.layoutSubtreeIfNeeded()
        return (host, try #require(datePickers(in: host).first))
    }

    @Test
    func showsTheRequestedComponents() throws {
        let cases: [(DatePickerComponents, UInt)] = [
            (.date, 0xE0),
            (.hourAndMinute, 0x0C),
            ([.date, .hourAndMinute], 0xEC),
        ]
        for (components, elements) in cases {
            let model = Model()
            let content = DatePicker("Start", selection: model.binding, displayedComponents: components)
            let (host, picker) = try show(content)
            #expect(picker.datePickerElements.rawValue == elements)
            #expect(picker.dateValue == model.date)
            #expect(picker.frame.width > 0 && picker.frame.width < host.frame.width)
        }
    }

    @Test
    func aPickedDateReachesTheBindingAndARefusedOneIsTakenBack() throws {
        let model = Model()
        let (host, picker) = try show(DatePicker("Start", selection: model.binding))
        let picked = Date(timeIntervalSinceReferenceDate: 200_000)
        picker.dateValue = picked
        #expect(picker.sendAction(picker.action, to: picker.target))
        #expect(model.date == picked)

        model.latest = Date(timeIntervalSinceReferenceDate: 250_000)
        picker.dateValue = Date(timeIntervalSinceReferenceDate: 300_000)
        #expect(picker.sendAction(picker.action, to: picker.target))
        #expect(model.date == model.latest)
        #expect(picker.dateValue == model.latest)
        withExtendedLifetime(host) {}
    }

    @Test
    func theLabelTakesSpaceUnlessItIsHidden() throws {
        let content = DatePicker("Start", selection: Model().binding)
        let labeled = NSHostingView(rootView: content.fixedSize()).fittingSize.width
        let hidden = NSHostingView(rootView: content.labelsHidden().fixedSize()).fittingSize.width
        let bare = try show(content.labelsHidden().fixedSize()).1.frame.width
        // The frame of the control is a few points wider than the space it takes.
        #expect(hidden > 0 && abs(hidden - bare) < 10)
        #expect(labeled > hidden + 10)
    }

    @Test
    func followsTheEnvironment() throws {
        let zone = try #require(TimeZone(secondsFromGMT: 3 * 3600))
        let content = DatePicker("Start", selection: Model().binding)
            .environment(\.timeZone, zone)
            .environment(\.calendar, Calendar(identifier: .buddhist))
            .environment(\.locale, Locale(identifier: "ro_RO"))
            .disabled(true)
        let (host, picker) = try show(content)
        #expect(picker.timeZone == zone)
        #expect(picker.calendar?.timeZone == zone)
        #expect(picker.calendar?.identifier == .buddhist)
        #expect(picker.locale?.identifier == "ro_RO")
        #expect(!picker.isEnabled)
        withExtendedLifetime(host) {}
    }

    @Test
    func externalBindingChangeUpdatesThePicker() throws {
        let model = Model()
        let host = NSHostingView(rootView: DatePicker("Start", selection: model.binding))
        host.frame = CGRect(x: 0, y: 0, width: 400, height: 100)
        host.layoutSubtreeIfNeeded()
        let picker = try #require(datePickers(in: host).first)
        let updated = Date(timeIntervalSinceReferenceDate: 400_000)
        model.date = updated
        host.rootView = DatePicker("Start", selection: model.binding)
        host.layoutSubtreeIfNeeded()
        #expect(picker.dateValue == updated)
    }

    @Test
    func disabledPickerIgnoresSentActions() throws {
        let model = Model()
        let initial = model.date
        let (host, picker) = try show(DatePicker("Start", selection: model.binding).disabled(true))
        #expect(!picker.isEnabled)
        picker.dateValue = Date(timeIntervalSinceReferenceDate: 500_000)
        picker.sendAction(picker.action, to: picker.target)
        #expect(model.date == initial)
        #expect(picker.dateValue == initial)
        withExtendedLifetime(host) {}
    }

    @Test
    func datePickerStylesMapToAppKitStyles() throws {
        let model = Model()
        let (hField, pField) = try show(DatePicker("Start", selection: model.binding).datePickerStyle(.field))
        #expect(pField.datePickerStyle == .textField)
        let (hGraph, pGraph) = try show(DatePicker("Start", selection: model.binding).datePickerStyle(.graphical))
        #expect(pGraph.datePickerStyle == .clockAndCalendar)
        let (hAuto, pAuto) = try show(DatePicker("Start", selection: model.binding).datePickerStyle(.automatic))
        #expect(pAuto.datePickerStyle == .textFieldAndStepper)
        withExtendedLifetime((hField, hGraph, hAuto)) {}
    }

    @Test
    func closedRangeAndCustomLabelClampDisplayAndActions() throws {
        let model = Model()
        let low = Date(timeIntervalSinceReferenceDate: 150_000)
        let high = Date(timeIntervalSinceReferenceDate: 250_000)
        // Initial model.date (100_000) is below low, so display clamps to low.
        let (host, picker) = try show(
            DatePicker(selection: model.binding, in: low ... high) { Text("When") }
        )
        #expect(picker.minDate == low)
        #expect(picker.maxDate == high)
        #expect(picker.dateValue == low)

        // Action above upper bound clamps to high.
        picker.dateValue = Date(timeIntervalSinceReferenceDate: 400_000)
        #expect(picker.sendAction(picker.action, to: picker.target))
        #expect(model.date == high)
        #expect(picker.dateValue == high)
        withExtendedLifetime(host) {}
    }
}
#endif
