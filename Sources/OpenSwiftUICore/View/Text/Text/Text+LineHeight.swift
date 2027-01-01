//
//  Text+LineHeight.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 45A852A73BEF313599F8AEDEA4BAAE07 (SwiftUICore)

#if OPENSWIFTUI_DARLING
@_spi(SwiftUI) @_spi(Darling) public import CoreText
public import Foundation
import UIFoundation_Private

// MARK: - View + lineHeight

@available(OpenSwiftUI_v7_0, *)
extension View {
    /// Sets the distance between the baselines of the lines of text in this
    /// view.
    ///
    /// - Parameter lineHeight: The line height, or `nil` for the one that fits
    ///   the font.
    nonisolated public func lineHeight(_ lineHeight: AttributedString.LineHeight?) -> some View {
        environment(\.lineHeight, lineHeight)
    }
}

// MARK: - EnvironmentValues + lineHeight

private struct LineHeightKey: EnvironmentKey {
    static var defaultValue: AttributedString.LineHeight? { nil }
}

@available(OpenSwiftUI_v7_0, *)
extension EnvironmentValues {
    /// The distance between the baselines of lines of text.
    ///
    /// The default is `nil`, for a line height that fits the font.
    public var lineHeight: AttributedString.LineHeight? {
        get { self[LineHeightKey.self] }
        set { self[LineHeightKey.self] = newValue }
    }
}

// MARK: - NSAttributedString + lineHeight

/// Where lines of a height are, which the text engine doesn't know: it adds the height above the text.
struct LineHeightMetrics {
    /// The distance from the top to the baseline of the first line.
    var firstBaseline: CGFloat

    /// How far the glyphs of the first and the last line are raised to be in
    /// their place, which the baselines from the text engine don't count.
    var firstRaise: CGFloat
    var lastRaise: CGFloat

    /// How far the text reaches below its last line.
    var overflow: CGFloat
}

extension NSAttributedString.Key {
    fileprivate static let lineHeightMetrics = NSAttributedString.Key("OpenSwiftUI.lineHeightMetrics")
}

extension NSAttributedString {
    /// The string with lines of the height in all paragraphs.
    ///
    /// The glyphs of a line need their point size above the baseline, more if
    /// they are raised, and as much below it as they are lowered. The line
    /// height starts from the sum. All lines of a paragraph get the height of
    /// the one that needs most, while macOS looks at each line.
    func withLineHeight(_ lineHeight: AttributedString.LineHeight) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: self)
        var paragraphs: [(range: NSRange, above: CGFloat, below: CGFloat, shift: CGFloat)] = []
        var start = 0
        while start < length {
            let range = (string as NSString).paragraphRange(for: NSRange(location: start, length: 0))
            var above = CGFloat.zero, below = CGFloat.zero, descent = CGFloat.zero
            enumerateAttributes(in: range) { attributes, _, _ in
                guard let value = attributes[.kitFont] else { return }
                let font = value as! CTFont
                let offset = attributes[.kitBaselineOffset] as? CGFloat ?? 0
                above = max(above, CTFontGetSize(font) + max(offset, 0))
                below = max(below, -offset)
                descent = max(descent, (font.ascender + font.descender).rounded(.up) - font.ascender.rounded())
            }
            guard let distance = lineHeight.baselineDistance(pointSize: above + below) else {
                return self
            }
            // A paragraph style takes 0 for no limit.
            let height = max(distance, .leastNonzeroMagnitude)
            enumerateAttribute(.kitParagraphStyle, in: range) { value, range, _ in
                let style = NSMutableParagraphStyle()
                if let value = value as? NSParagraphStyle {
                    style.setParagraphStyle(value)
                }
                style.minimumLineHeight = height
                style.maximumLineHeight = height
                result.addAttribute(.kitParagraphStyle, value: style, range: range)
            }
            paragraphs.append((range, above, below, above + below + descent - height))
            start = NSMaxRange(range)
        }
        guard let first = paragraphs.first, let shift = paragraphs.map(\.shift).max() else {
            return self
        }
        // The whole text moves by the largest shift, and the other paragraphs are raised by the difference.
        let raises = paragraphs.map { max(0, $0.below + shift - $0.shift) }
        for (paragraph, raise) in zip(paragraphs, raises) where raise > 0 {
            enumerateAttribute(.kitBaselineOffset, in: paragraph.range) { value, range, _ in
                result.addAttribute(.kitBaselineOffset, value: (value as? CGFloat ?? 0) + raise, range: range)
            }
        }
        // QUIRK: the first baseline is one point size (more if raised) below the top, whatever the line height is.
        // Not documented. Evidence: sizes and baselines from ImageRenderer on macOS 26.7.3, black box (tier 2).
        // Test: swiftui_gui_line_height in darling-swift.
        result.addAttribute(
            .lineHeightMetrics,
            value: LineHeightMetrics(
                firstBaseline: first.above,
                firstRaise: raises[0],
                lastRaise: raises[raises.count - 1],
                overflow: max(shift, 0)
            ),
            range: NSRange(location: 0, length: 1)
        )
        return result
    }

    var lineHeightMetrics: LineHeightMetrics? {
        length == 0 ? nil : attribute(.lineHeightMetrics, at: 0, effectiveRange: nil) as? LineHeightMetrics
    }
}
#endif
