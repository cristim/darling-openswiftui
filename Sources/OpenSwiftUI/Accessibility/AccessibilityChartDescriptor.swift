//
//  AccessibilityChartDescriptor.swift
//  OpenSwiftUI

#if canImport(Accessibility)

public import Accessibility
@_spi(Private)
public import OpenSwiftUICore

// MARK: - AXChartDescriptorRepresentable

/// A protocol that allows a view to provide an `AXChartDescriptor` describing
/// the chart's data for Audio Graphs and assistive technologies.
@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
public protocol AXChartDescriptorRepresentable {
    /// Creates and returns the `AXChartDescriptor` for this view.
    ///
    /// Called once per view identity unless the view's identity changes.
    func makeChartDescriptor() -> AXChartDescriptor

    /// Updates the existing `AXChartDescriptor` in place when the view's
    /// state changes.
    func updateChartDescriptor(_ descriptor: AXChartDescriptor)
}

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
extension AXChartDescriptorRepresentable {
    public func updateChartDescriptor(_ descriptor: AXChartDescriptor) {}
}

// MARK: - AccessibilityChartDescriptorStorage

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
package final class AccessibilityChartDescriptorStorage {
    @MainActor package private(set) var descriptor: AXChartDescriptor?
    @MainActor private var make: (() -> AXChartDescriptor)?
    @MainActor private var update: ((AXChartDescriptor) -> Void)?
    @MainActor package private(set) var revision: UInt64 = 0

    nonisolated package init() {}

    @MainActor package func setRepresentable<R: AXChartDescriptorRepresentable>(
        _ representable: R
    ) {
        make = { representable.makeChartDescriptor() }
        update = { representable.updateChartDescriptor($0) }
        revision &+= 1
    }

    @MainActor package func resolve() -> AXChartDescriptor? {
        if let existing = descriptor {
            update?(existing)
            return existing
        }
        guard let created = make?() else {
            return nil
        }
        descriptor = created
        return created
    }
}

// MARK: - AccessibilityChartDescriptorProvider

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
package struct AccessibilityChartDescriptorProvider: Equatable {
    package let storage: AccessibilityChartDescriptorStorage
    package let revision: UInt64

    @MainActor package init(storage: AccessibilityChartDescriptorStorage) {
        self.storage = storage
        self.revision = storage.revision
    }

    @MainActor package func chartDescriptor() -> AXChartDescriptor? {
        storage.resolve()
    }

    nonisolated package static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.storage === rhs.storage && lhs.revision == rhs.revision
    }
}

// MARK: - AccessibilityChartDescriptorKey

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
package struct AccessibilityChartDescriptorKey: HostPreferenceKey {
    package static var defaultValue: AccessibilityChartDescriptorProvider? { nil }

    package static func reduce(
        value: inout AccessibilityChartDescriptorProvider?,
        nextValue: () -> AccessibilityChartDescriptorProvider?
    ) {
        if let next = nextValue() {
            value = next
        }
    }
}

// MARK: - AccessibilityChartDescriptorModifier

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
nonisolated package struct AccessibilityChartDescriptorModifier<
    Representable: AXChartDescriptorRepresentable
>: ViewModifier {
    package let representable: Representable
    @State private var storage = AccessibilityChartDescriptorStorage()

    package init(representable: Representable) {
        self.representable = representable
    }

    @MainActor
    package func body(content: Content) -> some View {
        storage.setRepresentable(representable)
        return content.preference(
            key: AccessibilityChartDescriptorKey.self,
            value: AccessibilityChartDescriptorProvider(storage: storage)
        )
    }
}

// MARK: - View + accessibilityChartDescriptor

@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
extension View {
    /// Adds a descriptor to a view that represents a chart to make the chart's
    /// contents accessible to all users.
    nonisolated public func accessibilityChartDescriptor<R>(
        _ representable: R
    ) -> some View where R: AXChartDescriptorRepresentable {
        modifier(AccessibilityChartDescriptorModifier(representable: representable))
    }
}

#endif
