//
//  ResolvedStyledTextRunPaintTests.swift
//  OpenSwiftUICoreTests
//
//  Copyright (C) 2026 Darling contributors

import Foundation
@_spi(ForOpenSwiftUIOnly) @_spi(Private) @testable import OpenSwiftUICore
import Testing

struct ResolvedStyledTextRunPaintTests {
    private static let gradient = LinearGradient(
        gradient: Gradient(colors: [.red, .blue]),
        startPoint: .leading,
        endPoint: .trailing
    )

    private func resolve(_ text: Text) -> ResolvedStyledText {
        let (storage, properties) = text.resolveAttributedStringAndProperties(
            in: EnvironmentValues(),
            includeDefaultAttributes: false,
            options: [.allowsKeyColors]
        )
        return ResolvedStyledText.styledText(
            storage: storage,
            layoutProperties: TextLayoutProperties(),
            features: properties.features,
            styles: properties.styles
        )
    }

    /// The characters that are not transparent, with a dot for each of the others.
    private func visible(_ text: ResolvedStyledText) throws -> String {
        let storage = try #require(text.storage)
        return storage.string.enumerated().map { index, character in
            let color = storage.attribute(.kitForegroundColor, at: index, effectiveRange: nil) as? NSObject
            return color == Color.Resolved.clear.kitColor ? "." : String(character)
        }.joined()
    }

    @Test(.tags(.aigc))
    func textWithoutStylesHasOnlyItsOwnColor() {
        #expect(resolve(Text("ab")).runPaints == [.ownColor])
    }

    @Test(.tags(.aigc))
    func eachPaintShowsItsRuns() throws {
        let text = resolve(
            Text("a").foregroundStyle(Self.gradient)
                + Text("b").foregroundColor(.green)
                + Text("c").modified(with: .foregroundKeyColor())
        )
        #expect(text.runPaints == [.ownColor, .style(0), .foreground])
        #expect(try visible(text.showing(.style(0), in: .white)) == "a..")
        #expect(try visible(text.showing(.ownColor, in: .white)) == ".b.")
        #expect(try visible(text.showing(.foreground, in: .white)) == "..c")
        #expect(!text.showing(.foreground, in: .white).needsStyledRendering)
    }

    @Test(.tags(.aigc))
    func aLineKeepsItsColor() throws {
        let text = resolve(Text("a").underline(color: .green).foregroundStyle(Self.gradient))
        #expect(text.runPaints == [.ownColor, .style(0)])
        func lineColor(_ text: ResolvedStyledText) throws -> NSObject? {
            try #require(text.storage).attribute(.kitUnderlineColor, at: 0, effectiveRange: nil) as? NSObject
        }
        let green = try lineColor(text)
        #expect(green != nil)
        #expect(try lineColor(text.showing(.ownColor, in: .white)) == green)
        #expect(try lineColor(text.showing(.style(0), in: .white)) == Color.Resolved.clear.kitColor)
    }

    @Test(.tags(.aigc))
    func aGradientIsPreparedForTextAsAKeyColor() {
        var shape = _ShapeStyle_Shape(operation: .prepareText(level: 0), environment: EnvironmentValues())
        Self.gradient._apply(to: &shape)
        guard case .preparedText(.foregroundKeyColor) = shape.result else {
            Issue.record("Expected a key color")
            return
        }
    }
}
