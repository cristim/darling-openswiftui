// Copyright (C) 2026 Lubos Dolezel

@_spi(Private)
public import OpenSwiftUICore

// MARK: - ScrollAnchorRole

/// A role that identifies which scroll-view layout behavior a default scroll anchor applies to.
@available(OpenSwiftUI_v6_0, *)
public struct ScrollAnchorRole: Equatable, Hashable, Sendable {
    package enum Kind: Hashable, Sendable {
        case initialOffset
        case sizeChanges
        case alignment
    }

    package let kind: Kind

    private init(kind: Kind) {
        self.kind = kind
    }

    /// Controls the initial scroll offset when the scroll view first appears.
    public static var initialOffset: ScrollAnchorRole {
        ScrollAnchorRole(kind: .initialOffset)
    }

    /// Controls how the scroll view adjusts its offset when content or container size changes.
    public static var sizeChanges: ScrollAnchorRole {
        ScrollAnchorRole(kind: .sizeChanges)
    }

    /// Controls how the scroll view aligns content that is smaller than its container.
    public static var alignment: ScrollAnchorRole {
        ScrollAnchorRole(kind: .alignment)
    }
}

@available(OpenSwiftUI_v6_0, *)
private struct ScrollAnchorsByRoleKey: EnvironmentKey {
    static var defaultValue: [ScrollAnchorRole: UnitPoint] { [:] }
}

@available(OpenSwiftUI_v6_0, *)
extension EnvironmentValues {
    package var scrollAnchorsByRole: [ScrollAnchorRole: UnitPoint] {
        get { self[ScrollAnchorsByRoleKey.self] }
        set { self[ScrollAnchorsByRoleKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v6_0, *)
extension View {
    /// Sets the default scroll anchor for a specific scroll layout role.
    nonisolated public func defaultScrollAnchor(
        _ anchor: UnitPoint?,
        for role: ScrollAnchorRole
    ) -> some View {
        transformEnvironment(\.scrollAnchorsByRole) { anchors in
            anchors[role] = anchor
        }
    }
}

// MARK: - View.scrollPosition(id:anchor:)

@available(OpenSwiftUI_v5_0, *)
package struct ScrollPositionIDEntry {
    package let getID: () -> AnyHashable?
    package let setID: (AnyHashable?) -> Void
    package let anchor: UnitPoint?

    package init<ID: Hashable>(id: Binding<ID?>, anchor: UnitPoint?) {
        self.getID = { id.wrappedValue.map(AnyHashable.init) }
        self.setID = { newValue in
            if let newValue {
                if let typed = newValue.base as? ID {
                    id.wrappedValue = typed
                }
            } else {
                id.wrappedValue = nil
            }
        }
        self.anchor = anchor
    }
}

@available(OpenSwiftUI_v5_0, *)
package struct ScrollPositionIDPreferenceKey: HostPreferenceKey {
    package typealias Value = ScrollPositionIDEntry?

    package static func reduce(
        value: inout ScrollPositionIDEntry?,
        nextValue: () -> ScrollPositionIDEntry?
    ) {
        if let next = nextValue() {
            value = next
        }
    }
}

@available(OpenSwiftUI_v5_0, *)
extension View {
    // GUESS: the binding is only stored: it does not scroll the view and is not updated by scrolling.
    /// Associates a binding to the identifier of the currently scrolled view inside a scroll view.
    nonisolated public func scrollPosition<ID>(
        id: Binding<ID?>,
        anchor: UnitPoint? = nil
    ) -> some View where ID: Hashable {
        transformPreference(ScrollPositionIDPreferenceKey.self) { value in
            value = ScrollPositionIDEntry(id: id, anchor: anchor)
        }
    }
}
