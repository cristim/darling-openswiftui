//
//  SectionsAndForEachTests.swift
//  OpenSwiftUITests

import Foundation
import OpenAttributeGraphShims
import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@available(OpenSwiftUI_v6_0, *)
private struct SectionTagKey: ContainerValueKey {
    static let defaultValue: String = "default"
}

@available(OpenSwiftUI_v6_0, *)
private extension ContainerValues {
    var sectionTag: String {
        get { self[SectionTagKey.self] }
        set { self[SectionTagKey.self] = newValue }
    }
}

@MainActor
@Suite(.tags(.aigc))
struct SectionsAndForEachTests {
    @Test
    @available(OpenSwiftUI_v6_0, *)
    func groupSectionsAndForEachTypes() {
        let group = Group(sections: Section {
            Color.red
            Color.blue
        } header: {
            Text("Header")
        } footer: {
            Text("Footer")
        }) { sections in
            VStack {
                ForEach(sections) { section in
                    VStack {
                        section.header
                        section.content
                        section.footer
                    }
                }
            }
        }
        let _: Group<GroupSectionsOfContent<Section<Text, TupleView<(Color, Color)>, Text>, VStack<ForEach<SectionCollection, SectionConfiguration.ID, VStack<TupleView<(SubviewsCollection, SubviewsCollection, SubviewsCollection)>>>>>> = group

        let subviewsForEach = ForEach(subviews: VStack { Color.red; Color.blue }) { subview in
            subview
        }
        let _: ForEach<ForEachSubviewCollection<Subview>, Subview.ID, Subview> = subviewsForEach
        #expect(subviewsForEach.data.isEmpty)

        let sectionsForEach = ForEach(sections: Section { Color.green }) { section in
            section.content
        }
        let _: ForEach<ForEachSectionCollection<SubviewsCollection>, SectionConfiguration.ID, SubviewsCollection> = sectionsForEach
        #expect(sectionsForEach.data.isEmpty)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    @available(OpenSwiftUI_v6_0, *)
    func groupSectionsExtractsExplicitImplicitMixedAndContainerValues() {
        var observedCounts: [(header: Int, content: Int, footer: Int, tag: String)] = []
        var observedIDs: [SectionConfiguration.ID] = []
        var implicitSubviewIDs: [Subview.ID] = []

        let view = Group(sections: Group {
            Color.red
            Color.green
            Section {
                Color.blue
            } header: {
                Color.yellow
                Color.orange
            } footer: {
                Color.purple
            }
            .containerValue(\.sectionTag, "explicit")
            Section {
                Color.pink
            }
            Color.cyan
        }) { sections -> VStack<ForEach<SectionCollection, SectionConfiguration.ID, VStack<TupleView<(SubviewsCollection, SubviewsCollection, SubviewsCollection)>>>> in
            observedCounts = sections.map { ($0.header.count, $0.content.count, $0.footer.count, $0.containerValues.sectionTag) }
            observedIDs = sections.map(\.id)
            if let first = sections.first, first.content.count == 2 {
                implicitSubviewIDs = [first.content[0].id, first.content[1].id]
            }
            return VStack {
                ForEach(sections) { section in
                    VStack {
                        section.header
                        section.content
                        section.footer
                    }
                }
            }
        }

        let dl = DisplayListUtil.renderDisplayList(view)
        #expect(DisplayListUtil.containsAnyColor(dl))
        #expect(observedCounts.count == 4)
        #expect(observedCounts[0] == (0, 2, 0, "default"))
        #expect(observedCounts[1] == (2, 1, 1, "explicit"))
        #expect(observedCounts[2] == (0, 1, 0, "default"))
        #expect(observedCounts[3] == (0, 1, 0, "default"))
        #expect(Set(observedIDs).count == 4)
        #expect(implicitSubviewIDs.count == 2)
        #expect(implicitSubviewIDs[0] != implicitSubviewIDs[1])

        var emptyCount = -1
        let emptyView = Group(sections: EmptyView()) { sections in
            emptyCount = sections.count
            return EmptyView()
        }
        _ = DisplayListUtil.renderDisplayList(emptyView)
        #expect(emptyCount == 0)
    }

    @Test(.disabled(if: attributeGraphVendor == .oag))
    @available(OpenSwiftUI_v6_0, *)
    func forEachSubviewsAndSectionsRenderInRootAndContainers() {
        let subviewsRoot = ForEach(subviews: Group {
            Color.red
            Color.blue
        }) { subview in
            subview
        }
        let dlRoot = DisplayListUtil.renderDisplayList(subviewsRoot)
        #expect(DisplayListUtil.containsAnyColor(dlRoot))

        let subviewsInStack = VStack {
            ForEach(subviews: Group {
                Color.red
                Color.green
                Color.blue
            }) { subview in
                subview
            }
        }
        let dlStack = DisplayListUtil.renderDisplayList(subviewsInStack)
        #expect(DisplayListUtil.containsAnyColor(dlStack))

        let sectionsRoot = ForEach(sections: Group {
            Section {
                Color.red
            } header: {
                Color.yellow
            }
            Color.blue
        }) { section in
            VStack {
                section.header
                section.content
            }
        }
        let dlSectionsRoot = DisplayListUtil.renderDisplayList(sectionsRoot)
        #expect(DisplayListUtil.containsAnyColor(dlSectionsRoot))

        let sectionsInForEach = VStack {
            ForEach(0..<2, id: \.self) { _ in
                Group(sections: Section {
                    Color.red
                    Color.blue
                }) { sections in
                    VStack {
                        ForEach(sections) { section in
                            section.content
                        }
                    }
                }
            }
        }
        let dlNested = DisplayListUtil.renderDisplayList(sectionsInForEach)
        #expect(DisplayListUtil.containsAnyColor(dlNested))
    }
}
