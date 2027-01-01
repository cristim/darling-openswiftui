// Copyright (C) 2026 Lê Đình Quốc Hưng (@bobbyshop-vui)

#if os(macOS)
public import OpenSwiftUICore

@available(OpenSwiftUI_v4_0, *)
extension _ConditionalContent: TableRowContent where TrueContent: TableRowContent, FalseContent: TableRowContent {
    public typealias TableRowBody = Never
    public typealias TableRowValue = TrueContent.TableRowValue

    public func _tableRows() -> [_TableRowDescription<TrueContent.TableRowValue>] {
        switch storage {
        case let .trueContent(content): content._tableRows()
        case let .falseContent(content):
            content._tableRows() as? [_TableRowDescription<TrueContent.TableRowValue>] ?? []
        }
    }
}

@available(OpenSwiftUI_v1_0, *)
extension _ConditionalContent where TrueContent: TableRowContent, FalseContent: TableRowContent {
    public init(storage: Storage) {
        self.init(__storage: storage)
    }
}
#endif
