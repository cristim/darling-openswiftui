// Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)

#if os(macOS)
public import OpenSwiftUICore

/// Table content without rows.
@available(OpenSwiftUI_v4_0, *)
public nonisolated struct EmptyTableRowContent<Value: Identifiable> {
    init() {}
}

@available(*, unavailable)
extension EmptyTableRowContent: Sendable {}

@available(OpenSwiftUI_v4_0, *)
extension EmptyTableRowContent: TableRowContent {
    public typealias TableRowBody = Never
    public typealias TableRowValue = Value

    public func _tableRows() -> [_TableRowDescription<Value>] { [] }
}
#endif
