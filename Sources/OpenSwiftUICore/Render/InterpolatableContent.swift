//
//  InterpolatableContent.swift
//  OpenSwiftUICore
//
//  Audited for 6.5.4
//  Status: Blocked by DisplayList.InterpolatorGroup
//  ID: 7377A3587909D054D379011E12826F37 (SwiftUICore)

package import OpenAttributeGraphShims
import OpenCoreGraphicsShims

// MARK: - InterpolatableContent

package protocol InterpolatableContent {
    static var defaultTransition: ContentTransition { get }

    func requiresTransition(to other: Self) -> Bool

    var appliesTransitionsForSizeChanges: Bool { get }

    var addsDrawingGroup: Bool { get }

    func modifyTransition(state: inout ContentTransition.State, to other: Self)

    func defaultAnimation(to other: Self) -> Animation?
}

extension InterpolatableContent where Self: Equatable {
    package func requiresTransition(to other: Self) -> Bool {
        self != other
    }

    package var appliesTransitionsForSizeChanges: Bool {
        false
    }

    package var addsDrawingGroup: Bool {
        false
    }
}

extension InterpolatableContent {
    package static var defaultTransition: ContentTransition {
        .identity
    }

    package func modifyTransition(state: inout ContentTransition.State, to other: Self) {
        _openSwiftUIEmptyStub()
    }

    package func defaultAnimation(to other: Self) -> Animation? {
        nil
    }
}

// MARK: - _ViewOutputs + applyInterpolatorGroup

extension _ViewOutputs {
    package mutating func applyInterpolatorGroup<T>(
        _ group: DisplayList.InterpolatorGroup,
        content: Attribute<T>,
        inputs: _ViewInputs,
        animatesSize: Bool,
        defersRender: Bool
    ) where T: InterpolatableContent {
        guard let list = preferences.displayList else {
            return
        }
        let interpolatedDisplayList = Attribute(
            InterpolatedDisplayList(
                group: group,
                content: content,
                position: inputs.position,
                animatedPosition: inputs.animatedPosition(),
                containerPosition: inputs.containerPosition,
                size: inputs.size.cgSize,
                phase: inputs.viewPhase,
                time: inputs.time,
                transaction: inputs.transaction,
                environment: inputs.environment,
                pixelLength: inputs.pixelLength,
                list: .init(list),
                animatesSize: animatesSize,
                defersRender: defersRender,
                supportsVFD: inputs.supportsVFD,
                lastContent: nil,
                lastSize: .zero,
                resetSeed: .zero,
                contentVersion: .init()
            )
        )
        interpolatedDisplayList.flags = .transactional
        displayList = interpolatedDisplayList
    }
}

// MARK: - InterpolatedDisplayList [WIP]

private struct InterpolatedDisplayList<Content>: StatefulRule, AsyncAttribute, ObservedAttribute where Content: InterpolatableContent {
    let group: DisplayList.InterpolatorGroup
    @Attribute var content: Content
    @Attribute var position: CGPoint
    @Attribute var animatedPosition: CGPoint
    @Attribute var containerPosition: CGPoint
    @Attribute var size: CGSize
    @Attribute var phase: _GraphInputs.Phase
    @Attribute var time: Time
    @Attribute var transaction: Transaction
    @Attribute var environment: EnvironmentValues
    @Attribute var pixelLength: CGFloat
    @OptionalAttribute var list: DisplayList?
    let animatesSize: Bool
    let defersRender: Bool
    let supportsVFD: Bool
    var lastContent: Content?
    var lastSize: CGSize
    var resetSeed: UInt32
    var contentVersion: DisplayList.Version
    private var lastItems: [DisplayList.Item] = []
    private var lastOrigin: CGPoint = .zero
    private var fades: [(state: AnimatorState<Double>, fade: ContentFade)] = []

    init(
        group: DisplayList.InterpolatorGroup,
        content: Attribute<Content>,
        position: Attribute<CGPoint>,
        animatedPosition: Attribute<CGPoint>,
        containerPosition: Attribute<CGPoint>,
        size: Attribute<CGSize>,
        phase: Attribute<_GraphInputs.Phase>,
        time: Attribute<Time>,
        transaction: Attribute<Transaction>,
        environment: Attribute<EnvironmentValues>,
        pixelLength: Attribute<CGFloat>,
        list: OptionalAttribute<DisplayList>,
        animatesSize: Bool,
        defersRender: Bool,
        supportsVFD: Bool,
        lastContent: Content?,
        lastSize: CGSize,
        resetSeed: UInt32,
        contentVersion: DisplayList.Version
    ) {
        self.group = group
        self._content = content
        self._position = position
        self._animatedPosition = animatedPosition
        self._containerPosition = containerPosition
        self._size = size
        self._phase = phase
        self._time = time
        self._transaction = transaction
        self._environment = environment
        self._pixelLength = pixelLength
        self._list = list
        self.animatesSize = animatesSize
        self.defersRender = defersRender
        self.supportsVFD = supportsVFD
        self.lastContent = lastContent
        self.lastSize = lastSize
        self.resetSeed = resetSeed
        self.contentVersion = contentVersion
    }

    typealias Value = DisplayList

    mutating func updateValue() {
        if resetSeed != phase.resetSeed {
            resetSeed = phase.resetSeed
            lastContent = nil
            contentVersion = .init()
            group.reset()
            removeFades()
        }
        let (content, contentChanged) = $content.changedValue()
        let size = size
        let origin = CGPoint(position - containerPosition)
        if let lastContent, contentChanged || lastSize != size {
            // Without an animation nothing needs to be compared.
            let animation = Graph.withoutUpdate { contentAnimation }
            if animation != nil || !fades.isEmpty,
               (contentChanged && lastContent.requiresTransition(to: content))
               || (lastContent.appliesTransitionsForSizeChanges && lastSize != size) {
                contentVersion = .init(forUpdate: ())
                if let animation {
                    addFade(animation: animation)
                } else {
                    removeFades()
                }
            }
        }
        lastContent = content
        lastSize = size
        var list = list ?? .init()
        if animatesSize {
            // FIXME: this drops the origin of the shape of an image.
            list.transform { $0.frame.origin = origin }
        }
        lastItems = list.items
        lastOrigin = origin
        if !fades.isEmpty {
            updateFades()
            list = DisplayList(ContentFade.items(fades.map(\.fade), current: lastItems, origin: origin, version: .init(forUpdate: ())))
        }
        value = list
    }

    private var contentAnimation: Animation? {
        let transaction = transaction
        guard let animation = transaction.effectiveAnimation, !transaction.disablesContentTransitions,
              environment.contentTransition.fades(default: Content.defaultTransition)
        else {
            return nil
        }
        return animation
    }

    private mutating func addFade(animation: Animation) {
        let (time, transaction) = Graph.withoutUpdate { (self.time, self.transaction) }
        let animator = AnimatorState(animation: animation, interval: 1.0, at: time, in: transaction)
        animator.addListeners(transaction: transaction)
        fades.append((animator, ContentFade(items: lastItems, origin: lastOrigin)))
        removeFades(max(fades.count - ContentFade.limit, 0))
    }

    private mutating func updateFades() {
        let time = time
        var finished = 0
        for index in fades.indices {
            var progress = 1.0
            if fades[index].state.update(&progress, at: time, environment: $environment) {
                finished = index + 1
            } else {
                fades[index].state.nextUpdate()
            }
            fades[index].fade.progress = progress
        }
        // Nothing of what came before a finished change is visible.
        removeFades(finished)
    }

    private mutating func removeFades(_ count: Int? = nil) {
        let count = count ?? fades.count
        fades[..<count].forEach { $0.state.removeListeners() }
        fades.removeFirst(count)
    }

    mutating func destroy() {
        removeFades()
    }
}

// MARK: - ContentFade

/// Items that a change of the content replaced, and how far the animation of that change is.
///
/// Every transition that is not immediate is drawn as a cross-fade for now: it is what ``ContentTransition/opacity`` asks for and
/// the documented fallback of ``ContentTransition/interpolate``. ``ContentTransition/numericText(countsDown:)`` does not move the
/// digits yet.
struct ContentFade {
    /// How many replaced contents are drawn at most. A text that changes in every frame of its animation, like a counter, would
    /// otherwise be drawn once for each frame that the animation lasts. When the oldest one goes, the next takes over its share. With 6,
    /// that is hardly visible for changes 0.1 seconds apart, each with an animation of one second.
    static let limit = 6

    private var items: [DisplayList.Item]
    private let origin: CGPoint
    var progress: Double = .zero

    init(items: [DisplayList.Item], origin: CGPoint) {
        self.items = items
        self.origin = origin
        // They are shown together with the items that replace them, and a display list must not contain an identity twice.
        for index in items.indices {
            self.items[index].renewIdentity()
        }
    }

    /// The replaced items, oldest first, and the current ones. Their shares add up to 1, also when a change interrupts another.
    static func items(
        _ fades: [ContentFade],
        current: [DisplayList.Item],
        origin: CGPoint,
        version: DisplayList.Version
    ) -> [DisplayList.Item] {
        var result: [DisplayList.Item] = []
        var content = current
        var offset = CGSize.zero
        var remaining = 1.0
        for fade in fades.reversed() {
            let progress = fade.progress.clamp(min: 0, max: 1)
            result = content.faded(share: remaining * progress, offset: offset, version: version) + result
            remaining *= 1 - progress
            content = fade.items
            offset = origin - fade.origin
        }
        return content.faded(share: remaining, offset: offset, version: version) + result
    }
}

extension [DisplayList.Item] {
    /// Two half transparent layers do not make an opaque one, so with the plain shares what both contents have in common would lose
    /// a quarter of its ink on the way. More opacity in the middle leaves 6 percent. Layers that add up would need no such thing.
    fileprivate func faded(share: Double, offset: CGSize, version: DisplayList.Version) -> [DisplayList.Item] {
        guard share > 0 else {
            return []
        }
        let opacity = Float(share * (2 - share))
        return map {
            var content = $0
            content.frame.origin = .zero
            content.identity = .none
            return .init(
                .effect(.opacity(opacity), DisplayList(content)),
                frame: $0.frame.offset(by: offset),
                identity: $0.identity,
                version: version
            )
        }
    }
}

extension DisplayList.Item {
    fileprivate mutating func renewIdentity() {
        if identity != .none {
            identity = .init()
        }
        if case let .effect(effect, list) = value {
            var list = list
            list.transform { $0.renewIdentity() }
            value = .effect(effect, list)
        }
    }
}

extension ContentTransition {
    fileprivate func fades(default defaultTransition: ContentTransition) -> Bool {
        guard case let .named(transition) = (self == .default ? defaultTransition : self).storage else {
            return false
        }
        return transition.name != .default && transition.name != .identity
    }
}
