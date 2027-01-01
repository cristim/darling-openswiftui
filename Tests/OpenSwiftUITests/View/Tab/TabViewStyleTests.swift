//
//  TabViewStyleTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@available(OpenSwiftUI_v6_0, *)
private func makeStyledTabViews() -> (some View, some View, some View, some View) {
    let v1 = Text("A").tabViewStyle(.automatic)
    let v2 = Text("B").tabViewStyle(.page)
    let v3 = Text("C").tabViewStyle(.page(indexDisplayMode: .never))
    let v4 = Text("D").tabViewStyle(.tabBarOnly)
    return (v1, v2, v3, v4)
}

@Suite(.tags(.aigc))
struct TabViewStyleTests {
    @Test
    @available(OpenSwiftUI_v2_0, *)
    func pageTabViewStyleStoresIndexDisplayMode() {
        #expect(PageTabViewStyle.IndexDisplayMode.automatic.storage != .always)
        #expect(PageTabViewStyle.IndexDisplayMode.always.storage != .never)
        #expect(PageTabViewStyle.IndexDisplayMode.never.storage != .automatic)

        let sendableMode: any Sendable = PageTabViewStyle.IndexDisplayMode.never
        _ = sendableMode

        let defaultInit = PageTabViewStyle()
        #expect(defaultInit.indexDisplayMode.storage == .automatic)

        let defaultPage: PageTabViewStyle = .page
        #expect(defaultPage.indexDisplayMode.storage == .automatic)

        let alwaysPage: PageTabViewStyle = .page(indexDisplayMode: .always)
        #expect(alwaysPage.indexDisplayMode.storage == .always)

        let neverPage = PageTabViewStyle(indexDisplayMode: .never)
        #expect(neverPage.indexDisplayMode.storage == .never)
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func environmentStoresAndUpdatesTabViewStyle() {
        var env = EnvironmentValues()
        #expect(env.tabViewStyle is DefaultTabViewStyle)

        env.tabViewStyle = PageTabViewStyle.page(indexDisplayMode: .never)
        let pageStyle = env.tabViewStyle as? PageTabViewStyle
        #expect(pageStyle?.indexDisplayMode.storage == .never)

        env.tabViewStyle = TabBarOnlyTabViewStyle.tabBarOnly
        #expect(env.tabViewStyle is TabBarOnlyTabViewStyle)
    }

    @Test
    @available(OpenSwiftUI_v6_0, *)
    func tabViewStyleModifierWritesEnvironmentFromNonisolatedContext() throws {
        let (v1, v2, v3, v4) = makeStyledTabViews()

        let m1 = try #require(v1 as? ModifiedContent<Text, _EnvironmentKeyWritingModifier<any TabViewStyle>>)
        #expect(m1.modifier.keyPath == \.tabViewStyle)
        #expect(m1.modifier.value is DefaultTabViewStyle)

        let m2 = try #require(v2 as? ModifiedContent<Text, _EnvironmentKeyWritingModifier<any TabViewStyle>>)
        #expect(m2.modifier.keyPath == \.tabViewStyle)
        let p2 = try #require(m2.modifier.value as? PageTabViewStyle)
        #expect(p2.indexDisplayMode.storage == .automatic)

        let m3 = try #require(v3 as? ModifiedContent<Text, _EnvironmentKeyWritingModifier<any TabViewStyle>>)
        #expect(m3.modifier.keyPath == \.tabViewStyle)
        let p3 = try #require(m3.modifier.value as? PageTabViewStyle)
        #expect(p3.indexDisplayMode.storage == .never)

        let m4 = try #require(v4 as? ModifiedContent<Text, _EnvironmentKeyWritingModifier<any TabViewStyle>>)
        #expect(m4.modifier.keyPath == \.tabViewStyle)
        #expect(m4.modifier.value is TabBarOnlyTabViewStyle)
    }
}
