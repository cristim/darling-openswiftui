// Copyright (C) 2026 Lubos Dolezel

public import OpenCoreGraphicsShims
public import OpenSwiftUICore

// MARK: - ScrollTargetBehaviorContext

/// The context in which a scroll target behavior updates its target.
@available(OpenSwiftUI_v5_0, *)
public struct ScrollTargetBehaviorContext: CustomDebugStringConvertible {
    /// The original target when the scroll gesture began.
    public private(set) var originalTarget: ScrollTarget

    /// The current velocity of the scrollable view's scroll gesture.
    public private(set) var velocity: CGVector

    /// The size of the container of the scrollable view.
    public private(set) var containerSize: CGSize

    /// The axes in which the scrollable view scrolls.
    public private(set) var axes: Axis.Set

    package init(
        originalTarget: ScrollTarget,
        velocity: CGVector,
        containerSize: CGSize,
        axes: Axis.Set
    ) {
        self.originalTarget = originalTarget
        self.velocity = velocity
        self.containerSize = containerSize
        self.axes = axes
    }

    public var debugDescription: String {
        "<ScrollTargetBehaviorContext: originalTarget=\(originalTarget), velocity=\(velocity), containerSize=\(containerSize), axes=\(axes)>"
    }
}

// MARK: - ScrollTargetBehavior

/// A type that defines the scroll behavior of a scrollable view.
@available(OpenSwiftUI_v5_0, *)
public protocol ScrollTargetBehavior {
    /// Updates the proposed target that a scrollable view should scroll to.
    func updateTarget(_ target: inout ScrollTarget, context: TargetContext)

    /// The context in which a scroll target behavior updates its target.
    typealias TargetContext = ScrollTargetBehaviorContext
}

// MARK: - PagingScrollTargetBehavior

/// The scroll behavior that aligns scroll targets to container-sized geometry.
@available(OpenSwiftUI_v5_0, *)
public struct PagingScrollTargetBehavior: ScrollTargetBehavior, Sendable {
    public init() {}

    public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        if context.axes.contains(.horizontal), context.containerSize.width.isFinite, context.containerSize.width > 0 {
            target.rect.origin.x = Self.snappedCoordinate(
                proposed: target.rect.origin.x,
                original: context.originalTarget.rect.origin.x,
                velocity: context.velocity.dx,
                pageLength: context.containerSize.width
            )
        }
        if context.axes.contains(.vertical), context.containerSize.height.isFinite, context.containerSize.height > 0 {
            target.rect.origin.y = Self.snappedCoordinate(
                proposed: target.rect.origin.y,
                original: context.originalTarget.rect.origin.y,
                velocity: context.velocity.dy,
                pageLength: context.containerSize.height
            )
        }
    }

    private static func snappedCoordinate(
        proposed: CGFloat,
        original: CGFloat,
        velocity: CGFloat,
        pageLength: CGFloat
    ) -> CGFloat {
        guard proposed.isFinite else { return proposed }
        let scaledProposed = proposed / pageLength
        guard scaledProposed.isFinite else { return proposed }
        var targetPage = max(0, scaledProposed.rounded())
        if original.isFinite, velocity.isFinite {
            let scaledOriginal = original / pageLength
            if scaledOriginal.isFinite {
                let currentPage = max(0, scaledOriginal.rounded())
                if targetPage == currentPage {
                    // GUESS: a velocity above 0.25 either way goes on to the next page.
                    if velocity > 0.25 {
                        targetPage = currentPage + 1
                    } else if velocity < -0.25 {
                        targetPage = max(0, currentPage - 1)
                    }
                }
            }
        }
        let snapped = targetPage * pageLength
        return snapped.isFinite ? snapped : proposed
    }
}

@available(OpenSwiftUI_v5_0, *)
extension ScrollTargetBehavior where Self == PagingScrollTargetBehavior {
    /// The scroll behavior that aligns scroll targets to container-sized geometry.
    public static var paging: PagingScrollTargetBehavior {
        PagingScrollTargetBehavior()
    }
}

// MARK: - ViewAlignedScrollTargetBehavior

/// The scroll behavior that aligns scroll targets to view-based geometry.
@available(OpenSwiftUI_v5_0, *)
public struct ViewAlignedScrollTargetBehavior: ScrollTargetBehavior, Sendable {
    /// A type that defines the amount of views that can be scrolled at a time.
    @available(OpenSwiftUI_v5_0, *)
    public struct LimitBehavior: Hashable, Sendable {
        package enum Kind: Hashable, Sendable {
            case automatic
            case always
            case alwaysByOne
            case alwaysByFew
            case never
        }

        package let kind: Kind

        package init(kind: Kind) {
            self.kind = kind
        }

        public static var automatic: LimitBehavior { Self(kind: .automatic) }
        public static var always: LimitBehavior { Self(kind: .always) }
        @available(OpenSwiftUI_v6_0, *)
        public static var alwaysByOne: LimitBehavior { Self(kind: .alwaysByOne) }
        @available(OpenSwiftUI_v6_0, *)
        public static var alwaysByFew: LimitBehavior { Self(kind: .alwaysByFew) }
        public static var never: LimitBehavior { Self(kind: .never) }
    }

    package let limitBehavior: LimitBehavior

    public init(limitBehavior: LimitBehavior = .automatic) {
        self.limitBehavior = limitBehavior
    }

    public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        if context.axes.contains(.horizontal), target.rect.origin.x.isFinite, target.rect.origin.x < 0 {
            target.rect.origin.x = 0
        }
        if context.axes.contains(.vertical), target.rect.origin.y.isFinite, target.rect.origin.y < 0 {
            target.rect.origin.y = 0
        }
    }
}

@available(OpenSwiftUI_v5_0, *)
extension ScrollTargetBehavior where Self == ViewAlignedScrollTargetBehavior {
    /// The scroll behavior that aligns scroll targets to view-based geometry.
    public static var viewAligned: ViewAlignedScrollTargetBehavior {
        ViewAlignedScrollTargetBehavior()
    }

    /// The scroll behavior that aligns scroll targets to view-based geometry
    /// with a specific limit behavior.
    public static func viewAligned(
        limitBehavior: ViewAlignedScrollTargetBehavior.LimitBehavior
    ) -> ViewAlignedScrollTargetBehavior {
        ViewAlignedScrollTargetBehavior(limitBehavior: limitBehavior)
    }
}

// MARK: - Environment & View Modifiers

@available(OpenSwiftUI_v5_0, *)
private struct ScrollTargetBehaviorKey: EnvironmentKey {
    static var defaultValue: (any ScrollTargetBehavior)? { nil }
}

private struct ScrollTargetLayoutEnabledKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    @available(OpenSwiftUI_v5_0, *)
    package var scrollTargetBehavior: (any ScrollTargetBehavior)? {
        get { self[ScrollTargetBehaviorKey.self] }
        set { self[ScrollTargetBehaviorKey.self] = newValue }
    }

    package var isScrollTargetLayoutEnabled: Bool {
        get { self[ScrollTargetLayoutEnabledKey.self] }
        set { self[ScrollTargetLayoutEnabledKey.self] = newValue }
    }
}

extension View {
    // GUESS: nothing calls the behavior when a view scrolls.
    /// Sets the scroll behavior of views scrollable in the provided axes.
    @available(OpenSwiftUI_v5_0, *)
    nonisolated public func scrollTargetBehavior(_ behavior: some ScrollTargetBehavior) -> some View {
        environment(\.scrollTargetBehavior, behavior)
    }

    /// Configures the outermost layout as a scroll target layout.
    @available(OpenSwiftUI_v5_0, *)
    nonisolated public func scrollTargetLayout(isEnabled: Bool = true) -> some View {
        environment(\.isScrollTargetLayoutEnabled, isEnabled)
    }
}
