//
//  AppStorageAdditionalTests.swift
//  OpenSwiftUICoreTests

import Foundation
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@Suite(.tags(.aigc))
struct AppStorageAdditionalTests {
    private enum IntMode: Int {
        case off = 0
        case on = 1
        case auto = 2
    }

    private enum StringTheme: String {
        case light
        case dark
    }

    @available(OpenSwiftUI_v3_0, *)
    private struct PropertyWrapperHolder {
        @AppStorage var intMode: IntMode?
        @AppStorage var theme: StringTheme?

        init(store: UserDefaults) {
            _intMode = AppStorage("pwIntMode", store: store)
            _theme = AppStorage("pwTheme", store: store)
        }
    }

    private func withStore(_ body: (UserDefaults) throws -> Void) throws {
        let name = "AppStorageAdditionalTests.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        try body(store)
    }

    @Test
    @available(OpenSwiftUI_v2_0, *)
    func optionalBoolAndDoubleRoundTripWrongTypeAndNilRemoval() throws {
        try withStore { store in
            let boolStorage: AppStorage<Bool?> = AppStorage("optBool", store: store)
            #expect(boolStorage.wrappedValue == nil)
            boolStorage.wrappedValue = false
            #expect(boolStorage.wrappedValue == false)
            #expect(store.object(forKey: "optBool") != nil)
            boolStorage.wrappedValue = true
            #expect(boolStorage.wrappedValue == true)
            store.set("not-a-bool", forKey: "optBool")
            #expect(boolStorage.wrappedValue == nil)
            store.set(Data([1]), forKey: "optBool")
            #expect(boolStorage.wrappedValue == nil)
            boolStorage.wrappedValue = nil
            #expect(boolStorage.wrappedValue == nil)
            #expect(store.object(forKey: "optBool") == nil)

            let doubleStorage: AppStorage<Double?> = AppStorage("optDouble", store: store)
            #expect(doubleStorage.wrappedValue == nil)
            doubleStorage.wrappedValue = 0.0
            #expect(doubleStorage.wrappedValue == 0.0)
            doubleStorage.wrappedValue = 3.25
            #expect(doubleStorage.wrappedValue == 3.25)
            store.set("not-a-double", forKey: "optDouble")
            #expect(doubleStorage.wrappedValue == nil)
            store.set(Data([1]), forKey: "optDouble")
            #expect(doubleStorage.wrappedValue == nil)
            doubleStorage.wrappedValue = nil
            #expect(doubleStorage.wrappedValue == nil)
            #expect(store.object(forKey: "optDouble") == nil)
        }
    }

    @Test
    @available(OpenSwiftUI_v2_0, *)
    func dataAndOptionalDataRoundTrip() throws {
        try withStore { store in
            let fallback = Data([1, 2])
            let payload = Data([9, 8, 7])
            let storage = AppStorage(wrappedValue: fallback, "dataKey", store: store)
            #expect(storage.wrappedValue == fallback)
            storage.wrappedValue = payload
            #expect(storage.wrappedValue == payload)

            let optStorage: AppStorage<Data?> = AppStorage("optData", store: store)
            #expect(optStorage.wrappedValue == nil)
            optStorage.wrappedValue = payload
            #expect(optStorage.wrappedValue == payload)
            optStorage.wrappedValue = nil
            #expect(optStorage.wrappedValue == nil)
            #expect(store.object(forKey: "optData") == nil)
        }
    }

    @Test
    @available(OpenSwiftUI_v2_0, *)
    func urlAndOptionalURLRoundTripRemoteAndFileURLs() throws {
        try withStore { store in
            let fallback = try #require(URL(string: "https://example.com/default"))
            let updated = try #require(URL(string: "https://example.com/updated"))
            let fileURL = URL(fileURLWithPath: "/tmp/example-appstorage.txt")

            let storage = AppStorage(wrappedValue: fallback, "urlKey", store: store)
            #expect(storage.wrappedValue == fallback)
            storage.wrappedValue = updated
            #expect(storage.wrappedValue == updated)
            storage.wrappedValue = fileURL
            #expect(storage.wrappedValue == fileURL)

            let optStorage: AppStorage<URL?> = AppStorage("optURL", store: store)
            #expect(optStorage.wrappedValue == nil)
            optStorage.wrappedValue = updated
            #expect(optStorage.wrappedValue == updated)
            optStorage.wrappedValue = fileURL
            #expect(optStorage.wrappedValue == fileURL)
            optStorage.wrappedValue = nil
            #expect(optStorage.wrappedValue == nil)
            #expect(store.object(forKey: "optURL") == nil)
        }
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func intAndOptionalRawRepresentableRoundTripWrongTypeAndPropertyWrapper() throws {
        try withStore { store in
            let intEnum = AppStorage(wrappedValue: IntMode.auto, "intMode", store: store)
            #expect(intEnum.wrappedValue == .auto)
            intEnum.wrappedValue = .off
            #expect(intEnum.wrappedValue == .off)
            store.set(999, forKey: "intMode")
            #expect(intEnum.wrappedValue == .auto)
            store.set("not-a-number", forKey: "intMode")
            #expect(intEnum.wrappedValue == .auto)
            store.set(Data([1]), forKey: "intMode")
            #expect(intEnum.wrappedValue == .auto)

            let optIntEnum: AppStorage<IntMode?> = AppStorage("optIntMode", store: store)
            #expect(optIntEnum.wrappedValue == nil)
            optIntEnum.wrappedValue = .on
            #expect(optIntEnum.wrappedValue == .on)
            store.set(999, forKey: "optIntMode")
            #expect(optIntEnum.wrappedValue == nil)
            store.set("not-a-number", forKey: "optIntMode")
            #expect(optIntEnum.wrappedValue == nil)
            optIntEnum.wrappedValue = nil
            #expect(store.object(forKey: "optIntMode") == nil)

            let optStringEnum: AppStorage<StringTheme?> = AppStorage("optTheme", store: store)
            #expect(optStringEnum.wrappedValue == nil)
            optStringEnum.wrappedValue = .dark
            #expect(optStringEnum.wrappedValue == .dark)
            store.set("invalid", forKey: "optTheme")
            #expect(optStringEnum.wrappedValue == nil)
            optStringEnum.wrappedValue = nil
            #expect(store.object(forKey: "optTheme") == nil)

            let holder = PropertyWrapperHolder(store: store)
            #expect(holder.intMode == nil)
            #expect(holder.theme == nil)
            holder.intMode = .on
            holder.theme = .light
            #expect(holder.intMode == .on)
            #expect(holder.theme == .light)
        }
    }
}
