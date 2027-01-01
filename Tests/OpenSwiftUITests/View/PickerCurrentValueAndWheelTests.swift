// Copyright (C) 2026 Darling contributors

#if os(macOS)
import AppKit
import OpenAttributeGraphShims
#endif
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct PickerCurrentValueAndWheelTests {
    @Test
    @available(OpenSwiftUI_v6_0, *)
    func currentValueLabelInitializersPreserveFlagAndDisambiguateTitle() {
        var selection = 1
        let binding = Binding(get: { selection }, set: { selection = $0 })

        let plain = Picker("Choice", selection: binding) {
            Text("One").tag(1)
        }
        #expect(!plain.hasCurrentValueLabel)
        #expect(plain.makeCurrentValueLabel() == nil)

        let custom = Picker(selection: binding) {
            Text("One").tag(1)
        } label: {
            Text("Choice")
        } currentValueLabel: {
            Text("Selected: 1")
        }
        #expect(custom.hasCurrentValueLabel)
        #expect(custom.makeCurrentValueLabel() != nil)
        #expect(custom.resolvedLabel == Text("Choice"))

        let keyTitled = Picker("LocalizedChoice", selection: binding) {
            Text("One").tag(1)
        } currentValueLabel: {
            Text("Current")
        }
        #expect(keyTitled.hasCurrentValueLabel)
        #expect(keyTitled.makeCurrentValueLabel() != nil)
        #expect(keyTitled.resolvedLabel == Text(LocalizedStringKey("LocalizedChoice")))

        let dynamicTitle = "DynamicChoice"
        let stringTitled = Picker(dynamicTitle, selection: binding) {
            Text("One").tag(1)
        } currentValueLabel: {
            Text("Current")
        }
        #expect(stringTitled.hasCurrentValueLabel)
        #expect(stringTitled.makeCurrentValueLabel() != nil)
        #expect(stringTitled.resolvedLabel == Text(verbatim: "DynamicChoice"))
        #expect(stringTitled.resolvedLabel != Text("DynamicChoice"))
    }

    @Test
    @available(OpenSwiftUI_v1_0, *)
    func wheelPickerStyleConformsAndAppliesToEnvironment() {
        let style = WheelPickerStyle()
        let staticStyle: WheelPickerStyle = .wheel
        let _: any PickerStyle & Sendable = style
        let _: any PickerStyle & Sendable = staticStyle

        var env = EnvironmentValues()
        env.pickerStyle = WheelPickerStyle.wheel
        #expect(env.pickerStyle is WheelPickerStyle)

        var selection = 0
        let binding = Binding(get: { selection }, set: { selection = $0 })
        let styled = Picker("Mode", selection: binding) {
            Text("A").tag(0)
            Text("B").tag(1)
        }
        .pickerStyle(.wheel)
        let _: any View = styled
    }

    #if os(macOS)
    @Test(.disabled(if: attributeGraphVendor == .oag))
    @available(OpenSwiftUI_v6_0, *)
    func hostedWheelPickerRendersCurrentValueLabel() {
        _ = NSApplication.shared
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 120),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        defer { window.close() }

        var selection = 1
        let binding = Binding(get: { selection }, set: { selection = $0 })
        let picker = Picker("Flavor", selection: binding) {
            Text("OptionOne").tag(1)
            Text("OptionTwo").tag(2)
        } currentValueLabel: {
            Text("CustomCurrentSummary")
        }
        .pickerStyle(.wheel)

        let host = NSHostingView(rootView: picker)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        #expect(host.fittingSize.width > 0)
        #expect(host.fittingSize.height > 0)
    }
    #endif
}
