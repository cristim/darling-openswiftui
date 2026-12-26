//
//  StandardObservationTests.swift
//  OpenSwiftUICoreTests

#if OPENSWIFTUI_DARLING_OBSERVATION
import Observation
import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import Testing

@Suite("StandardObservation Tests", .disabled(if: attributeGraphVendor == .oag))
struct StandardObservationTests {
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    @Observation.Observable
    final class Model {
        var value: Int = 0
    }

    @MainActor
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    @Test("_withObservation tracks standard Observation property access on GraphHost")
    func withObservationTracksStandardObservable() {
        let model = Model()
        let host = GraphHost(data: .init())
        host.rootSubgraph.apply {
            let attribute = Attribute(value: 0)
            let result = _withObservation(attribute: attribute) {
                model.value + 1
            }
            #expect(result == 1)
            #expect(!host.hasPendingTransactions)
        }
        model.value = 2
        #expect(host.hasPendingTransactions)
    }

    @MainActor
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    @Test("replacing properties slot preserves body slot and cancels previous property tracking")
    func propertiesSlotPreservesBodyAndReplacesOldProperties() {
        let bodyModel = Model()
        let oldPropertyModel = Model()
        let newPropertyModel = Model()
        let host = GraphHost(data: .init())
        host.rootSubgraph.apply {
            let attribute = Attribute(value: 0)
            _ = _withObservation(attribute: attribute, standardSlot: .body) {
                bodyModel.value
            }
            _ = _withObservation(attribute: attribute, standardSlot: .properties) {
                oldPropertyModel.value
            }
            _ = _withObservation(attribute: attribute, standardSlot: .properties) {
                newPropertyModel.value
            }
            #expect(!host.hasPendingTransactions)
        }
        oldPropertyModel.value = 1
        #expect(!host.hasPendingTransactions)
        bodyModel.value = 1
        #expect(host.hasPendingTransactions)
    }

    @MainActor
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    @Test("clearing body slot unsubscribes body while keeping properties slot alive")
    func clearBodyPreservesProperties() {
        let propModel = Model()
        let bodyModel = Model()
        let host = GraphHost(data: .init())
        host.rootSubgraph.apply {
            let attribute = Attribute(value: 0)
            _ = _withObservation(attribute: attribute, standardSlot: .properties) {
                propModel.value
            }
            _ = _withObservation(attribute: attribute, standardSlot: .body) {
                bodyModel.value
            }
            _withObservation(attribute: attribute, standardSlot: .body) {}
            #expect(!host.hasPendingTransactions)
        }
        bodyModel.value = 1
        #expect(!host.hasPendingTransactions)
        propModel.value = 1
        #expect(host.hasPendingTransactions)
    }

    @MainActor
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    @Test("all slot with empty accesses clears both slots")
    func clearAllClearsBothSlots() {
        let propModel = Model()
        let bodyModel = Model()
        let host = GraphHost(data: .init())
        host.rootSubgraph.apply {
            let attribute = Attribute(value: 0)
            _ = _withObservation(attribute: attribute, standardSlot: .properties) {
                propModel.value
            }
            _ = _withObservation(attribute: attribute, standardSlot: .body) {
                bodyModel.value
            }
            _withObservation(attribute: attribute, standardSlot: .all) {}
            #expect(!host.hasPendingTransactions)
        }
        propModel.value = 1
        bodyModel.value = 1
        #expect(!host.hasPendingTransactions)
    }

    @MainActor
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    @Test("an attribute of an invalidated subgraph loses its tracking and gets no new tracking")
    func invalidatedSubgraphDropsTracking() {
        let oldModel = Model()
        let newModel = Model()
        let host = GraphHost(data: .init())
        let subgraph = Subgraph(graph: host.graph)
        host.rootSubgraph.addChild(subgraph)
        let attribute = subgraph.apply { Attribute(value: 0) }
        host.rootSubgraph.apply {
            _ = _withObservation(attribute: attribute) {
                oldModel.value
            }
        }
        subgraph.invalidate()
        host.rootSubgraph.apply {
            _ = _withObservation(attribute: attribute) {
                newModel.value
            }
        }
        oldModel.value = 1
        newModel.value = 1
        #expect(!host.hasPendingTransactions)
    }

    @MainActor
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    @Test("reinstalling collected properties after a body change keeps tracking")
    func reinstallingCollectedPropertiesAfterBodyChangeKeepsTracking() {
        let makeModel = Model()
        let updateModel = Model()
        let host = GraphHost(data: .init())
        var makeAccesses: StandardObservationAccessList?
        let attribute = host.rootSubgraph.apply {
            Attribute(value: 0)
        }
        host.rootSubgraph.apply {
            let (_, collected) = _withObservationCollectingStandard(attribute: attribute) {
                makeModel.value
            }
            makeAccesses = collected
            _ = _withObservation(attribute: attribute, standardSlot: .body) {
                updateModel.value
            }
            _installStandardObservation(
                accessList: makeAccesses,
                attribute: attribute,
                slot: .properties
            )
            #expect(!host.hasPendingTransactions)
        }
        updateModel.value = 1
        #expect(host.hasPendingTransactions)
        host.flushTransactions()
        #expect(!host.hasPendingTransactions)
        host.rootSubgraph.apply {
            _ = _withObservation(attribute: attribute, standardSlot: .body) {
                updateModel.value
            }
            _installStandardObservation(
                accessList: makeAccesses,
                attribute: attribute,
                slot: .properties
            )
            #expect(!host.hasPendingTransactions)
        }
        makeModel.value = 1
        #expect(host.hasPendingTransactions)
    }

    @MainActor
    @available(macOS 14.0, iOS 17.0, tvOS 17.0, watchOS 10.0, *)
    @Test("reinstalling nil properties clears old properties while keeping body")
    func reinstallingNilPropertiesClearsOldPropertiesWhileKeepingBody() {
        let makeModel = Model()
        let updateModel = Model()
        let host = GraphHost(data: .init())
        let attribute = host.rootSubgraph.apply {
            Attribute(value: 0)
        }
        host.rootSubgraph.apply {
            let (_, makeAccesses) = _withObservationCollectingStandard(attribute: attribute) {
                makeModel.value
            }
            _ = _withObservation(attribute: attribute, standardSlot: .body) {
                updateModel.value
            }
            _installStandardObservation(
                accessList: makeAccesses,
                attribute: attribute,
                slot: .properties
            )
            _installStandardObservation(
                accessList: nil,
                attribute: attribute,
                slot: .properties
            )
            #expect(!host.hasPendingTransactions)
        }
        makeModel.value = 1
        #expect(!host.hasPendingTransactions)
        updateModel.value = 1
        #expect(host.hasPendingTransactions)
    }
}
#endif
