// Copyright (C) 2026 Lubos Dolezel

import OpenAttributeGraphShims

// MARK: - SectionConfiguration

/// A section of a container's content, with its header, content, footer, and container values.
@available(OpenSwiftUI_v6_0, *)
public struct SectionConfiguration: Identifiable {
    /// The identity of a section among its siblings.
    public struct ID: Hashable {
        let base: AnyHashable

        public static func == (a: SectionConfiguration.ID, b: SectionConfiguration.ID) -> Bool {
            a.base == b.base
        }

        public func hash(into hasher: inout Hasher) {
            hasher.combine(base)
        }
    }

    /// The identity of the section.
    public let id: SectionConfiguration.ID

    /// The header subviews of the section.
    public let header: SubviewsCollection

    /// The body content subviews of the section.
    public let content: SubviewsCollection

    /// The footer subviews of the section.
    public let footer: SubviewsCollection

    /// The container values attached to the section.
    public let containerValues: ContainerValues

    package init(
        id: SectionConfiguration.ID,
        header: SubviewsCollection,
        content: SubviewsCollection,
        footer: SubviewsCollection,
        containerValues: ContainerValues
    ) {
        self.id = id
        self.header = header
        self.content = content
        self.footer = footer
        self.containerValues = containerValues
    }
}

@available(*, unavailable)
extension SectionConfiguration: Sendable {}

@available(*, unavailable)
extension SectionConfiguration.ID: Sendable {}

// MARK: - SectionCollection

/// The sections of a container, as a random-access collection of ``SectionConfiguration``.
@available(OpenSwiftUI_v6_0, *)
public struct SectionCollection: RandomAccessCollection {
    private var sections: [SectionConfiguration]

    package init(sections: [SectionConfiguration]) {
        self.sections = sections
    }

    package init(children: _VariadicView.Children) {
        var collected: [SectionConfiguration] = []
        var pendingSublists: [ViewList.Sublist] = []
        var seenIDs: Set<AnyHashable> = []
        let subgraph = children.contentSubgraph

        func makeUniqueID(_ candidate: AnyHashable) -> SectionConfiguration.ID {
            if seenIDs.insert(candidate).inserted {
                return SectionConfiguration.ID(base: candidate)
            }
            var disambiguator = 1
            while true {
                let next = AnyHashable(DisambiguatedSectionID(base: candidate, index: disambiguator))
                if seenIDs.insert(next).inserted {
                    return SectionConfiguration.ID(base: next)
                }
                disambiguator += 1
            }
        }

        func flushPending() {
            guard let first = pendingSublists.first else { return }
            let empty = SubviewsCollection(children: _VariadicView.Children(EmptyViewList(), contentSubgraph: subgraph))
            let content = SubviewsCollection(
                children: _VariadicView.Children(SublistArrayViewList(sublists: pendingSublists), contentSubgraph: subgraph)
            )
            pendingSublists.removeAll(keepingCapacity: true)
            let id = makeUniqueID(AnyHashable(ImplicitSectionID(elementID: first.id.elementID(at: first.start))))
            collected.append(
                SectionConfiguration(
                    id: id,
                    header: empty,
                    content: content,
                    footer: empty,
                    containerValues: ContainerValues(base: ViewTraitCollection())
                )
            )
        }

        func walk(
            list: any ViewList,
            attribute: Attribute<any ViewList>?,
            transform: inout ViewList.SublistTransform
        ) {
            var start = 0
            list.applyNodes(from: &start, style: .init(), list: attribute, transform: &transform) { _, _, node, transform in
                switch node {
                case let .list(inner, attr):
                    walk(list: inner, attribute: attr, transform: &transform)
                case let .group(group):
                    for (inner, attr) in group.lists {
                        walk(list: inner, attribute: attr, transform: &transform)
                    }
                case let .section(section):
                    flushPending()
                    let header = SubviewsCollection(
                        children: _VariadicView.Children(section.header.list, contentSubgraph: subgraph, transform: transform)
                    )
                    let content = SubviewsCollection(
                        children: _VariadicView.Children(section.content.list, contentSubgraph: subgraph, transform: transform)
                    )
                    let footer = SubviewsCollection(
                        children: _VariadicView.Children(section.footer.list, contentSubgraph: subgraph, transform: transform)
                    )
                    let id = makeUniqueID(AnyHashable(section.id))
                    collected.append(
                        SectionConfiguration(
                            id: id,
                            header: header,
                            content: content,
                            footer: footer,
                            containerValues: ContainerValues(base: section.traits)
                        )
                    )
                case var .sublist(sublist):
                    if sublist.start < sublist.count {
                        transform.apply(sublist: &sublist)
                        pendingSublists.append(sublist)
                    }
                }
                return true
            }
        }

        Update.ensure {
            var transform = children.transform
            walk(list: children.list, attribute: nil, transform: &transform)
            flushPending()
        }
        self.sections = collected
    }

    public var startIndex: Int { sections.startIndex }

    public var endIndex: Int { sections.endIndex }

    public func index(before i: Int) -> Int { i - 1 }

    public func index(after i: Int) -> Int { i + 1 }

    public subscript(index: Int) -> SectionConfiguration {
        sections[index]
    }
}

@available(*, unavailable)
extension SectionCollection: Sendable {}

private struct ImplicitSectionID: Hashable {
    var elementID: ViewList.ID
}

private struct DisambiguatedSectionID: Hashable {
    var base: AnyHashable
    var index: Int
}

private struct SublistArrayViewList: ViewList {
    var sublists: [ViewList.Sublist]

    func count(style: IteratorStyle) -> Int {
        sublists.reduce(0) { $0 + style.applyGranularity(to: max(0, $1.count - $1.start)) }
    }

    func estimatedCount(style: IteratorStyle) -> Int {
        count(style: style)
    }

    var traitKeys: ViewTraitKeys? { nil }
    var viewIDs: ID.Views? { nil }
    var traits: Traits { .init() }

    func applyNodes(
        from start: inout Int,
        style: IteratorStyle,
        list: Attribute<any ViewList>?,
        transform: inout SublistTransform,
        to body: ApplyBody
    ) -> Bool {
        for sublist in sublists {
            let remaining = max(0, sublist.count - sublist.start)
            let count = style.applyGranularity(to: remaining)
            guard start < count else {
                start &-= count
                continue
            }
            var adjusted = sublist
            adjusted.start += start
            var localStart = 0
            start = 0
            if !body(&localStart, style, .sublist(adjusted), &transform) {
                return false
            }
        }
        return true
    }

    func edit(forID id: ID, since transaction: TransactionID) -> Edit? { nil }

    func firstOffset<OtherID>(forID id: OtherID, style: IteratorStyle) -> Int? where OtherID: Hashable { nil }
}

// MARK: - Group(sections:transform:)

/// The content of a ``Group`` made with ``Group/init(sections:transform:)``.
@available(OpenSwiftUI_v6_0, *)
public struct GroupSectionsOfContent<Sections, Content>: View where Sections: View, Content: View {
    let sections: Sections
    let transform: (SectionCollection) -> Content

    init(sections: Sections, transform: @escaping (SectionCollection) -> Content) {
        self.sections = sections
        self.transform = transform
    }

    @MainActor
    public var body: some View {
        _VariadicView.Tree(SectionsTransformRoot(transform: transform)) { sections }
    }
}

@available(*, unavailable)
extension GroupSectionsOfContent: Sendable {}

private struct SectionsTransformRoot<Content: View>: _VariadicView.MultiViewRoot {
    static var _viewListOptions: Int {
        _ViewListInputs.Options.requiresSections.rawValue
    }

    nonisolated static func _viewListCount(
        inputs: _ViewListCountInputs,
        body _: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        Content._viewListCount(inputs: inputs)
    }

    let transform: (SectionCollection) -> Content

    func body(children: _VariadicView.Children) -> some View {
        transform(SectionCollection(children: children))
    }
}

@available(OpenSwiftUI_v6_0, *)
extension Group {
    /// Constructs a group from the sections of `view`, after `transform` has rearranged them.
    public init<Base, Result>(
        sections view: Base,
        @ViewBuilder transform: @escaping (SectionCollection) -> Result
    ) where Content == GroupSectionsOfContent<Base, Result>, Base: View, Result: View {
        self.init(_content: GroupSectionsOfContent(sections: view, transform: transform))
    }
}
