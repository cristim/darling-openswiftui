//
//  OpenWindowAction.swift
//  OpenSwiftUI
//
//  Status: WIP

public import OpenSwiftUICore

// MARK: - OpenWindowAction

/// Opens windows of the app's scenes. Views get it from
/// ``EnvironmentValues/openWindow``. Only implemented for AppKit apps.
///
/// See https://developer.apple.com/documentation/swiftui/openwindowaction
@available(OpenSwiftUI_v4_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@preconcurrency
@MainActor
public struct OpenWindowAction {
    nonisolated init() {}

    /// Opens a window of the scene with the given identifier.
    @MainActor
    @preconcurrency
    public func callAsFunction(id: String) {
        #if os(macOS)
        AppWindowsController.open(id: id)
        #else
        Log.runtimeIssues("openWindow is not supported on this platform")
        #endif
    }

    /// Opens a window of the scene with the given identifier that presents a
    /// value, or brings the window that already presents it to the front.
    @MainActor
    @preconcurrency
    public func callAsFunction<D>(id: String, value: D) where D: Decodable & Encodable & Hashable {
        #if os(macOS)
        AppWindowsController.open(id: id, value: value)
        #else
        Log.runtimeIssues("openWindow is not supported on this platform")
        #endif
    }
}

// MARK: - EnvironmentValues + openWindow

@available(OpenSwiftUI_v4_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension EnvironmentValues {
    /// An action that presents a window.
    public var openWindow: OpenWindowAction {
        OpenWindowAction()
    }
}
