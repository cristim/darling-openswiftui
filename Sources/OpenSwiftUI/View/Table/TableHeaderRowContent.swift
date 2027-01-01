// Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)

#if os(macOS)
public import OpenSwiftUICore

/// The header row of a table section.
@available(OpenSwiftUI_v4_0, *)
public nonisolated struct TableHeaderRowContent<Value: Identifiable, Content: View> {
    let content: Content
}

@available(*, unavailable)
extension TableHeaderRowContent: Sendable {}

@available(OpenSwiftUI_v4_0, *)
extension TableHeaderRowContent: TableRowContent {
    public typealias TableRowBody = Never
    public typealias TableRowValue = Value

    public func _tableRows() -> [_TableRowDescription<Value>] {
        [_TableRowDescription(header: AnyView(content))]
    }
}
#endif
