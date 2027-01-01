// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import CoreGraphics
public import Foundation
public import OpenSwiftUICore

/// The row content supplied to a Table.
@available(OpenSwiftUI_v3_0, *)
@MainActor @preconcurrency
public protocol TableRowContent<TableRowValue> {
    associatedtype TableRowValue: Identifiable = TableRowBody.TableRowValue
    associatedtype TableRowBody: TableRowContent

    var tableRowBody: TableRowBody { get }
    func _tableRows() -> [_TableRowDescription<TableRowValue>]
}

@available(OpenSwiftUI_v3_0, *)
extension TableRowContent {
    public func _tableRows() -> [_TableRowDescription<TableRowValue>] {
        guard let rows = tableRowBody as? any TableRowContent<TableRowValue> else { return [] }
        return rows._tableRows()
    }
}

@available(OpenSwiftUI_v3_0, *)
extension TableRowContent where TableRowBody == Never {
    public var tableRowBody: Never { preconditionFailure("Primitive table rows have no body") }
}

@available(OpenSwiftUI_v3_0, *)
extension Never: TableRowContent {
    public typealias TableRowBody = Never
}

/// Table rows produced from a collection's identifiable elements.
@available(OpenSwiftUI_v3_0, *)
public nonisolated struct TableForEachContent<Data: RandomAccessCollection> where Data.Element: Identifiable {
    let data: Data
}

@available(OpenSwiftUI_v3_0, *)
extension TableForEachContent: TableRowContent {
    public typealias TableRowBody = Never
    public typealias TableRowValue = Data.Element

    public func _tableRows() -> [_TableRowDescription<Data.Element>] {
        data.map { _TableRowDescription(value: $0) }
    }
}

/// A table with aligned headers and cells, and optional selection or sorting controls.
@available(OpenSwiftUI_v3_0, *)
public nonisolated struct Table<Value, Rows, Columns>: View
where Value == Rows.TableRowValue, Rows: TableRowContent, Columns: TableColumnContent,
      Rows.TableRowValue == Columns.TableRowValue {
    let rows: Rows
    let columns: Columns
    let selection: ListSelection<Value.ID>
    let sorting: TableSorting?

    public init<Data: RandomAccessCollection>(
        _ data: Data,
        @TableColumnBuilder<Value, Never> columns: () -> Columns
    ) where Rows == TableForEachContent<Data>, Columns.TableRowValue == Data.Element {
        self.rows = TableForEachContent(data: data)
        self.columns = columns()
        self.selection = .unselectable
        self.sorting = nil
    }

    public init<Data: RandomAccessCollection>(
        _ data: Data,
        selection: Binding<Value.ID?>,
        @TableColumnBuilder<Value, Never> columns: () -> Columns
    ) where Rows == TableForEachContent<Data>, Columns.TableRowValue == Data.Element {
        self.rows = TableForEachContent(data: data)
        self.columns = columns()
        self.selection = .optional(selection)
        self.sorting = nil
    }

    public init<Data: RandomAccessCollection>(
        _ data: Data,
        selection: Binding<Set<Value.ID>>,
        @TableColumnBuilder<Value, Never> columns: () -> Columns
    ) where Rows == TableForEachContent<Data>, Columns.TableRowValue == Data.Element {
        self.rows = TableForEachContent(data: data)
        self.columns = columns()
        self.selection = .set(selection)
        self.sorting = nil
    }

    public init<Data: RandomAccessCollection, Sort: SortComparator>(
        _ data: Data,
        sortOrder: Binding<[Sort]>,
        @TableColumnBuilder<Value, Sort> columns: () -> Columns
    ) where Rows == TableForEachContent<Data>, Columns.TableRowValue == Data.Element, Data.Element == Sort.Compared {
        self.rows = TableForEachContent(data: data)
        self.columns = columns()
        self.selection = .unselectable
        self.sorting = TableSorting(sortOrder)
    }

    public init<Data: RandomAccessCollection, Sort: SortComparator>(
        _ data: Data,
        selection: Binding<Set<Value.ID>>,
        sortOrder: Binding<[Sort]>,
        @TableColumnBuilder<Value, Sort> columns: () -> Columns
    ) where Rows == TableForEachContent<Data>, Columns.TableRowValue == Data.Element, Data.Element == Sort.Compared {
        self.rows = TableForEachContent(data: data)
        self.columns = columns()
        self.selection = .set(selection)
        self.sorting = TableSorting(sortOrder)
    }

    /// Creates a table with a single selection whose rows are built by `rows`.
    public init(selection: Binding<Value.ID?>, @TableColumnBuilder<Value, Never> columns: () -> Columns,
                @TableRowBuilder<Value> rows: () -> Rows) {
        self.rows = rows()
        self.columns = columns()
        self.selection = .optional(selection)
        self.sorting = nil
    }

    /// Creates a sortable table with a single selection whose rows are built by `rows`.
    public init<Sort: SortComparator>(
        selection: Binding<Value.ID?>,
        sortOrder: Binding<[Sort]>,
        @TableColumnBuilder<Value, Sort> columns: () -> Columns,
        @TableRowBuilder<Value> rows: () -> Rows
    ) where Columns.TableRowValue == Sort.Compared {
        self.rows = rows()
        self.columns = columns()
        self.selection = .optional(selection)
        self.sorting = TableSorting(sortOrder)
    }

    /// Creates a sortable, selectable table whose rows are built by `rows`.
    public init<Sort: SortComparator>(
        selection: Binding<Set<Value.ID>>,
        sortOrder: Binding<[Sort]>,
        @TableColumnBuilder<Value, Sort> columns: () -> Columns,
        @TableRowBuilder<Value> rows: () -> Rows
    ) where Columns.TableRowValue == Sort.Compared {
        self.rows = rows()
        self.columns = columns()
        self.selection = .set(selection)
        self.sorting = TableSorting(sortOrder)
    }

    @MainActor
    public var body: some View {
        TableContent(rows: rows._tableRows(), columns: columns._tableColumns(),
                     selection: selection, sorting: sorting)
    }
}

@available(OpenSwiftUI_v3_0, *)
struct TableSorting {
    let order: (Any?) -> SortOrder?
    let activate: (Any?) -> Void

    init<Comparator: SortComparator>(_ binding: Binding<[Comparator]>) {
        func sameColumn(_ lhs: Comparator, _ rhs: Comparator) -> Bool {
            var lhs = lhs
            var rhs = rhs
            lhs.order = .forward
            rhs.order = .forward
            return lhs == rhs
        }

        order = { candidate in
            guard let comparator = candidate as? Comparator, let current = binding.wrappedValue.first,
                  sameColumn(comparator, current) else { return nil }
            return current.order
        }
        activate = { candidate in
            guard var comparator = candidate as? Comparator else { return }
            var order = binding.wrappedValue
            if let current = order.first, sameColumn(comparator, current) {
                comparator.order = current.order == .forward ? .reverse : .forward
            }
            order.removeAll { sameColumn(comparator, $0) }
            binding.wrappedValue = [comparator] + order
        }
    }
}

@available(OpenSwiftUI_v3_0, *)
private struct TableContent<Value: Identifiable>: View {
    private struct ColumnDrag {
        let index: Int
        let delta: CGFloat
    }

    let rows: [_TableRowDescription<Value>]
    let columns: [_TableColumnDescription<Value>]
    let selection: ListSelection<Value.ID>
    let sorting: TableSorting?

    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.listAlternatesRows) private var alternatesRows
    @Environment(\.insetTableStyle) private var style
    @State private var resizedWidths: [Int: CGFloat] = [:]
    /// Disclosure rows without a binding that the user opened.
    @State private var expandedRows: Set<AnyHashable> = []
    @GestureState private var drag: ColumnDrag? = nil

    init(rows: [_TableRowDescription<Value>], columns: [_TableColumnDescription<Value>], selection: ListSelection<Value.ID>, sorting: TableSorting?) {
        self.rows = rows
        self.columns = columns
        self.selection = selection
        self.sorting = sorting
    }

    var body: some View {
        GeometryReader { geometry in
            let limits = columns.map(\.width)
            let appearance = TableAppearance(style: style, alternatingRows: alternatesRows)
            let baseWidths = appearance.columnWidths(limits, resized: resizedWidths, available: geometry.size.width)
            let widths = displayedWidths(baseWidths)
            ScrollView(.horizontal) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 0) {
                        ForEach(columns.indices, id: \.self) { index in
                            header(index, width: widths[index], originalWidth: baseWidths[index])
                        }
                    }
                    .padding(.horizontal, appearance.horizontalInset)
                    Divider()
                    let shownRows = visibleRows()
                    let hasDisclosures = shownRows.contains { $0.children != nil }
                    List(selection: selection, content: ForEach(shownRows) { row in
                        if let value = row.value {
                            HStack(spacing: 0) {
                                ForEach(columns.indices, id: \.self) { index in
                                    cell(value, of: row, column: index, showsDisclosures: hasDisclosures)
                                        .frame(width: widths[index], alignment: columns[index].alignment)
                                        .clipped()
                                }
                            }
                            // GUESS: the hovered area is the row's cells, not any inset the list adds around them.
                            .modifier(TableRowHover(action: row.onHover))
                            .tag(value.id)
                        } else {
                            row.header
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                // Not selectionDisabled(): an optimized build cannot link a call of it from its own module.
                                ._trait(IsSelectionEnabledTraitKey.self, false)
                        }
                    })
                    .environment(\.appKitListStyle, style == nil ? .table : .insetTable)
                    .environment(\.listAlternatesRows, appearance.alternatesRows)
                }
                .frame(width: widths.reduce(0, +) + 2 * appearance.horizontalInset, height: geometry.size.height, alignment: .topLeading)
            }
        }
        // Dragged widths are kept by column position.
        .onChange(of: columns.count) { resizedWidths = [:] }
    }

    /// The rows to show: each expanded disclosure row is followed by its children.
    private func visibleRows() -> [_TableRowDescription<Value>] {
        var result: [_TableRowDescription<Value>] = []
        var headers = 0
        func append(_ rows: [_TableRowDescription<Value>], depth: Int) {
            for var row in rows {
                row.depth = depth
                if row.header != nil {
                    row.headerIndex = headers
                    headers += 1
                }
                result.append(row)
                if let children = row.children, expansion(of: row).wrappedValue {
                    append(children(), depth: depth + 1)
                }
            }
        }
        append(rows, depth: 0)
        return result
    }

    private func expansion(of row: _TableRowDescription<Value>) -> Binding<Bool> {
        if let binding = row.isExpanded { return binding }
        let id = row.id
        return Binding(
            get: { expandedRows.contains(id) },
            set: { if $0 { expandedRows.insert(id) } else { expandedRows.remove(id) } }
        )
    }

    /// A cell; the first one of each row also has the indentation and the disclosure control.
    @ViewBuilder
    private func cell(_ value: Value, of row: _TableRowDescription<Value>, column: Int,
                      showsDisclosures: Bool) -> some View {
        if column == 0, showsDisclosures {
            let binding = expansion(of: row)
            HStack(spacing: 2) {
                if row.children != nil {
                    _DisclosureIndicator()
                        .rotationEffect(.degrees(binding.wrappedValue ? 90 : 0))
                        .frame(width: 16, height: 16)
                        .contentShape(Rectangle())
                        .onTapGesture { binding.wrappedValue.toggle() }
                } else {
                    Color.clear.frame(width: 16, height: 16)
                }
                columns[column].makeCell(value)
            }
            .padding(.leading, CGFloat(row.depth) * 16)
        } else {
            columns[column].makeCell(value)
        }
    }

    private func displayedWidths(_ initial: [CGFloat]) -> [CGFloat] {
        guard let drag, initial.indices.contains(drag.index) else { return initial }
        var result = initial
        result[drag.index] = columns[drag.index].width.clamped(result[drag.index] + drag.delta)
        return result
    }

    private func header(_ index: Int, width: CGFloat, originalWidth: CGFloat) -> some View {
        let column = columns[index]
        return ZStack(alignment: .trailing) {
            Group {
                if let sorting, let comparator = column.comparator {
                    Button(action: { sorting.activate(comparator) }) {
                        HStack(spacing: 4) {
                            column.label
                            if let order = sorting.order(comparator) {
                                Text(verbatim: order == .forward ? "↑" : "↓")
                            }
                        }
                    }
                    .buttonStyle(.plain)
                } else {
                    column.label
                }
            }
            .padding(.horizontal, 8)
            .frame(width: width, height: 24, alignment: column.alignment)
            .clipped()

            if column.width.isResizable {
                Rectangle().fill(Color.clear)
                    .frame(width: 8, height: 24)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 1, coordinateSpace: .global)
                            .updating($drag) { value, state, _ in
                                state = ColumnDrag(index: index, delta: logicalDelta(value.translation.width))
                            }
                            .onEnded { value in
                                resizedWidths[index] = column.width.clamped(originalWidth + logicalDelta(value.translation.width))
                            }
                    )
            }
        }
    }

    private func logicalDelta(_ delta: CGFloat) -> CGFloat {
        layoutDirection == .rightToLeft ? -delta : delta
    }
}

@available(OpenSwiftUI_v3_0, *)
private struct TableRowHover: ViewModifier {
    // A reference, so that noting the pointer does not invalidate the row.
    private final class Pointer {
        var isInside = false
    }

    let action: ((Bool) -> Void)?
    @State private var pointer = Pointer()

    func body(content: Content) -> some View {
        // Keep a single view structure so toggling `onHover` does not reset row state.
        if #available(OpenSwiftUI_v5_0, *) {
            content.onContinuousHover { phase in
                let isInside = phase != .ended
                guard isInside != pointer.isInside else { return }
                pointer.isInside = isInside
                action?(isInside)
            }
            // AppKit does not report an exit for a view that is taken away.
            .onDisappear {
                guard pointer.isInside else { return }
                pointer.isInside = false
                action?(false)
            }
        } else {
            content
        }
    }
}
#endif
