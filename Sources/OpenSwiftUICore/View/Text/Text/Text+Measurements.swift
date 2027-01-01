//
//  Text+Measurements.swift
//  OpenSwiftUICore

public import OpenCoreGraphicsShims

// GUESS: `Text.Measurements` resolves text against a default `EnvironmentValues`
// using `ResolvedStyledText.StringDrawing`. Vertical `writingMode` and truncated
// `textSuffix` layout are approximated until `TextLayoutManager` implements sizing.

@available(OpenSwiftUI_v5_0, *)
extension Text {
    /// Measures `Text` values within a proposed bounding size.
    @_spi(Private)
    @available(OpenSwiftUI_v5_0, *)
    public struct Measurements: Sendable {
        /// Additional layout options for measuring a `Text` value.
        public struct Context: Sendable, Equatable {
            public var writingMode: Text.WritingMode?
            public var textSuffix: Text.Suffix?

            public init(
                writingMode: Text.WritingMode? = nil,
                textSuffix: Text.Suffix? = nil
            ) {
                self.writingMode = writingMode
                self.textSuffix = textSuffix
            }
        }

        public init() {}

        /// Measures `text` constrained to `size` using `context`.
        public func size(
            of text: Text,
            in size: CGSize,
            context: Context = Context()
        ) -> CGSize {
            #if canImport(Darwin) && canImport(CoreText)
            var effectiveText = text
            if case let .alwaysVisible(suffixText) = context.textSuffix?.storage {
                effectiveText = text + suffixText
            }
            var environment = EnvironmentValues()
            if let writingMode = context.writingMode {
                environment.writingMode = writingMode
            }
            let layoutProperties = TextLayoutProperties(environment)
            let options = Text.ResolveOptions(for: environment)
            let (storage, properties) = effectiveText.resolveAttributedStringAndProperties(
                in: environment,
                includeDefaultAttributes: true,
                options: options,
                idiom: nil
            )
            let resolved = ResolvedStyledText.StringDrawing(
                storage: storage,
                layoutProperties: layoutProperties,
                layoutMargins: nil,
                stylePadding: properties.insets.negatedInsets,
                archiveOptions: .init(),
                isCollapsible: false,
                features: properties.features,
                suffix: .none,
                attachments: properties.customAttachments,
                styles: properties.styles,
                transitions: properties.transitions,
                scaleFactorOverride: nil
            )
            return resolved.size(in: size)
            #else
            _openSwiftUIPlatformUnimplementedWarning()
            return .zero
            #endif
        }
    }
}
