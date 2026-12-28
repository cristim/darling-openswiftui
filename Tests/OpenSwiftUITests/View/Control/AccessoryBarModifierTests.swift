//
//  AccessoryBarModifierTests.swift
//  OpenSwiftUITests

@_spi(Private) @testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct AccessoryBarModifierTests {
    @Test
    func theBarIsAboveTheView() {
        var made = 0
        let view = Text("below").accessoryBar { () -> Color in
            made += 1
            return .red
        }
        #expect(made == 1)
        #expect(type(of: view) == VStack<TupleView<(HStack<Color>, Text)>>.self)
    }

    @Test
    func theInformationButtonFollowsTheView() {
        let view = Text("row").formInfoAction {}
        let name = String(describing: type(of: view))
        #expect(name.hasPrefix("HStack<TupleView<(Text, "))
        #expect(name.contains("Button<"))
    }
}
