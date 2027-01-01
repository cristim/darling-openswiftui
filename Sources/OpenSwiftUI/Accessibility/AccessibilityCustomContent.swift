//
//  AccessibilityCustomContent.swift
//  OpenSwiftUI

#if canImport(Accessibility)
public import Accessibility
#endif
public import OpenSwiftUICore

// MARK: - AccessibilityCustomContentKey

/// Key used to specify the identifier and label of the associated accessibility
/// custom content entry.
@available(OpenSwiftUI_v3_0, *)
public struct AccessibilityCustomContentKey: Equatable, Sendable {
    package let label: Text
    package let id: String

    /// Creates a key with a text label and an explicit identifier.
    public init(_ label: Text, id: String) {
        self.label = label
        self.id = id
    }

    /// Creates a key with a localized string key label and an explicit identifier.
    public init(_ labelKey: LocalizedStringKey, id: String) {
        self.label = Text(labelKey)
        self.id = id
    }

    /// Creates a key using a localized string key as both label and identifier.
    public init(_ labelKey: LocalizedStringKey) {
        self.label = Text(labelKey)
        self.id = labelKey.key
    }
}

// MARK: - AccessibilityCustomContentEntry

#if canImport(Accessibility)

/// An entry representing a single piece of custom accessibility content
/// associated with a key, value text, and importance level.
@available(iOS 15.0, macOS 12.0, tvOS 15.0, watchOS 8.0, *)
public struct AccessibilityCustomContentEntry: Equatable, Sendable {
    package let key: AccessibilityCustomContentKey
    package let value: Text
    package let importance: AXCustomContent.Importance

    /// Creates an entry of custom accessibility content.
    public init(
        _ key: AccessibilityCustomContentKey,
        value: Text,
        importance: AXCustomContent.Importance = .default
    ) {
        self.key = key
        self.value = value
        self.importance = importance
    }
}

#endif
