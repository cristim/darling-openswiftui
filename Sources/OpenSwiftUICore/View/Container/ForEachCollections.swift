// Copyright (C) 2026 Lubos Dolezel

import OpenAttributeGraphShims

// MARK: - _ForEachCollectionProvider

package protocol _ForEachCollectionProvider {
    nonisolated func _makeExpandedForEachView(content: Any) -> AnyView
}

private struct ExpandedForEachRule<Data, ID, Content>: Rule, AsyncAttribute
where Data: RandomAccessCollection, ID: Hashable, Content: View {
    @Attribute var forEach: ForEach<Data, ID, Content>

    var value: AnyView {
        guard let provider = forEach.data as? any _ForEachCollectionProvider else {
            return AnyView(EmptyView())
        }
        return provider._makeExpandedForEachView(content: forEach.content)
    }
}

extension _ForEachCollectionProvider {
    nonisolated package static func makeForEachView<Data, ID, Content>(
        view: _GraphValue<ForEach<Data, ID, Content>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where Data: RandomAccessCollection, ID: Hashable, Content: View {
        let expanded = _GraphValue(ExpandedForEachRule(forEach: view.value))
        return AnyView._makeView(view: expanded, inputs: inputs)
    }

    nonisolated package static func makeForEachViewList<Data, ID, Content>(
        view: _GraphValue<ForEach<Data, ID, Content>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where Data: RandomAccessCollection, ID: Hashable, Content: View {
        let expanded = _GraphValue(ExpandedForEachRule(forEach: view.value))
        return AnyView._makeViewList(view: expanded, inputs: inputs)
    }
}

// MARK: - ForEachSubviewCollection

// GUESS: the subviews and sections are only known while the graph is evaluated, so `ForEach.data` is empty here (no
// index is valid); the views are made from the source when the ForEach is shown.
/// A collection type representing subviews iterated by ``ForEach/init(subviews:content:)``.
@available(OpenSwiftUI_v6_0, *)
public struct ForEachSubviewCollection<Content>: RandomAccessCollection {
    private let expand: (Any) -> AnyView

    package init<V: View>(source: V) where Content: View {
        self.expand = { rawContent in
            let body = rawContent as! (Subview) -> Content
            return AnyView(Group(subviews: source) { subviews in
                ForEach(subviews, content: body)
            })
        }
    }

    public var startIndex: Int { 0 }

    public var endIndex: Int { 0 }

    public func index(before i: Int) -> Int { i - 1 }

    public func index(after i: Int) -> Int { i + 1 }

    public subscript(index: Int) -> Subview {
        preconditionFailure("ForEachSubviewCollection cannot be subscripted outside graph evaluation")
    }
}

@available(*, unavailable)
extension ForEachSubviewCollection: Sendable {}

@available(OpenSwiftUI_v6_0, *)
extension ForEachSubviewCollection: _ForEachCollectionProvider {
    nonisolated package func _makeExpandedForEachView(content: Any) -> AnyView {
        expand(content)
    }
}

// MARK: - ForEachSectionCollection

// GUESS: the subviews and sections are only known while the graph is evaluated, so `ForEach.data` is empty here (no
// index is valid); the views are made from the source when the ForEach is shown.
/// A collection type representing sections iterated by ``ForEach/init(sections:content:)``.
@available(OpenSwiftUI_v6_0, *)
public struct ForEachSectionCollection<Content>: RandomAccessCollection {
    private let expand: (Any) -> AnyView

    package init<V: View>(source: V) where Content: View {
        self.expand = { rawContent in
            let body = rawContent as! (SectionConfiguration) -> Content
            return AnyView(Group(sections: source) { sections in
                ForEach(sections, content: body)
            })
        }
    }

    public var startIndex: Int { 0 }

    public var endIndex: Int { 0 }

    public func index(before i: Int) -> Int { i - 1 }

    public func index(after i: Int) -> Int { i + 1 }

    public subscript(index: Int) -> SectionConfiguration {
        preconditionFailure("ForEachSectionCollection cannot be subscripted outside graph evaluation")
    }
}

@available(*, unavailable)
extension ForEachSectionCollection: Sendable {}

@available(OpenSwiftUI_v6_0, *)
extension ForEachSectionCollection: _ForEachCollectionProvider {
    nonisolated package func _makeExpandedForEachView(content: Any) -> AnyView {
        expand(content)
    }
}

// MARK: - ForEach(subviews:content:) & ForEach(sections:content:)

@available(OpenSwiftUI_v6_0, *)
extension ForEach {
    /// Creates a `ForEach` that iterates over each subview of `view`.
    nonisolated public init<V>(
        subviews view: V,
        @ViewBuilder content: @escaping (Subview) -> Content
    ) where Data == ForEachSubviewCollection<Content>, ID == Subview.ID, Content: View, V: View {
        self.init(
            ForEachSubviewCollection(source: view),
            idGenerator: .offset,
            content: content
        )
    }

    /// Creates a `ForEach` that iterates over each section of `view`.
    nonisolated public init<V>(
        sections view: V,
        @ViewBuilder content: @escaping (SectionConfiguration) -> Content
    ) where Data == ForEachSectionCollection<Content>, ID == SectionConfiguration.ID, Content: View, V: View {
        self.init(
            ForEachSectionCollection(source: view),
            idGenerator: .offset,
            content: content
        )
    }
}
