// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
#endif
public import Foundation
public import OpenSwiftUICore

/// The parts of a date that a date picker shows.
@available(OpenSwiftUI_v1_0, *)
public struct DatePickerComponents: OptionSet, Sendable {
    // The values are those of the elements of NSDatePicker.
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    /// The hour and minute, in the format of the locale.
    public static let hourAndMinute = DatePickerComponents(rawValue: 0x0C)

    /// The day, month and year, in the format of the locale.
    public static let date = DatePickerComponents(rawValue: 0xE0)
}

/// The label view type used by legacy `_body(configuration:)` date picker styles.
@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
public struct _DatePickerStyleLabel: View {
    public var body: some View {
        EmptyView()
    }
}

@available(*, unavailable)
extension _DatePickerStyleLabel: Sendable {}

/// The properties of a `DatePicker` instance being created by a `DatePickerStyle`.
@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
public struct DatePickerStyleConfiguration {
    /// A type-erased label of a date picker.
    public struct Label: View {
        private let content: AnyView

        @MainActor
        init(_ content: AnyView) {
            self.content = content
        }

        public var body: some View {
            content
        }
    }

    /// A view that describes the purpose of the date picker.
    public let label: Label

    /// The date value being displayed and selected.
    @Binding public var selection: Date

    /// The date components that the user is able to view and edit.
    public let displayedComponents: DatePickerComponents

    /// The oldest selectable date, if bounded below.
    public let minimumDate: Date?

    /// The newest selectable date, if bounded above.
    public let maximumDate: Date?

    @MainActor
    init(
        label: AnyView,
        selection: Binding<Date>,
        displayedComponents: DatePickerComponents,
        minimumDate: Date? = nil,
        maximumDate: Date? = nil
    ) {
        self.label = Label(label)
        self._selection = selection
        self.displayedComponents = displayedComponents
        self.minimumDate = minimumDate
        self.maximumDate = maximumDate
    }
}

@available(*, unavailable)
extension DatePickerStyleConfiguration: Sendable {}

@available(*, unavailable)
extension DatePickerStyleConfiguration.Label: Sendable {}

/// Chooses how the date pickers below a view look and are operated.
@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
@MainActor
@preconcurrency
public protocol DatePickerStyle {
    /// A view that represents the body of a date picker.
    associatedtype Body: View

    /// Legacy compatibility body type.
    associatedtype _Body: View = EmptyView

    /// The properties of a date picker.
    typealias Configuration = DatePickerStyleConfiguration

    /// Creates a view that represents the body of a date picker.
    @ViewBuilder @MainActor @preconcurrency
    func makeBody(configuration: Self.Configuration) -> Self.Body

    /// Legacy compatibility body builder.
    @ViewBuilder @MainActor @preconcurrency
    func _body(configuration: DatePicker<_DatePickerStyleLabel>) -> Self._Body
}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
extension DatePickerStyle where _Body == EmptyView {
    @MainActor
    @preconcurrency
    public func _body(configuration: DatePicker<_DatePickerStyleLabel>) -> EmptyView {
        EmptyView()
    }
}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
extension DatePickerStyle {
    @MainActor
    fileprivate func makeErasedBody(configuration: DatePickerStyleConfiguration) -> AnyView {
        AnyView(makeBody(configuration: configuration))
    }
}

private enum BuiltInDatePickerStyleKind {
    case automatic
    case field
    case graphical
    case compact
}

/// The style in effect when a view sets none.
@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
public struct DefaultDatePickerStyle: DatePickerStyle {
    nonisolated public init() {}

    @MainActor
    public func makeBody(configuration: Configuration) -> some View {
        StandardDatePickerBody(configuration: configuration, styleKind: .automatic)
    }
}

@available(*, unavailable)
extension DefaultDatePickerStyle: Sendable {}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
extension DatePickerStyle where Self == DefaultDatePickerStyle {
    nonisolated public static var automatic: DefaultDatePickerStyle { .init() }
}

/// Shows the date and time as text fields that can be typed into.
@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct FieldDatePickerStyle: DatePickerStyle {
    nonisolated public init() {}

    @MainActor
    public func makeBody(configuration: Configuration) -> some View {
        StandardDatePickerBody(configuration: configuration, styleKind: .field)
    }
}

@available(*, unavailable)
extension FieldDatePickerStyle: Sendable {}

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension DatePickerStyle where Self == FieldDatePickerStyle {
    nonisolated public static var field: FieldDatePickerStyle { .init() }
}

/// Shows a month calendar or a clock face.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct GraphicalDatePickerStyle: DatePickerStyle {
    nonisolated public init() {}

    @MainActor
    public func makeBody(configuration: Configuration) -> some View {
        StandardDatePickerBody(configuration: configuration, styleKind: .graphical)
    }
}

@available(*, unavailable)
extension GraphicalDatePickerStyle: Sendable {}

@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension DatePickerStyle where Self == GraphicalDatePickerStyle {
    nonisolated public static var graphical: GraphicalDatePickerStyle { .init() }
}

/// Shows the components in a compact, editable format.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct CompactDatePickerStyle: DatePickerStyle {
    nonisolated public init() {}

    @MainActor
    public func makeBody(configuration: Configuration) -> some View {
        StandardDatePickerBody(configuration: configuration, styleKind: .compact)
    }
}

@available(*, unavailable)
extension CompactDatePickerStyle: Sendable {}

@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension DatePickerStyle where Self == CompactDatePickerStyle {
    nonisolated public static var compact: CompactDatePickerStyle { .init() }
}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
private struct DatePickerStyleKey: EnvironmentKey {
    static var defaultValue: any DatePickerStyle { DefaultDatePickerStyle() }
}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
extension EnvironmentValues {
    var datePickerStyle: any DatePickerStyle {
        get { self[DatePickerStyleKey.self] }
        set { self[DatePickerStyleKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
extension View {
    /// Uses `style` for this view and the date pickers inside it.
    nonisolated public func datePickerStyle<S: DatePickerStyle>(_ style: S) -> some View {
        environment(\.datePickerStyle, style)
    }
}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
private struct StandardDatePickerBody: View {
    let configuration: DatePickerStyleConfiguration
    let styleKind: BuiltInDatePickerStyleKind

    var body: some View {
        #if os(macOS)
        HStack {
            if #available(OpenSwiftUI_v6_0, *) {
                TextFieldLabel(label: configuration.label)
            } else {
                configuration.label
            }
            AppKitDatePicker(
                selection: configuration.$selection,
                minimumDate: configuration.minimumDate,
                maximumDate: configuration.maximumDate,
                components: configuration.displayedComponents,
                styleKind: styleKind
            )
        }
        #else
        configuration.label
        #endif
    }
}

/// Lets the user edit a `Date`: its day, its time, or both.
@available(OpenSwiftUI_v1_0, *)
public nonisolated struct DatePicker<Label: View>: View {
    public typealias Components = DatePickerComponents

    @Binding private var selection: Date
    let minimumDate: Date?
    let maximumDate: Date?
    private let components: Components
    let label: Label
    #if !os(tvOS)
    @Environment(\.datePickerStyle) private var datePickerStyle
    #endif

    private nonisolated init(
        selection: Binding<Date>,
        minimumDate: Date?,
        maximumDate: Date?,
        displayedComponents: Components,
        label: Label
    ) {
        _selection = selection
        self.minimumDate = minimumDate
        self.maximumDate = maximumDate
        components = displayedComponents
        self.label = label
    }

    /// A picker that accepts any date.
    nonisolated public init(
        selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            selection: selection,
            minimumDate: nil,
            maximumDate: nil,
            displayedComponents: displayedComponents,
            label: label()
        )
    }

    /// A picker that accepts the dates of `range` only.
    nonisolated public init(
        selection: Binding<Date>,
        in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            selection: selection,
            minimumDate: range.lowerBound,
            maximumDate: range.upperBound,
            displayedComponents: displayedComponents,
            label: label()
        )
    }

    /// A picker that accepts dates at or after `range.lowerBound`.
    nonisolated public init(
        selection: Binding<Date>,
        in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            selection: selection,
            minimumDate: range.lowerBound,
            maximumDate: nil,
            displayedComponents: displayedComponents,
            label: label()
        )
    }

    /// A picker that accepts dates at or before `range.upperBound`.
    nonisolated public init(
        selection: Binding<Date>,
        in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        self.init(
            selection: selection,
            minimumDate: nil,
            maximumDate: range.upperBound,
            displayedComponents: displayedComponents,
            label: label()
        )
    }

    @MainActor
    @preconcurrency
    public var body: some View {
        #if !os(tvOS)
        let configuration = DatePickerStyleConfiguration(
            label: AnyView(label),
            selection: $selection,
            displayedComponents: components,
            minimumDate: minimumDate,
            maximumDate: maximumDate
        )
        datePickerStyle.makeErasedBody(configuration: configuration)
        #else
        label
        #endif
    }
}

@available(*, unavailable)
extension DatePicker: Sendable {}

@available(OpenSwiftUI_v1_0, *)
extension DatePicker where Label == Text {
    /// Creates a date picker with a localized title.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents, label: { Text(titleKey) })
    }

    /// Creates a date picker with a string title.
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(
        _ title: S,
        selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents, label: { Text(title) })
    }

    /// Creates a date picker with a localized title and a closed date range.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        selection: Binding<Date>,
        in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents, label: { Text(titleKey) })
    }

    /// Creates a date picker with a string title and a closed date range.
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(
        _ title: S,
        selection: Binding<Date>,
        in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents, label: { Text(title) })
    }

    /// Creates a date picker with a localized title and a lower-bounded date range.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        selection: Binding<Date>,
        in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents, label: { Text(titleKey) })
    }

    /// Creates a date picker with a string title and a lower-bounded date range.
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(
        _ title: S,
        selection: Binding<Date>,
        in range: PartialRangeFrom<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents, label: { Text(title) })
    }

    /// Creates a date picker with a localized title and an upper-bounded date range.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        selection: Binding<Date>,
        in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents, label: { Text(titleKey) })
    }

    /// Creates a date picker with a string title and an upper-bounded date range.
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(
        _ title: S,
        selection: Binding<Date>,
        in range: PartialRangeThrough<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, in: range, displayedComponents: displayedComponents, label: { Text(title) })
    }
}

#if os(macOS)
private func clampDate(_ date: Date, min minimumDate: Date?, max maximumDate: Date?) -> Date {
    var clamped = date
    if let minimumDate, clamped < minimumDate {
        clamped = minimumDate
    }
    if let maximumDate, clamped > maximumDate {
        clamped = maximumDate
    }
    return clamped
}

@available(OpenSwiftUI_v1_0, *)
private struct AppKitDatePicker: NSViewRepresentable {
    @Binding var selection: Date
    var minimumDate: Date?
    var maximumDate: Date?
    var components: DatePickerComponents
    var styleKind: BuiltInDatePickerStyleKind

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection, minimumDate: minimumDate, maximumDate: maximumDate)
    }

    // GUESS: which NSDatePicker style each of the styles shows.
    private func appKitStyle() -> NSDatePicker.Style {
        switch styleKind {
        case .field:
            return .textField
        case .graphical:
            return .clockAndCalendar
        case .automatic, .compact:
            return .textFieldAndStepper
        }
    }

    func makeNSView(context: Context) -> NSDatePicker {
        let picker = NSDatePicker(frame: .zero)
        picker.datePickerStyle = appKitStyle()
        picker.target = context.coordinator
        picker.action = #selector(Coordinator.dateChanged(_:))
        return picker
    }

    func updateNSView(_ picker: NSDatePicker, context: Context) {
        context.coordinator.selection = $selection
        context.coordinator.minimumDate = minimumDate
        context.coordinator.maximumDate = maximumDate
        let environment = context.environment
        let desiredStyle = appKitStyle()
        if picker.datePickerStyle != desiredStyle {
            picker.datePickerStyle = desiredStyle
            picker.invalidateIntrinsicContentSize()
        }
        picker.datePickerElements = .init(rawValue: components.rawValue)
        if picker.minDate != minimumDate || picker.maxDate != maximumDate {
            // Clear before assigning to avoid transient minDate > maxDate when the range shifts.
            picker.minDate = nil
            picker.maxDate = nil
            picker.minDate = minimumDate
            picker.maxDate = maximumDate
        }
        picker.locale = environment.locale
        // Darling's date picker reads the time zone only from its calendar.
        var calendar = environment.calendar
        calendar.timeZone = environment.timeZone
        picker.calendar = calendar
        picker.timeZone = environment.timeZone
        picker.isEnabled = environment.isEnabled
        let targetDate = clampDate(selection, min: minimumDate, max: maximumDate)
        // Setting the same date again would end the editing of a part of it.
        if picker.dateValue != targetDate {
            picker.dateValue = targetDate
        }
    }

    static func dismantleNSView(_ picker: NSDatePicker, coordinator: Coordinator) {
        picker.target = nil
    }

    @MainActor
    final class Coordinator: NSObject {
        var selection: Binding<Date>
        var minimumDate: Date?
        var maximumDate: Date?

        init(selection: Binding<Date>, minimumDate: Date?, maximumDate: Date?) {
            self.selection = selection
            self.minimumDate = minimumDate
            self.maximumDate = maximumDate
        }

        @objc func dateChanged(_ picker: NSDatePicker) {
            // Guard against AppKit delivering actions to a disabled control.
            guard picker.isEnabled else {
                picker.dateValue = clampDate(selection.wrappedValue, min: minimumDate, max: maximumDate)
                return
            }
            let next = clampDate(picker.dateValue, min: minimumDate, max: maximumDate)
            selection.wrappedValue = next
            // The binding may have refused or changed the date.
            let accepted = clampDate(selection.wrappedValue, min: minimumDate, max: maximumDate)
            if picker.dateValue != accepted {
                picker.dateValue = accepted
            }
        }
    }
}
#endif
