// Copyright (C) 2026 Lubos Dolezel

import Foundation

/// A type-erased list of the data a navigation stack displays.
///
/// The path holds the values the stack's destinations are made from, oldest first. A path whose values
/// are all `Codable` has a serializable ``codable`` representation.
@available(OpenSwiftUI_v4_0, *)
public struct NavigationPath {
    /// One value of the path, with what is needed to serialize it when its type is `Codable`.
    private struct Entry {
        let value: AnyHashable
        let typeName: String
        let encode: ((JSONEncoder) throws -> Data)?
    }

    private var entries: [Entry] = []

    /// The number of values in the path.
    public var count: Int { entries.count }

    /// A Boolean value that indicates whether the path is empty.
    public var isEmpty: Bool { entries.isEmpty }

    var lastElement: AnyHashable? { entries.last?.value }

    mutating func appendAnyHashable(_ value: AnyHashable) {
        func appendCodable<V: Decodable & Encodable & Hashable>(_ typed: V) {
            append(typed)
        }
        func appendHashable<V: Hashable>(_ typed: V) {
            append(typed)
        }
        if let codable = value.base as? any (Decodable & Encodable & Hashable) {
            appendCodable(codable)
        } else if let hashable = value.base as? any Hashable {
            appendHashable(hashable)
        }
    }

    /// A value that describes the contents of this path in a serializable format, or `nil` if a value of
    /// the path is not `Codable`.
    public var codable: NavigationPath.CodableRepresentation? {
        var items = [CodableRepresentation.Item]()
        for entry in entries {
            guard let encode = entry.encode, let data = try? encode(JSONEncoder()) else { return nil }
            items.append(.init(typeName: entry.typeName, json: data))
        }
        return CodableRepresentation(items: items)
    }

    /// Creates an empty path.
    public init() {}

    /// Creates a path from a sequence of values.
    public init<S>(_ elements: S) where S: Sequence, S.Element: Hashable {
        for element in elements { append(element) }
    }

    /// Creates a path from a sequence of `Codable` values.
    public init<S>(_ elements: S) where S: Sequence, S.Element: Decodable, S.Element: Encodable, S.Element: Hashable {
        for element in elements { append(element) }
    }

    /// Creates a path from a serialized representation. Values whose type cannot be found or whose data
    /// cannot be decoded end the path at the last value that could be restored.
    public init(_ codable: NavigationPath.CodableRepresentation) {
        for item in codable.items {
            guard let entry = Self.restore(item) else { break }
            entries.append(entry)
        }
    }

    /// Appends a value to the end of this path.
    public mutating func append<V>(_ value: V) where V: Hashable {
        entries.append(Entry(value: AnyHashable(value), typeName: _typeName(V.self, qualified: true), encode: nil))
    }

    /// Appends a `Codable` value to the end of this path.
    public mutating func append<V>(_ value: V) where V: Decodable, V: Encodable, V: Hashable {
        entries.append(Entry(
            value: AnyHashable(value),
            typeName: _mangledTypeName(V.self) ?? _typeName(V.self, qualified: true),
            encode: { try $0.encode(value) }
        ))
    }

    /// Removes values from the end of this path. Removing more values than the path holds is a programmer error.
    public mutating func removeLast(_ k: Int = 1) {
        precondition(k <= entries.count, "attempting to remove \(k) items from path with \(entries.count) items")
        entries.removeLast(k)
    }

    private static func restore(_ item: CodableRepresentation.Item) -> Entry? {
        guard let type = _typeByName(item.typeName) else { return nil }
        func decode<T: Decodable & Encodable & Hashable>(_: T.Type) -> Entry? {
            guard let value = try? JSONDecoder().decode(T.self, from: item.json) else { return nil }
            return Entry(value: AnyHashable(value), typeName: item.typeName, encode: { try $0.encode(value) })
        }
        guard let codableType = type as? any (Decodable & Encodable & Hashable).Type else { return nil }
        return decode(codableType)
    }
}

@available(OpenSwiftUI_v4_0, *)
extension NavigationPath: Equatable {
    public static func == (lhs: NavigationPath, rhs: NavigationPath) -> Bool {
        lhs.entries.count == rhs.entries.count && zip(lhs.entries, rhs.entries).allSatisfy { $0.value == $1.value }
    }
}

@available(*, unavailable)
extension NavigationPath: Sendable {}

@available(OpenSwiftUI_v4_0, *)
extension NavigationPath {
    /// A serializable representation of a navigation path whose values are all `Codable`.
    public struct CodableRepresentation: Codable {
        struct Item: Codable {
            var typeName: String
            var json: Data
        }

        var items: [Item]

        init(items: [Item]) {
            self.items = items
        }

        /// Creates a representation by decoding from the given decoder.
        public init(from decoder: any Decoder) throws {
            var container = try decoder.unkeyedContainer()
            var items = [Item]()
            while !container.isAtEnd {
                // The values are stored as alternating type names and JSON texts.
                let typeName = try container.decode(String.self)
                let text = try container.decode(String.self)
                items.append(Item(typeName: typeName, json: Data(text.utf8)))
            }
            self.items = items
        }

        /// Encodes this representation into the given encoder.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.unkeyedContainer()
            for item in items {
                try container.encode(item.typeName)
                try container.encode(String(decoding: item.json, as: UTF8.self))
            }
        }
    }
}
