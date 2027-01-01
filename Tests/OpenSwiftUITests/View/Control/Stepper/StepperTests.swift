//
//  StepperTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import Foundation
import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
private func stepper(in view: NSView) -> NSStepper? {
    (view as? NSStepper) ?? view.subviews.lazy.compactMap { stepper(in: $0) }.first
}

@MainActor
private func editableTextField(in view: NSView) -> NSTextField? {
    if let field = view as? NSTextField, field.isEditable {
        return field
    }
    return view.subviews.lazy.compactMap { editableTextField(in: $0) }.first
}

@MainActor
private func hostStepper(_ content: some View) throws -> StepperFixture {
    let host = NSHostingView(rootView: content)
    host.sizingOptions = []
    host.frame = CGRect(x: 0, y: 0, width: 200, height: 40)
    host.layoutSubtreeIfNeeded()
    return StepperFixture(host: host, control: try #require(stepper(in: host)))
}

@MainActor
private final class Model<V: Strideable> {
    var value: V
    let bounds: ClosedRange<V>
    var editing: [Bool] = []

    init(_ value: V, in bounds: ClosedRange<V>) {
        self.value = value
        self.bounds = bounds
    }

    /// The control of a hosting view made for the current value.
    func show(step: V.Stride = 1) throws -> StepperFixture {
        try hostStepper(Stepper(
            "Count",
            value: Binding(get: { self.value }, set: { self.value = $0 }),
            in: bounds,
            step: step,
            onEditingChanged: { self.editing.append($0) }
        ))
    }

    func click(up: Bool, step: V.Stride = 1) throws {
        try show(step: step).click(up: up)
    }
}

@MainActor
private struct StepperFixture {
    /// Keeps the control's target alive.
    let host: NSView
    let control: NSStepper

    /// A click on one half of the control; a disabled half does nothing.
    func click(up: Bool) {
        let changed = up ? control.maxValue : control.minValue
        guard changed != 0 else { return }
        control.doubleValue = changed
        control.sendAction(control.action, to: control.target)
    }
}

@MainActor
@Suite(.tags(.aigc))
struct StepperTests {
    @Test
    func aClickChangesTheValueByTheStep() throws {
        let model = Model(4, in: 0 ... 10)
        try model.click(up: true)
        #expect(model.value == 5)
        try model.click(up: false, step: 3)
        #expect(model.value == 2)
        #expect(model.editing == [true, false, true, false])
    }

    @Test
    func theValueStaysInTheRange() throws {
        let model = Model(9, in: 0 ... 10)
        try model.click(up: true, step: 5)
        #expect(model.value == 10)
        // Nothing is left in this direction, so the control offers none.
        try model.click(up: true)
        #expect(model.value == 10)
        #expect(model.editing == [true, false])
        try model.click(up: false, step: 20)
        #expect(model.value == 0)
    }

    @Test
    func showingAValueAtTheEndOfItsTypeDoesNotOverflow() throws {
        let zero = Model(UInt(0), in: 0 ... 10)
        let atZero = try zero.show()
        #expect(atZero.control.minValue == 0)
        atZero.click(up: true)
        #expect(zero.value == 1)

        let full = Model(UInt8(255), in: 0 ... 255)
        let atFull = try full.show()
        #expect(atFull.control.maxValue == 0)
        atFull.click(up: false)
        #expect(full.value == 254)

        let small = Model(UInt(3), in: 0 ... 10)
        try small.click(up: false, step: 5)
        #expect(small.value == 0)
    }

    @Test
    func aRangeWiderThanTheStepTypeCanBeStepped() throws {
        let unsigned = Model(UInt(0), in: 0 ... UInt.max)
        try unsigned.click(up: true)
        #expect(unsigned.value == 1)
        let signed = Model(Int.max, in: Int.min ... Int.max)
        try signed.click(up: false)
        #expect(signed.value == Int.max - 1)
    }

    @Test
    func aClickStartsFromTheValueAtThatTime() throws {
        let model = Model(4, in: 0 ... 10)
        let fixture = try model.show()
        fixture.click(up: true)
        fixture.click(up: true)
        #expect(model.value == 6)
        model.value = 8
        fixture.click(up: true)
        #expect(model.value == 9)
        model.value = 10
        fixture.click(up: true)
        #expect(model.value == 10)
    }

    @Test
    func aValueOutsideTheRangeOnlyMovesTowardsIt() throws {
        let above = Model(20, in: 0 ... 10)
        let fromAbove = try above.show()
        #expect(fromAbove.control.maxValue == 0)
        fromAbove.click(up: false)
        #expect(above.value == 10)

        let below = Model(-5, in: 0 ... 10)
        let fromBelow = try below.show()
        #expect(fromBelow.control.minValue == 0)
        fromBelow.click(up: true)
        #expect(below.value == 0)
    }

    @Test
    func customLabelRangeInitializerStepsWithinBounds() throws {
        var count = 3
        let fixture = try hostStepper(Stepper(
            value: Binding(get: { count }, set: { count = $0 }),
            in: 0 ... 5,
            step: 2
        ) {
            Text("Custom \(count)")
        })
        fixture.click(up: true)
        #expect(count == 5)
        fixture.click(up: false)
        #expect(count == 3)
    }

    @Test
    func nonPositiveStepDisablesSteppingWithoutTrapping() throws {
        for badStep in [0, -1, Int.min] {
            let model = Model(4, in: 0 ... 10)
            let fixture = try model.show(step: badStep)
            #expect(fixture.control.minValue == 0)
            #expect(fixture.control.maxValue == 0)
            fixture.click(up: true)
            fixture.click(up: false)
            #expect(model.value == 4)
        }
    }

    @Test
    func trailingLabelAndStringTitleActionSteppersInvokeCallbacks() throws {
        var ups = 0
        var downs = 0
        var editing: [Bool] = []
        let trailing = try hostStepper(Stepper(
            onIncrement: { ups += 1 },
            onDecrement: { downs += 1 },
            onEditingChanged: { editing.append($0) }
        ) {
            Text("Custom")
        })
        trailing.click(up: true)
        trailing.click(up: false)
        #expect(ups == 1)
        #expect(downs == 1)
        #expect(editing == [true, false, true, false])

        var strUps = 0
        var strDowns = 0
        var strEditing: [Bool] = []
        let dynTitle = "Volume"
        let both = try hostStepper(Stepper(
            dynTitle,
            onIncrement: { strUps += 1 },
            onDecrement: { strDowns += 1 },
            onEditingChanged: { strEditing.append($0) }
        ))
        both.click(up: true)
        both.click(up: false)
        #expect(strUps == 1)
        #expect(strDowns == 1)
        #expect(strEditing == [true, false, true, false])

        let upOnly = try hostStepper(Stepper(dynTitle, onIncrement: { strUps += 1 }, onDecrement: nil))
        #expect(upOnly.control.minValue == 0)
        #expect(upOnly.control.maxValue == 1)
    }

    @Test
    func unboundedStepperStepsClampsAndHandlesEdgeCases() throws {
        var customCount = 5
        let customFixture = try hostStepper(Stepper(
            value: Binding(get: { customCount }, set: { customCount = $0 }),
            step: 3
        ) {
            Text("Unbounded")
        })
        customFixture.click(up: true)
        #expect(customCount == 8)
        customFixture.click(up: false)
        #expect(customCount == 5)

        // Overshoot clamps to Int8.max, and a second click without re-render stays clamped without trapping.
        var byte: Int8 = 120
        let byteFixture = try hostStepper(Stepper(
            "Byte",
            value: Binding(get: { byte }, set: { byte = $0 }),
            step: 20
        ))
        byteFixture.click(up: true)
        #expect(byte == Int8.max)
        byteFixture.click(up: true)
        #expect(byte == Int8.max)

        var atMax: Int8 = Int8.max
        let dynMax = "Max"
        let maxFixture = try hostStepper(Stepper(dynMax, value: Binding(get: { atMax }, set: { atMax = $0 })))
        #expect(maxFixture.control.maxValue == 0)
        #expect(maxFixture.control.minValue == -1)

        var atMin: Int8 = Int8.min
        let minFixture = try hostStepper(Stepper("Min", value: Binding(get: { atMin }, set: { atMin = $0 })))
        #expect(minFixture.control.minValue == 0)
        #expect(minFixture.control.maxValue == 1)

        var uZero: UInt8 = 0
        let uZeroFixture = try hostStepper(Stepper("UZero", value: Binding(get: { uZero }, set: { uZero = $0 })))
        #expect(uZeroFixture.control.minValue == 0)
        #expect(uZeroFixture.control.maxValue == 1)

        var uMax: UInt8 = UInt8.max
        let uMaxFixture = try hostStepper(Stepper("UMax", value: Binding(get: { uMax }, set: { uMax = $0 })))
        #expect(uMaxFixture.control.maxValue == 0)
        #expect(uMaxFixture.control.minValue == -1)

        for badStep in [0, -1, Int.min] {
            var unchanged = 4
            let badFixture = try hostStepper(Stepper(
                "Bad",
                value: Binding(get: { unchanged }, set: { unchanged = $0 }),
                step: badStep
            ))
            #expect(badFixture.control.minValue == 0)
            #expect(badFixture.control.maxValue == 0)
        }

        var dbl = 1.5
        let dblFixture = try hostStepper(Stepper("Double", value: Binding(get: { dbl }, set: { dbl = $0 }), step: 0.5))
        dblFixture.click(up: true)
        #expect(dbl == 2.0)

        for (badValue, badStep) in [(Double.nan, 1.0), (Double.infinity, 1.0), (1.0, Double.infinity)] {
            var v = badValue
            let nonFinite = try hostStepper(Stepper("NF", value: Binding(get: { v }, set: { v = $0 }), step: badStep))
            #expect(nonFinite.control.minValue == 0)
            #expect(nonFinite.control.maxValue == 0)
        }
    }

    @Test
    @available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
    func parseableFormatStyleSteppersDisplayFormattedValueAndStepWithinBounds() throws {
        var rate = 0.5
        let format = FloatingPointFormatStyle<Double>.number
        let fixture = try hostStepper(Stepper(
            "Rate",
            value: Binding(get: { rate }, set: { rate = $0 }),
            in: 0.0 ... 1.0,
            step: 0.25,
            format: format
        ))
        let field = try #require(editableTextField(in: fixture.host))
        #expect(field.stringValue == format.format(0.5))
        fixture.click(up: true)
        #expect(rate == 0.75)

        var dynRate = 0.9
        let dynTitle = "Gain"
        let dynFixture = try hostStepper(Stepper(
            dynTitle,
            value: Binding(get: { dynRate }, set: { dynRate = $0 }),
            in: 0.0 ... 1.0,
            step: 0.25,
            format: format
        ))
        let dynField = try #require(editableTextField(in: dynFixture.host))
        #expect(dynField.stringValue == format.format(0.9))
        dynFixture.click(up: true)
        #expect(dynRate == 1.0)
    }
}
#endif
