// Copyright (C) 2026 Darling contributors

public import OpenSwiftUICore

@available(OpenSwiftUI_v4_0, *)
private enum NavigationStackPathStorage<Data>: DynamicProperty {
    case internalPath
    case boundNavigationPath(Binding<NavigationPath>)
    case boundCollection(
        Binding<Data>,
        top: (Data) -> AnyHashable?,
        append: (inout Data, AnyHashable) -> Bool,
        popLast: (inout Data) -> Bool,
        count: (Data) -> Int
    )
}

@available(OpenSwiftUI_v4_0, *)
private struct PushedViewEntry {
    let id: Int
    let basePathCount: Int
    let view: AnyView
}

@available(OpenSwiftUI_v4_0, *)
private struct DestinationIdentity: Hashable {
    let pathDepth: Int
    let pushedViewID: Int?
    let pathValue: AnyHashable?
}

/// A view that displays a root view and enables you to present additional views over the root view.
@available(OpenSwiftUI_v4_0, *)
public nonisolated struct NavigationStack<Data, Root>: View where Root: View {
    private var pathStorage: NavigationStackPathStorage<Data>
    private let root: Root

    @State private var ownedPath = NavigationPath()
    @State private var pushedViews: [PushedViewEntry] = []
    @State private var nextPushID = 0
    @State private var rootRegistrations: [NavigationDestinationRegistration] = []
    @State private var layerRegistrations: [Int: [NavigationDestinationRegistration]] = [:]

    /// Creates a navigation stack that manages its own navigation state.
    public init(@ViewBuilder root: () -> Root) where Data == NavigationPath {
        self.pathStorage = .internalPath
        self.root = root()
    }

    /// Creates a navigation stack with heterogeneous navigation state that you can control.
    public init(
        path: Binding<NavigationPath>,
        @ViewBuilder root: () -> Root
    ) where Data == NavigationPath {
        self.pathStorage = .boundNavigationPath(path)
        self.root = root()
    }

    /// Creates a navigation stack with homogeneous navigation state that you can control.
    public init(
        path: Binding<Data>,
        @ViewBuilder root: () -> Root
    ) where Data: MutableCollection, Data: RandomAccessCollection, Data: RangeReplaceableCollection, Data.Element: Hashable {
        self.pathStorage = .boundCollection(
            path,
            top: { $0.last.map(AnyHashable.init) },
            append: { collection, value in
                guard let typed = value.base as? Data.Element else { return false }
                collection.append(typed)
                return true
            },
            popLast: { collection in
                guard !collection.isEmpty else { return false }
                collection.removeLast()
                return true
            },
            count: { $0.count }
        )
        self.root = root()
    }

    @MainActor
    var pathDepth: Int {
        switch pathStorage {
        case .internalPath:
            return ownedPath.count
        case let .boundNavigationPath(binding):
            return binding.wrappedValue.count
        case let .boundCollection(binding, _, _, _, count):
            return count(binding.wrappedValue)
        }
    }

    @MainActor
    var activePushedCount: Int {
        let depth = pathDepth
        return pushedViews.filter { $0.basePathCount <= depth }.count
    }

    @MainActor
    var currentDepth: Int {
        pathDepth + activePushedCount
    }

    @MainActor
    var topPathValue: AnyHashable? {
        switch pathStorage {
        case .internalPath:
            return ownedPath.lastElement
        case let .boundNavigationPath(binding):
            return binding.wrappedValue.lastElement
        case let .boundCollection(binding, top, _, _, _):
            return top(binding.wrappedValue)
        }
    }

    @MainActor
    private var topPushedViewEntry: PushedViewEntry? {
        let depth = pathDepth
        return pushedViews.last { $0.basePathCount == depth }
    }

    @MainActor
    func handleActivation(_ request: NavigationLinkRequest) {
        let depth = pathDepth
        // Prune any view entries and layer registrations orphaned by an external pop on the bound path.
        pushedViews.removeAll { $0.basePathCount > depth }
        let liveDepth = currentDepth
        layerRegistrations = layerRegistrations.filter { $0.key <= liveDepth }
        switch request {
        case let .view(view):
            nextPushID += 1
            pushedViews.append(PushedViewEntry(id: nextPushID, basePathCount: depth, view: view))
        case let .value(value):
            guard let value else { return }
            switch pathStorage {
            case .internalPath:
                ownedPath.appendAnyHashable(value)
            case let .boundNavigationPath(binding):
                binding.wrappedValue.appendAnyHashable(value)
            case let .boundCollection(binding, _, append, _, _):
                _ = append(&binding.wrappedValue, value)
            }
        }
    }

    @MainActor
    @discardableResult
    func pop() -> Bool {
        let depth = pathDepth
        pushedViews.removeAll { $0.basePathCount > depth }
        let layerBeforePop = currentDepth
        if let index = pushedViews.lastIndex(where: { $0.basePathCount == depth }) {
            pushedViews.remove(at: index)
            layerRegistrations = layerRegistrations.filter { $0.key < layerBeforePop }
            return true
        }
        let popped: Bool
        switch pathStorage {
        case .internalPath:
            guard !ownedPath.isEmpty else { return false }
            ownedPath.removeLast()
            popped = true
        case let .boundNavigationPath(binding):
            guard !binding.wrappedValue.isEmpty else { return false }
            binding.wrappedValue.removeLast()
            popped = true
        case let .boundCollection(binding, _, _, popLast, _):
            popped = popLast(&binding.wrappedValue)
        }
        if popped {
            layerRegistrations = layerRegistrations.filter { $0.key < layerBeforePop }
        }
        return popped
    }

    @MainActor
    func resolveTopDestination(from registrations: [NavigationDestinationRegistration]) -> AnyView? {
        if let pushed = topPushedViewEntry {
            return pushed.view
        }
        guard let value = topPathValue else { return nil }
        for registration in registrations {
            if let view = registration.makeView(value) {
                return view
            }
        }
        return nil
    }

    @MainActor
    @preconcurrency
    public var body: some View {
        let depth = pathDepth
        let pushedEntry = topPushedViewEntry
        let topValue = topPathValue
        let layer = currentDepth
        let ancestorRegistrations: [NavigationDestinationRegistration] =
            layer > 1
            ? (1 ..< layer).reversed().flatMap { layerRegistrations[$0] ?? [] } + rootRegistrations
            : rootRegistrations
        let activeDestination = resolveTopDestination(from: ancestorRegistrations)
        let identity = DestinationIdentity(
            pathDepth: depth,
            pushedViewID: pushedEntry?.id,
            pathValue: pushedEntry == nil ? topValue : nil
        )
        ZStack {
            root
                .environment(\.navigationLinkActivation) { request in
                    MainActor.assumeIsolated {
                        handleActivation(request)
                    }
                }
                .onPreferenceChange(NavigationDestinationsKey.self) { registrations in
                    rootRegistrations = registrations
                }
            if let activeDestination {
                activeDestination
                    .id(identity)
                    .environment(\.navigationLinkActivation) { request in
                        MainActor.assumeIsolated {
                            handleActivation(request)
                        }
                    }
                    .onPreferenceChange(NavigationDestinationsKey.self) { registrations in
                        layerRegistrations[layer] = registrations
                    }
            }
        }
    }
}

@available(*, unavailable)
extension NavigationStack: Sendable {}
