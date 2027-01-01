// Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)

#if os(macOS)
public import OpenSwiftUICore

/// A table row that shows and hides other rows.
@available(OpenSwiftUI_v5_0, *)
public nonisolated struct DisclosureTableRow<Label: TableRowContent, Content: TableRowContent>
where Label.TableRowValue == Content.TableRowValue {
    let label: Label
    let isExpanded: Binding<Bool>?
    let content: () -> Content

    public init<Value>(_ value: Value, isExpanded: Binding<Bool>? = nil,
                       @TableRowBuilder<Value> content: @escaping () -> Content)
    where Label == TableRow<Value>, Value == Content.TableRowValue {
        label = TableRow(value)
        self.isExpanded = isExpanded
        self.content = content
    }
}

@available(*, unavailable)
extension DisclosureTableRow: Sendable {}

@available(OpenSwiftUI_v5_0, *)
extension DisclosureTableRow: TableRowContent {
    public typealias TableRowBody = Never
    public typealias TableRowValue = Label.TableRowValue

    public func _tableRows() -> [_TableRowDescription<Label.TableRowValue>] {
        var rows = label._tableRows()
        guard !rows.isEmpty else { return rows }
        rows[0].isExpanded = isExpanded
        rows[0].children = { content()._tableRows() as? [_TableRowDescription<Label.TableRowValue>] ?? [] }
        return rows
    }
}
#endif
