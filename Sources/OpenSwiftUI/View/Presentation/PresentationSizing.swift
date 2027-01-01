// Copyright (C) 2026 Lubos Dolezel

public import OpenCoreGraphicsShims
@_spi(Private)
public import OpenSwiftUICore

// MARK: - PresentationAdaptation

/// Describes how a presentation adapts to compact size classes.
@available(OpenSwiftUI_v4_4, *)
public struct PresentationAdaptation: Sendable {
    package enum Kind: Hashable, Sendable {
        case automatic
        case none
        case popover
        case sheet
        case fullScreenCover
    }

    package let kind: Kind

    private init(kind: Kind) {
        self.kind = kind
    }

    /// Uses the default presentation adaptation for the platform and context.
    public static var automatic: PresentationAdaptation {
        PresentationAdaptation(kind: .automatic)
    }

    /// Prevents the presentation from adapting in compact size classes.
    public static var none: PresentationAdaptation {
        PresentationAdaptation(kind: .none)
    }

    /// Adapts the presentation to a popover when possible.
    public static var popover: PresentationAdaptation {
        PresentationAdaptation(kind: .popover)
    }

    /// Adapts the presentation to a sheet when possible.
    public static var sheet: PresentationAdaptation {
        PresentationAdaptation(kind: .sheet)
    }

    /// Adapts the presentation to a full-screen cover when possible.
    public static var fullScreenCover: PresentationAdaptation {
        PresentationAdaptation(kind: .fullScreenCover)
    }
}

@available(OpenSwiftUI_v4_4, *)
package struct PresentationCompactAdaptationValue: Equatable, Sendable {
    package let horizontal: PresentationAdaptation.Kind
    package let vertical: PresentationAdaptation.Kind

    package init(
        horizontal: PresentationAdaptation.Kind,
        vertical: PresentationAdaptation.Kind
    ) {
        self.horizontal = horizontal
        self.vertical = vertical
    }
}

@available(OpenSwiftUI_v4_4, *)
package struct PresentationCompactAdaptationPreferenceKey: HostPreferenceKey {
    package typealias Value = PresentationCompactAdaptationValue?

    package static func reduce(
        value: inout PresentationCompactAdaptationValue?,
        nextValue: () -> PresentationCompactAdaptationValue?
    ) {
        if let next = nextValue() {
            value = next
        }
    }
}

@available(OpenSwiftUI_v4_4, *)
extension View {
    /// Specifies how to adapt a presentation to compact size classes.
    nonisolated public func presentationCompactAdaptation(
        _ adaptation: PresentationAdaptation
    ) -> some View {
        presentationCompactAdaptation(horizontal: adaptation, vertical: adaptation)
    }

    /// Specifies how to adapt a presentation independently for compact horizontal and vertical size classes.
    nonisolated public func presentationCompactAdaptation(
        horizontal horizontalAdaptation: PresentationAdaptation,
        vertical verticalAdaptation: PresentationAdaptation
    ) -> some View {
        transformPreference(PresentationCompactAdaptationPreferenceKey.self) { value in
            value = PresentationCompactAdaptationValue(
                horizontal: horizontalAdaptation.kind,
                vertical: verticalAdaptation.kind
            )
        }
    }
}

// MARK: - PresentationSizing

/// A proxy representing the root view of a presentation for size measurements.
@available(OpenSwiftUI_v6_0, *)
public struct PresentationSizingRoot {
    private let measure: (ProposedViewSize) -> CGSize

    package init(sizeThatFits: @escaping (ProposedViewSize) -> CGSize) {
        self.measure = sizeThatFits
    }

    /// Returns the root view's fitted size for the given size proposal.
    public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        measure(proposal)
    }
}

/// Contextual information provided when sizing a presentation.
@available(OpenSwiftUI_v6_0, *)
public struct PresentationSizingContext: Sendable {
    /// The available size of the container hosting the presentation.
    package let containerSize: CGSize

    package init(containerSize: CGSize) {
        self.containerSize = containerSize
    }
}

/// A type that computes the proposed size for a presentation.
@available(OpenSwiftUI_v6_0, *)
public protocol PresentationSizing {
    /// Returns the proposed size for `root` inside `context`.
    func proposedSize(
        for root: PresentationSizingRoot,
        context: PresentationSizingContext
    ) -> ProposedViewSize
}

@available(OpenSwiftUI_v6_0, *)
private func clampedPresentationProposal(
    containerSize: CGSize,
    preferredWidth: CGFloat,
    preferredHeight: CGFloat
) -> ProposedViewSize {
    let width: CGFloat? = if containerSize.width.isFinite && containerSize.width > 0 {
        min(containerSize.width, preferredWidth)
    } else {
        preferredWidth
    }
    let height: CGFloat? = if containerSize.height.isFinite && containerSize.height > 0 {
        min(containerSize.height, preferredHeight)
    } else {
        preferredHeight
    }
    return ProposedViewSize(width: width, height: height)
}

/// The default presentation sizing for the platform and context.
@available(OpenSwiftUI_v6_0, *)
public struct AutomaticPresentationSizing: PresentationSizing, Sendable {
    public init() {}

    public func proposedSize(
        for root: PresentationSizingRoot,
        context: PresentationSizingContext
    ) -> ProposedViewSize {
        .unspecified
    }
}

/// A presentation sizing suited for form content.
@available(OpenSwiftUI_v6_0, *)
public struct FormPresentationSizing: PresentationSizing, Sendable {
    public init() {}

    public func proposedSize(
        for root: PresentationSizingRoot,
        context: PresentationSizingContext
    ) -> ProposedViewSize {
        clampedPresentationProposal(
            containerSize: context.containerSize,
            // Proposed by .form on macOS 26.7.3.
            preferredWidth: 470,
            preferredHeight: 400
        )
    }
}

/// A presentation sizing suited for page-sized content.
@available(OpenSwiftUI_v6_0, *)
public struct PagePresentationSizing: PresentationSizing, Sendable {
    public init() {}

    public func proposedSize(
        for root: PresentationSizingRoot,
        context: PresentationSizingContext
    ) -> ProposedViewSize {
        clampedPresentationProposal(
            containerSize: context.containerSize,
            // Proposed by .page on macOS 26.7.3: the proportions of an ISO 216 sheet.
            preferredWidth: 704,
            preferredHeight: 704 * 2.0.squareRoot()
        )
    }
}

/// A presentation sizing that fits the ideal size of the presented content.
@available(OpenSwiftUI_v6_0, *)
public struct FittedPresentationSizing: PresentationSizing, Sendable {
    public init() {}

    public func proposedSize(
        for root: PresentationSizingRoot,
        context: PresentationSizingContext
    ) -> ProposedViewSize {
        ProposedViewSize(root.sizeThatFits(.unspecified))
    }
}

@available(OpenSwiftUI_v6_0, *)
package struct FittedAxisPresentationSizing<Base: PresentationSizing>: PresentationSizing {
    package let base: Base
    package let horizontal: Bool
    package let vertical: Bool

    package func proposedSize(
        for root: PresentationSizingRoot,
        context: PresentationSizingContext
    ) -> ProposedViewSize {
        let baseProposal = base.proposedSize(for: root, context: context)
        guard horizontal || vertical else {
            return baseProposal
        }
        let measureProposal = ProposedViewSize(
            width: horizontal ? nil : baseProposal.width,
            height: vertical ? nil : baseProposal.height
        )
        let fitted = root.sizeThatFits(measureProposal)
        return ProposedViewSize(
            width: horizontal ? fitted.width : baseProposal.width,
            height: vertical ? fitted.height : baseProposal.height
        )
    }
}

@available(OpenSwiftUI_v6_0, *)
extension FittedAxisPresentationSizing: Sendable where Base: Sendable {}

@available(OpenSwiftUI_v6_0, *)
package struct StickyPresentationSizing<Base: PresentationSizing>: PresentationSizing {
    package let base: Base
    package let horizontal: Bool
    package let vertical: Bool

    package func proposedSize(
        for root: PresentationSizingRoot,
        context: PresentationSizingContext
    ) -> ProposedViewSize {
        base.proposedSize(for: root, context: context)
    }
}

@available(OpenSwiftUI_v6_0, *)
extension StickyPresentationSizing: Sendable where Base: Sendable {}

@available(OpenSwiftUI_v6_0, *)
extension PresentationSizing where Self == AutomaticPresentationSizing {
    /// The platform default presentation sizing.
    public static var automatic: AutomaticPresentationSizing {
        AutomaticPresentationSizing()
    }
}

@available(OpenSwiftUI_v6_0, *)
extension PresentationSizing where Self == FormPresentationSizing {
    /// A sizing suitable for form presentations.
    public static var form: FormPresentationSizing {
        FormPresentationSizing()
    }
}

@available(OpenSwiftUI_v6_0, *)
extension PresentationSizing where Self == PagePresentationSizing {
    /// A sizing suitable for page presentations.
    public static var page: PagePresentationSizing {
        PagePresentationSizing()
    }
}

@available(OpenSwiftUI_v6_0, *)
extension PresentationSizing where Self == FittedPresentationSizing {
    /// A sizing that fits the ideal size of the presented content.
    public static var fitted: FittedPresentationSizing {
        FittedPresentationSizing()
    }
}

@available(OpenSwiftUI_v6_0, *)
extension PresentationSizing {
    /// Returns a sizing that fits the presentation along the specified axes.
    public func fitted(
        horizontal: Bool = true,
        vertical: Bool = true
    ) -> some PresentationSizing {
        FittedAxisPresentationSizing(base: self, horizontal: horizontal, vertical: vertical)
    }

    /// Returns a sizing that prevents shrinking along the specified axes after growth.
    public func sticky(
        horizontal: Bool = false,
        vertical: Bool = false
    ) -> some PresentationSizing {
        StickyPresentationSizing(base: self, horizontal: horizontal, vertical: vertical)
    }
}

@available(OpenSwiftUI_v6_0, *)
package struct PresentationSizingPreferenceKey: HostPreferenceKey {
    package typealias Value = (any PresentationSizing)?

    package static func reduce(
        value: inout (any PresentationSizing)?,
        nextValue: () -> (any PresentationSizing)?
    ) {
        if let next = nextValue() {
            value = next
        }
    }
}

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Sets the sizing behavior for the enclosing presentation.
    nonisolated public func presentationSizing<S>(
        _ sizing: S
    ) -> some View where S: PresentationSizing {
        transformPreference(PresentationSizingPreferenceKey.self) { value in
            value = sizing
        }
    }
}
