// Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)

#if os(macOS)
public import OpenSwiftUICore

@available(OpenSwiftUI_v4_0, *)
extension Optional: TableRowContent where Wrapped: TableRowContent {
    public typealias TableRowBody = Never
    public typealias TableRowValue = Wrapped.TableRowValue

    public func _tableRows() -> [_TableRowDescription<Wrapped.TableRowValue>] {
        map { $0._tableRows() } ?? []
    }
}
#endif
