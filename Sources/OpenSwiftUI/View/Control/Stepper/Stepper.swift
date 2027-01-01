// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
public import Foundation
public import OpenSwiftUICore

/// A control that performs increment and decrement actions.
@available(OpenSwiftUI_v1_0, *)
public nonisolated struct Stepper<Label: View>: View {
    private let label: Label
    private let makeFormattedField: (@MainActor () -> AnyView)?
    private let onIncrement: (() -> Void)?
    private let onDecrement: (() -> Void)?
    private let onEditingChanged: (Bool) -> Void

    private init(
        label: Label,
        makeFormattedField: (@MainActor () -> AnyView)?,
        onIncrement: (() -> Void)?,
        onDecrement: (() -> Void)?,
        onEditingChanged: @escaping (Bool) -> Void
    ) {
        self.label = label
        self.makeFormattedField = makeFormattedField
        self.onIncrement = onIncrement
        self.onDecrement = onDecrement
        self.onEditingChanged = onEditingChanged
    }

    /// Creates a stepper with a custom label. A `nil` action disables that direction.
    public init(
        @ViewBuilder label: () -> Label,
        onIncrement: (() -> Void)?,
        onDecrement: (() -> Void)?,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        self.init(
            label: label(),
            makeFormattedField: nil,
            onIncrement: onIncrement,
            onDecrement: onDecrement,
            onEditingChanged: onEditingChanged
        )
    }

    /// Creates a stepper with trailing custom label. A `nil` action disables that direction.
    public init(
        onIncrement: (() -> Void)?,
        onDecrement: (() -> Void)?,
        onEditingChanged: @escaping (Bool) -> Void = { _ in },
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            label: label(),
            makeFormattedField: nil,
            onIncrement: onIncrement,
            onDecrement: onDecrement,
            onEditingChanged: onEditingChanged
        )
    }

    private init<V: Strideable>(
        label: Label,
        makeFormattedField: (@MainActor () -> AnyView)?,
        value: Binding<V>,
        in bounds: ClosedRange<V>,
        step: V.Stride,
        onEditingChanged: @escaping (Bool) -> Void
    ) {
        // GUESS: a step that would leave the range stops at its end.
        // The value is read again on a click, because it can change before the next render.
        func change(up: Bool) -> (() -> Void)? {
            guard step > 0 else { return nil }
            let current = value.wrappedValue
            guard up ? current < bounds.upperBound : current > bounds.lowerBound else { return nil }
            return {
                if let next = steppedValue(value.wrappedValue, by: step, in: bounds, up: up) {
                    value.wrappedValue = next
                }
            }
        }
        self.init(
            label: label,
            makeFormattedField: makeFormattedField,
            onIncrement: change(up: true),
            onDecrement: change(up: false),
            onEditingChanged: onEditingChanged
        )
    }

    @MainActor
    public var body: some View {
        HStack {
            if #available(OpenSwiftUI_v6_0, *) {
                TextFieldLabel(label: label)
            } else {
                label
            }
            if let makeFormattedField {
                makeFormattedField()
            }
            AppKitStepper(onIncrement: onIncrement, onDecrement: onDecrement, onEditingChanged: onEditingChanged)
        }
    }
}

@available(*, unavailable)
extension Stepper: Sendable {}

@available(OpenSwiftUI_v1_0, *)
extension Stepper {
    /// Creates a stepper with a custom label that changes an unbounded value by `step`.
    public init<V>(
        value: Binding<V>,
        step: V.Stride = 1,
        onEditingChanged: @escaping (Bool) -> Void = { _ in },
        @ViewBuilder label: () -> Label
    ) where V: Strideable {
        func change(up: Bool) -> (() -> Void)? {
            guard canStepUnbounded(value.wrappedValue, by: step, up: up) else { return nil }
            return {
                if let next = unboundedSteppedValue(value.wrappedValue, by: step, up: up) {
                    value.wrappedValue = next
                }
            }
        }
        self.init(
            label: label(),
            makeFormattedField: nil,
            onIncrement: change(up: true),
            onDecrement: change(up: false),
            onEditingChanged: onEditingChanged
        )
    }

    /// Creates a stepper with a custom label that changes a value by `step` and keeps it in `bounds`.
    /// At an end of the range, the direction that leaves it is disabled.
    public init<V>(
        value: Binding<V>,
        in bounds: ClosedRange<V>,
        step: V.Stride = 1,
        onEditingChanged: @escaping (Bool) -> Void = { _ in },
        @ViewBuilder label: () -> Label
    ) where V: Strideable {
        self.init(
            label: label(),
            makeFormattedField: nil,
            value: value,
            in: bounds,
            step: step,
            onEditingChanged: onEditingChanged
        )
    }
}

@available(OpenSwiftUI_v1_0, *)
extension Stepper where Label == Text {
    /// Creates a stepper with a localized title. A `nil` action disables that direction.
    public init(
        _ titleKey: LocalizedStringKey,
        onIncrement: (() -> Void)?,
        onDecrement: (() -> Void)?,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        self.init(
            label: { Text(titleKey) },
            onIncrement: onIncrement,
            onDecrement: onDecrement,
            onEditingChanged: onEditingChanged
        )
    }

    /// Creates a stepper with a string title. A `nil` action disables that direction.
    @_disfavoredOverload
    public init<S>(
        _ title: S,
        onIncrement: (() -> Void)?,
        onDecrement: (() -> Void)?,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where S: StringProtocol {
        self.init(
            label: { Text(title) },
            onIncrement: onIncrement,
            onDecrement: onDecrement,
            onEditingChanged: onEditingChanged
        )
    }

    /// Creates a stepper with a localized title that changes an unbounded value by `step`.
    public init<V>(
        _ titleKey: LocalizedStringKey,
        value: Binding<V>,
        step: V.Stride = 1,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where V: Strideable {
        self.init(value: value, step: step, onEditingChanged: onEditingChanged, label: { Text(titleKey) })
    }

    /// Creates a stepper with a string title that changes an unbounded value by `step`.
    @_disfavoredOverload
    public init<S, V>(
        _ title: S,
        value: Binding<V>,
        step: V.Stride = 1,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where S: StringProtocol, V: Strideable {
        self.init(value: value, step: step, onEditingChanged: onEditingChanged, label: { Text(title) })
    }

    /// Creates a stepper with a localized title that changes a value by `step` and keeps it in `bounds`. At an end of
    /// the range, the direction that leaves it is disabled.
    public init<V>(
        _ titleKey: LocalizedStringKey,
        value: Binding<V>,
        in bounds: ClosedRange<V>,
        step: V.Stride = 1,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where V: Strideable {
        self.init(value: value, in: bounds, step: step, onEditingChanged: onEditingChanged, label: { Text(titleKey) })
    }

    /// Creates a stepper with a string title that changes a value by `step` and keeps it in `bounds`. At an end of
    /// the range, the direction that leaves it is disabled.
    @_disfavoredOverload
    public init<S, V>(
        _ title: S,
        value: Binding<V>,
        in bounds: ClosedRange<V>,
        step: V.Stride = 1,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where S: StringProtocol, V: Strideable {
        self.init(value: value, in: bounds, step: step, onEditingChanged: onEditingChanged, label: { Text(title) })
    }
}

@available(macOS 13.0, iOS 16.0, tvOS 16.0, watchOS 9.0, *)
extension Stepper where Label == Text {
    private init<F>(
        label: Text,
        value: Binding<F.FormatInput>,
        in bounds: ClosedRange<F.FormatInput>,
        step: F.FormatInput.Stride,
        format: F,
        onEditingChanged: @escaping (Bool) -> Void
    ) where F: ParseableFormatStyle, F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String {
        let clamped = Binding(
            get: { value.wrappedValue },
            set: { newValue in
                guard !newValue.isNaN else { return }
                value.wrappedValue = min(max(newValue, bounds.lowerBound), bounds.upperBound)
            }
        )
        self.init(
            label: label,
            makeFormattedField: {
                AnyView(TextField("", value: clamped, format: format).labelsHidden())
            },
            value: value,
            in: bounds,
            step: step,
            onEditingChanged: onEditingChanged
        )
    }

    /// Creates a stepper with a localized title and format style for a floating-point value in `bounds`.
    public init<F>(
        _ titleKey: LocalizedStringKey,
        value: Binding<F.FormatInput>,
        in bounds: ClosedRange<F.FormatInput>,
        step: F.FormatInput.Stride = 1,
        format: F,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where F: ParseableFormatStyle, F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String {
        self.init(
            label: Text(titleKey),
            value: value,
            in: bounds,
            step: step,
            format: format,
            onEditingChanged: onEditingChanged
        )
    }

    /// Creates a stepper with a string title and format style for a floating-point value in `bounds`.
    @_disfavoredOverload
    public init<S, F>(
        _ title: S,
        value: Binding<F.FormatInput>,
        in bounds: ClosedRange<F.FormatInput>,
        step: F.FormatInput.Stride = 1,
        format: F,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) where S: StringProtocol, F: ParseableFormatStyle, F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String {
        self.init(
            label: Text(title),
            value: value,
            in: bounds,
            step: step,
            format: format,
            onEditingChanged: onEditingChanged
        )
    }
}

/// Whether `value` can move one step in `up` without bounds.
private func canStepUnbounded<V: Strideable>(_ value: V, by step: V.Stride, up: Bool) -> Bool {
    guard step > 0 else { return false }
    func canStepInt<T: FixedWidthInteger>(_ current: T) -> Bool {
        up ? current < T.max : current > T.min
    }
    if let integer = value as? any FixedWidthInteger {
        return canStepInt(integer)
    }
    if let floatStep = step as? any FloatingPoint, !floatStep.isFinite {
        return false
    }
    if let floatValue = value as? any FloatingPoint {
        return floatValue.isFinite
    }
    return true
}

/// The value one step up or down without bounds, clamping fixed-width integers at `T.min`/`T.max`
/// instead of overflowing, or `nil` when `value` cannot be stepped in `up`.
private func unboundedSteppedValue<V: Strideable>(_ value: V, by step: V.Stride, up: Bool) -> V? {
    guard canStepUnbounded(value, by: step, up: up) else { return nil }
    func stepInt<T: FixedWidthInteger>(_ current: T) -> V? {
        let bounds = T.min ... T.max
        return steppedValue(current, by: step as! T.Stride, in: bounds, up: up).map { $0 as! V }
    }
    if let integer = value as? any FixedWidthInteger {
        return stepInt(integer)
    }
    return up ? value.advanced(by: step) : value.advanced(by: -step)
}

/// The value one step up or down and inside `bounds`, or `nil` when it is already at or beyond that end.
/// No arithmetic reaches past the end, where integers trap.
private func steppedValue<V: Strideable>(_ value: V, by step: V.Stride, in bounds: ClosedRange<V>, up: Bool) -> V? {
    guard step > 0 else { return nil }
    if up {
        guard value < bounds.upperBound else { return nil }
        if strideFits(from: value, to: bounds.upperBound), value.distance(to: bounds.upperBound) <= step { return bounds.upperBound }
        return max(value.advanced(by: step), bounds.lowerBound)
    } else {
        guard value > bounds.lowerBound else { return nil }
        if strideFits(from: bounds.lowerBound, to: value), value.distance(to: bounds.lowerBound) >= -step { return bounds.lowerBound }
        return min(value.advanced(by: -step), bounds.upperBound)
    }
}

/// Whether `V.Stride` can hold the distance from `low` up to `high`. `distance(to:)` traps when it cannot, as from 0 to
/// `UInt.max`; such a gap is longer than any step.
private func strideFits<V: Strideable>(from low: V, to high: V) -> Bool {
    func fits<T: FixedWidthInteger>(_ low: T) -> Bool {
        let gap = T.Magnitude(truncatingIfNeeded: high as! T) &- T.Magnitude(truncatingIfNeeded: low)
        return T.Stride(exactly: gap) != nil
    }
    guard let integer = low as? any FixedWidthInteger else { return true }
    return fits(integer)
}

private struct AppKitStepper: NSViewRepresentable {
    var onIncrement: (() -> Void)?
    var onDecrement: (() -> Void)?
    var onEditingChanged: (Bool) -> Void

    func makeNSView(context: Context) -> NSStepper {
        let view = NSStepper()
        view.valueWraps = false
        view.increment = 1
        view.target = context.coordinator
        view.action = #selector(Coordinator.step(_:))
        return view
    }

    // The stepper rests at zero between clicks, so the sign of its value gives the direction,
    // and a range that ends at zero disables a direction without an action.
    func updateNSView(_ view: NSStepper, context: Context) {
        context.coordinator.parent = self
        view.minValue = onDecrement == nil ? 0 : -1
        view.maxValue = onIncrement == nil ? 0 : 1
        view.doubleValue = 0
        view.isEnabled = context.environment.isEnabled && (onIncrement != nil || onDecrement != nil)
    }

    static func dismantleNSView(_ view: NSStepper, coordinator: Coordinator) {
        view.target = nil
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: PlatformViewCoordinator {
        var parent: AppKitStepper

        init(parent: AppKitStepper) {
            self.parent = parent
        }

        @objc func step(_ stepper: NSStepper) {
            let value = stepper.doubleValue
            stepper.doubleValue = 0
            guard value != 0 else { return }
            parent.onEditingChanged(true)
            if value > 0 {
                parent.onIncrement?()
            } else {
                parent.onDecrement?()
            }
            parent.onEditingChanged(false)
        }
    }
}
#endif
