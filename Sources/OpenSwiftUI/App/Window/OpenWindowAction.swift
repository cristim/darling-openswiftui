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

    /// Shows a window of the scene called `id`.
    @MainActor
    @preconcurrency
    public func callAsFunction(id: String) {
        #if os(macOS)
        AppWindowsController.open(id: id)
        #else
        Log.runtimeIssues("openWindow is not supported on this platform")
        #endif
    }

    /// Shows the window of scene `id` that holds `value`; a new one is made only if
    /// none holds it yet.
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
    /// What `openWindow` in the environment gives.
    public var openWindow: OpenWindowAction {
        OpenWindowAction()
    }
}
