//
//  AppStorageOptionalStringTests.swift
//  OpenSwiftUICoreTests

#if canImport(Darwin)
import Foundation
import OpenSwiftUICore
import Testing

struct AppStorageOptionalStringTests {
    // Mutation: store a wrapped nil instead of removing the key, or read a default.
    @Test
    func readsWritesAndRemovesTheKey() throws {
        let suite = "AppStorageOptionalStringTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let storage = AppStorage<String?>("name", store: defaults)
        #expect(storage.wrappedValue == nil)

        storage.wrappedValue = "Ada"
        #expect(defaults.string(forKey: "name") == "Ada")
        #expect(storage.wrappedValue == "Ada")

        storage.wrappedValue = nil
        #expect(defaults.object(forKey: "name") == nil)
        #expect(storage.wrappedValue == nil)
    }
}
#endif
