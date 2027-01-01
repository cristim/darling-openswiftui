// Copyright (C) 2026 Darling contributors

import Foundation
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

#if os(macOS)
import AppKit
#endif

@MainActor
@Suite(.serialized, .tags(.aigc))
struct NavigationStackTests {
    private struct CodableRoute: Codable, Hashable {
        let id: Int
        let slug: String
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func boundNavigationPathPushPopCodableAndDestinationResolution() throws {
        var path = NavigationPath()
        let binding = Binding(get: { path }, set: { path = $0 })
        let stack = NavigationStack(path: binding) {
            Text("Root")
        }

        #expect(stack.pathDepth == 0)
        #expect(stack.topPathValue == nil)

        let route = CodableRoute(id: 7, slug: "home")
        stack.handleActivation(.value(AnyHashable(route)))
        #expect(path.count == 1)
        #expect(stack.topPathValue == AnyHashable(route))

        // appendAnyHashable preserves Codable representation for Codable values.
        let codable = try #require(path.codable)
        let encoded = try JSONEncoder().encode(codable)
        let decoded = try JSONDecoder().decode(NavigationPath.CodableRepresentation.self, from: encoded)
        let restored = NavigationPath(decoded)
        #expect(restored == path)

        let registration = NavigationDestinationRegistration(dataType: ObjectIdentifier(CodableRoute.self)) { value in
            (value.base as? CodableRoute).map { AnyView(Text(verbatim: $0.slug)) }
        }
        #expect(stack.resolveTopDestination(from: [registration]) != nil)

        #expect(stack.pop())
        #expect(path.isEmpty)
        #expect(!stack.pop())
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func boundTypedCollectionFiltersMismatchedTypesAndPops() {
        var path: [Int] = [10]
        let binding = Binding(get: { path }, set: { path = $0 })
        let stack = NavigationStack(path: binding) {
            Text("Root")
        }

        #expect(stack.pathDepth == 1)
        #expect(stack.topPathValue == AnyHashable(10))

        stack.handleActivation(.value(AnyHashable(20)))
        #expect(path == [10, 20])
        #expect(stack.topPathValue == AnyHashable(20))

        stack.handleActivation(.value(AnyHashable("wrong-type")))
        #expect(path == [10, 20])

        stack.handleActivation(.value(nil))
        #expect(path == [10, 20])

        #expect(stack.pop())
        #expect(path == [10])
        #expect(stack.pop())
        #expect(path.isEmpty)
        #expect(!stack.pop())
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func defaultRootInitializerConstructsNavigationPathStack() {
        let stack = NavigationStack {
            Text("Home")
        }
        let _: NavigationStack<NavigationPath, Text> = stack
        let _: any View = stack
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func navigationDestinationItemAndIsPresentedModifiersCompose() throws {
        var presented = false
        let boolBinding = Binding(get: { presented }, set: { presented = $0 })
        let boolView = Text("Root").navigationDestination(isPresented: boolBinding) {
            Text("Detail")
        }
        let boolMod = try #require(
            boolView as? ModifiedContent<Text, NavigationBooleanDestinationModifier<Text>>
        )
        #expect(!boolMod.modifier.isPresented.wrappedValue)

        var selected: String? = "item-a"
        let itemBinding = Binding(get: { selected }, set: { selected = $0 })
        let itemView = Text("Root").navigationDestination(item: itemBinding) { value in
            Text(verbatim: value)
        }
        let itemMod = try #require(
            itemView as? ModifiedContent<Text, NavigationItemDestinationModifier<String, Text>>
        )
        #expect(itemMod.modifier.item.wrappedValue == "item-a")
        #expect(itemMod.modifier.destination("item-b") == Text(verbatim: "item-b"))
    }

    #if os(macOS)
    @Test
    @available(OpenSwiftUI_v4_0, *)
    func hostedStackResolvesChainedDestinationsAndTracksBindingUpdates() {
        _ = NSApplication.shared
        var resolvedInts: [Int] = []
        var resolvedStrings: [String] = []
        var path = NavigationPath([42])
        let binding = Binding(get: { path }, set: { path = $0 })

        func makeRoot() -> some View {
            NavigationStack(path: binding) {
                Text("Root")
                    .navigationDestination(for: Int.self) { value in
                        let _ = resolvedInts.append(value)
                        Text(verbatim: "Int-\(value)")
                    }
                    .navigationDestination(for: String.self) { value in
                        let _ = resolvedStrings.append(value)
                        Text(verbatim: "Str-\(value)")
                    }
            }
        }

        let host = NSHostingView(rootView: makeRoot())
        host.frame = CGRect(x: 0, y: 0, width: 320, height: 120)
        host.layoutSubtreeIfNeeded()
        // Flush async onPreferenceChange update so pre-populated path resolves.
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        host.layoutSubtreeIfNeeded()
        #expect(resolvedInts.contains(42))

        // Pushing a second type resolves via the chained String destination.
        path.append("hello")
        host.rootView = makeRoot()
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        host.layoutSubtreeIfNeeded()
        #expect(resolvedStrings.contains("hello"))
        withExtendedLifetime(host) {}
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func hostedInternalStackHandlesLinkActivationAndMixedViewValueStack() throws {
        _ = NSApplication.shared
        var capturedActivation: ((NavigationLinkRequest) -> Void)?
        var resolvedValues: [Int] = []
        var renderedPushedView = false

        struct ActivationCapture: View {
            @Environment(\.navigationLinkActivation) var activation
            let onCapture: (((NavigationLinkRequest) -> Void)?) -> Void
            var body: some View {
                onCapture(activation)
                return Text("Capture")
            }
        }

        struct PushedViewMarker: View {
            let onRender: () -> Void
            var body: some View {
                onRender()
                return Text("Pushed")
            }
        }

        let stack = NavigationStack {
            ActivationCapture { capturedActivation = $0 }
                .navigationDestination(for: Int.self) { value in
                    let _ = resolvedValues.append(value)
                    Text(verbatim: "Value-\(value)")
                }
        }

        let host = NSHostingView(rootView: stack)
        host.frame = CGRect(x: 0, y: 0, width: 320, height: 120)
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        host.layoutSubtreeIfNeeded()

        let activate = try #require(capturedActivation)
        // Push a direct .view destination at pathDepth == 0.
        activate(.view(AnyView(PushedViewMarker { renderedPushedView = true })))
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        host.layoutSubtreeIfNeeded()
        #expect(renderedPushedView)

        // Pushing a .value on top of the .view advances pathDepth to 1 and resolves Int destination.
        activate(.value(AnyHashable(99)))
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        host.layoutSubtreeIfNeeded()
        #expect(resolvedValues.contains(99))
        withExtendedLifetime(host) {}
    }

    @Test
    @available(OpenSwiftUI_v4_0, *)
    func hostedStackPreservesDepth2NestedDestinationAcrossPreferenceUpdates() {
        _ = NSApplication.shared
        var resolvedNested: [String] = []
        var path = NavigationPath([1])
        let binding = Binding(get: { path }, set: { path = $0 })

        func makeRoot() -> some View {
            NavigationStack(path: binding) {
                Text("Root")
                    .navigationDestination(for: Int.self) { value in
                        Text(verbatim: "Depth1-\(value)")
                            .navigationDestination(for: String.self) { nested in
                                let _ = resolvedNested.append(nested)
                                Text(verbatim: "Depth2-\(nested)")
                            }
                    }
            }
        }

        let host = NSHostingView(rootView: makeRoot())
        host.frame = CGRect(x: 0, y: 0, width: 320, height: 120)
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        host.layoutSubtreeIfNeeded()

        // Push a depth-2 String whose destination was registered by the depth-1 Int view.
        path.append("leaf")
        host.rootView = makeRoot()
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        host.layoutSubtreeIfNeeded()
        // Run an extra pass to confirm depth-2's empty preference does not erase depth-1's registration.
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        host.layoutSubtreeIfNeeded()
        #expect(resolvedNested.contains("leaf"))
        withExtendedLifetime(host) {}
    }
    #endif
}
