//
//  ResolvedStyledText+RunPaint.swift
//  OpenSwiftUICore
//
//  Copyright (C) 2026 Darling contributors

import Foundation

extension Color.Resolved {
    /// The color that stands for the foreground style of the view in a resolved text.
    static let foregroundKey = Color.Resolved(linearWhite: -1, opacity: 1)

    /// The color that stands for an element of `Text.ResolvedProperties.styles` in a resolved text.
    static func key(forStyle index: Int) -> Color.Resolved {
        .init(linearRed: -1, linearGreen: -1, linearBlue: Float(index) / 1024, opacity: 1)
    }
}

extension ResolvedStyledText {
    /// What a run of the text is painted with.
    package enum RunPaint: Hashable {
        /// The color in the run's attributes.
        case ownColor
        /// The foreground style of the view.
        case foreground
        /// An element of `styles`.
        case style(Int)
    }

    /// The paints that the text needs, from back to front.
    package var runPaints: [RunPaint] {
        var paints: [RunPaint] = []
        forEachRun { attributes, _, paint in
            if !paints.contains(paint) {
                paints.append(paint)
            }
            // A background and a line with its own color keep that color, whatever the text is painted with.
            if !paints.contains(.ownColor), Self.ownColorKeys.contains(where: { attributes[$0] != nil }) {
                paints.append(.ownColor)
            }
        }
        if let index = paints.firstIndex(of: .ownColor) {
            paints.insert(paints.remove(at: index), at: 0)
        }
        return paints
    }

    /// The same text, laid out alike, with everything transparent that isn't painted with `paint`. What a style paints
    /// gets `color`.
    package func showing(_ paint: RunPaint, in color: Color.Resolved) -> ResolvedStyledText {
        guard let storage else { return self }
        let result = NSMutableAttributedString(attributedString: storage)
        let clear = Color.Resolved.clear.kitColor
        forEachRun { attributes, range, runPaint in
            if paint != .ownColor {
                result.removeAttribute(.kitBackgroundColor, range: range)
                for key in Self.ownColorKeys where key != .kitBackgroundColor && attributes[key] != nil {
                    result.addAttribute(key, value: clear, range: range)
                }
                result.addAttribute(
                    .kitForegroundColor,
                    value: runPaint == paint ? color.kitColor : clear,
                    range: range
                )
            } else if runPaint != .ownColor {
                result.addAttribute(.kitForegroundColor, value: clear, range: range)
            }
        }
        return ResolvedStyledText.styledText(
            storage: result,
            layoutProperties: layoutProperties,
            layoutMargins: layoutMargins,
            stylePadding: stylePadding,
            archiveOptions: archiveOptions,
            isCollapsible: isCollapsible,
            features: features.subtracting(.keyColor),
            suffix: .none,
            attachments: .init(),
            styles: [],
            transitions: transitions,
            scaleFactorOverride: scaleFactorOverride
        )
    }

    private static var ownColorKeys: [NSAttributedString.Key] {
        [.kitBackgroundColor, .kitUnderlineColor, .kitStrikethroughColor]
    }

    private func forEachRun(_ body: ([NSAttributedString.Key: Any], NSRange, RunPaint) -> Void) {
        guard let storage else { return }
        let keys = [(Color.Resolved.foregroundKey.kitColor, RunPaint.foreground)]
            + styles.indices.map { (Color.Resolved.key(forStyle: $0).kitColor, .style($0)) }
        storage.enumerateAttributes(in: NSRange(location: 0, length: storage.length)) { attributes, range, _ in
            let color = attributes[.kitForegroundColor] as? NSObject
            body(attributes, range, keys.first { $0.0.isEqual(color) }?.1 ?? .ownColor)
        }
    }
}
