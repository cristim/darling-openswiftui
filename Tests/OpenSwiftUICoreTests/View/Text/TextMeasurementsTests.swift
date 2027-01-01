//
//  TextMeasurementsTests.swift
//  OpenSwiftUICoreTests

import Foundation
@_spi(Private)
import OpenSwiftUICore
import Testing

struct TextMeasurementsTests {
    @Test
    @available(OpenSwiftUI_v5_0, *)
    func contextDefaultsAndEquality() {
        let defaultCtx = Text.Measurements.Context()
        #expect(defaultCtx.writingMode == nil)
        #expect(defaultCtx.textSuffix == nil)

        let customCtx = Text.Measurements.Context(
            writingMode: .verticalRightToLeft,
            textSuffix: .alwaysVisible(Text("..."))
        )
        #expect(customCtx.writingMode == .verticalRightToLeft)
        #expect(customCtx.textSuffix == .alwaysVisible(Text("...")))
        #expect(customCtx != defaultCtx)

        let equalCtx = Text.Measurements.Context(
            writingMode: .verticalRightToLeft,
            textSuffix: .alwaysVisible(Text("..."))
        )
        #expect(customCtx == equalCtx)
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func sizeMeasuresTextAndRespectsBoundsAndSuffixes() {
        let measurements = Text.Measurements()
        let bounds = CGSize(width: 400, height: 200)
        let shortSize = measurements.size(of: Text("Hi"), in: bounds)
        let longSize = measurements.size(
            of: Text("Hello, this is a significantly longer string"),
            in: bounds
        )

        #if canImport(Darwin) && canImport(CoreText)
        #expect(shortSize.width > 0)
        #expect(shortSize.height > 0)
        #expect(longSize.width > shortSize.width)

        let narrowSize = measurements.size(
            of: Text("Hello, this is a significantly longer string"),
            in: CGSize(width: 60, height: 400)
        )
        #expect(narrowSize.width <= 60.5)
        #expect(narrowSize.height > longSize.height)

        // Non-alwaysVisible suffixes do not widen non-truncating text
        let noneSuffix = measurements.size(
            of: Text("Hi"),
            in: bounds,
            context: Text.Measurements.Context(textSuffix: .none)
        )
        let autoSuffix = measurements.size(
            of: Text("Hi"),
            in: bounds,
            context: Text.Measurements.Context(textSuffix: .automatic)
        )
        let truncSuffix = measurements.size(
            of: Text("Hi"),
            in: bounds,
            context: Text.Measurements.Context(textSuffix: .truncated(Text(" - extended suffix")))
        )
        #expect(noneSuffix == shortSize)
        #expect(autoSuffix == shortSize)
        #expect(truncSuffix == shortSize)

        let alwaysVisibleSuffix = measurements.size(
            of: Text("Hi"),
            in: bounds,
            context: Text.Measurements.Context(
                writingMode: .horizontalTopToBottom,
                textSuffix: .alwaysVisible(Text(" - extended suffix"))
            )
        )
        #expect(alwaysVisibleSuffix.width > shortSize.width)

        let verticalSize = measurements.size(
            of: Text("Hi"),
            in: bounds,
            context: Text.Measurements.Context(writingMode: .verticalRightToLeft)
        )
        #expect(verticalSize.width > 0 && verticalSize.height > 0)

        // Edge cases: empty text, zero bounds, infinite bounds
        let emptySize = measurements.size(of: Text(""), in: bounds)
        #expect(emptySize.width == 0 && emptySize.height >= 0)

        let zeroBoundSize = measurements.size(of: Text("Hi"), in: .zero)
        #expect(zeroBoundSize.width >= 0 && zeroBoundSize.height >= 0)

        let infiniteBoundSize = measurements.size(
            of: Text("Hi"),
            in: CGSize(width: CGFloat.infinity, height: CGFloat.infinity)
        )
        #expect(infiniteBoundSize.width > 0 && infiniteBoundSize.height > 0)
        #expect(infiniteBoundSize.width.isFinite && infiniteBoundSize.height.isFinite)
        #else
        #expect(shortSize == .zero)
        #expect(longSize == .zero)
        #endif
    }
}
