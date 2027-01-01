//
//  AccessibilityCustomContentTests.swift
//  OpenSwiftUITests

#if canImport(Accessibility)
import Accessibility
#endif
@testable import OpenSwiftUI
import OpenSwiftUICore
import Testing

@Suite("AccessibilityCustomContent")
struct AccessibilityCustomContentTests {
    @Test
    @available(OpenSwiftUI_v3_0, *)
    func keyInitializersAndEquality() {
        let implicitA = AccessibilityCustomContentKey("Orientation")
        let implicitB = AccessibilityCustomContentKey(LocalizedStringKey("Orientation"))
        let explicitMatchingID = AccessibilityCustomContentKey("Orientation", id: "Orientation")
        let implicitDifferent = AccessibilityCustomContentKey("Resolution")
        #expect(implicitA == implicitB)
        #expect(implicitA == explicitMatchingID)
        #expect(implicitA != implicitDifferent)
        #expect(implicitA.label == Text(LocalizedStringKey("Orientation")))
        #expect(implicitA.id == "Orientation")

        let explicitKeyA = AccessibilityCustomContentKey("Orientation", id: "orientation-id")
        let explicitKeyB = AccessibilityCustomContentKey(Text("Orientation"), id: "orientation-id")
        let explicitDifferentID = AccessibilityCustomContentKey("Orientation", id: "other-id")
        let explicitDifferentLabel = AccessibilityCustomContentKey("Angle", id: "orientation-id")
        #expect(explicitKeyA == explicitKeyB)
        #expect(explicitKeyA != implicitA)
        #expect(explicitKeyA != explicitDifferentID)
        #expect(explicitKeyA != explicitDifferentLabel)
        #expect(explicitKeyA.id == "orientation-id")

        let textKeyA = AccessibilityCustomContentKey(Text(verbatim: "Seat"), id: "seat")
        let textKeyB = AccessibilityCustomContentKey(Text(verbatim: "Seat"), id: "seat")
        let textKeyDifferent = AccessibilityCustomContentKey(Text(verbatim: "Row"), id: "seat")
        #expect(textKeyA == textKeyB)
        #expect(textKeyA != textKeyDifferent)
        #expect(textKeyA.label == Text(verbatim: "Seat"))
        #expect(textKeyA.id == "seat")
    }

    #if canImport(Accessibility)
    @Test
    @available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
    func entryInitializersAndEquality() {
        let key = AccessibilityCustomContentKey("Orientation")
        let otherKey = AccessibilityCustomContentKey("Resolution")
        let defaultEntry = AccessibilityCustomContentEntry(key, value: Text(verbatim: "Landscape"))
        let explicitDefault = AccessibilityCustomContentEntry(
            key,
            value: Text(verbatim: "Landscape"),
            importance: .default
        )
        let highEntry = AccessibilityCustomContentEntry(
            key,
            value: Text(verbatim: "Landscape"),
            importance: .high
        )
        let otherValue = AccessibilityCustomContentEntry(
            key,
            value: Text(verbatim: "Portrait"),
            importance: .default
        )
        let otherKeyEntry = AccessibilityCustomContentEntry(
            otherKey,
            value: Text(verbatim: "Landscape"),
            importance: .default
        )

        #expect(defaultEntry == explicitDefault)
        #expect(defaultEntry != highEntry)
        #expect(defaultEntry != otherValue)
        #expect(defaultEntry != otherKeyEntry)
        #expect(defaultEntry.key == key)
        #expect(defaultEntry.value == Text(verbatim: "Landscape"))
        #expect(defaultEntry.importance == .default)
        #expect(highEntry.importance == .high)
    }
    #endif
}
