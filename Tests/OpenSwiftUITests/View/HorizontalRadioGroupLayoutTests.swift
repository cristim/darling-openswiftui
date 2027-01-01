//
//  HorizontalRadioGroupLayoutTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
#endif
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct HorizontalRadioGroupLayoutTests {
    @Test
    func horizontalRadioGroupLayoutDefaultsToFalse() {
        let env = EnvironmentValues()
        #expect(!env.horizontalRadioGroupLayout)
    }

    #if os(macOS)
    @Test
    func horizontalRadioGroupLayoutWidensAndShortensRadioGroup() {
        let vertical = Picker("Choice", selection: .constant(0)) {
            Text("Alpha").tag(0)
            Text("Beta").tag(1)
            Text("Gamma").tag(2)
        }
        .pickerStyle(.radioGroup)
        .labelsHidden()

        let horizontal = vertical.horizontalRadioGroupLayout()

        let vSize = NSHostingView(rootView: vertical.fixedSize()).fittingSize
        let hSize = NSHostingView(rootView: horizontal.fixedSize()).fittingSize
        #expect(hSize.width > vSize.width)
        #expect(hSize.height < vSize.height)
    }
    #endif
}
