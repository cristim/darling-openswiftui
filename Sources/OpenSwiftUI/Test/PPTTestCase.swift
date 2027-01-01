//
//  PPTTestCase.swift
//  OpenSwiftUI

public import OpenSwiftUICore
#if !os(WASI)
import Foundation
#endif

// GUESS: PPTTestCase records test lifecycle transitions and scroll-test requests
// in memory and attaches `onTest` handlers via a view modifier; no automated PPT
// runner invokes registered handlers yet.

/// A performance-test handle passed to `View.onTest(_:handler:)` callbacks.
@available(OpenSwiftUI_v3_0, *)
public struct PPTTestCase: Sendable {
    /// An identifier for a registered performance test case.
    public struct Name: Hashable, Sendable {
        public var rawValue: String

        public init(_ rawValue: String) {
            self.rawValue = rawValue
        }
    }

    /// Scroll behavior used by `performScrollTest(_:scrollMode:)`.
    public enum ScrollMode: Hashable, Sendable {
        case singlePass
        case oscillate
    }

    package final class State: @unchecked Sendable {
        #if !os(WASI)
        private let lock = NSLock()
        #endif
        private var _started = false
        private var _finished = false
        private var _failureReason: String?
        private var _hasFailed = false
        private var _scrollModes: [ScrollMode] = []

        package init() {}

        private func withLock<T>(_ body: () -> T) -> T {
            #if !os(WASI)
            lock.lock()
            defer { lock.unlock() }
            #endif
            return body()
        }

        package var isStarted: Bool { withLock { _started } }
        package var isFinished: Bool { withLock { _finished } }
        package var hasFailed: Bool { withLock { _hasFailed } }
        package var failureReason: String? { withLock { _failureReason } }
        package var scrollModes: [ScrollMode] { withLock { _scrollModes } }

        package func markStarted() {
            withLock { _started = true }
        }

        package func markFinished() {
            withLock { _finished = true }
        }

        package func markFailed(reason: String?) {
            withLock {
                _hasFailed = true
                _failureReason = reason
            }
        }

        package func recordScroll(mode: ScrollMode) {
            withLock { _scrollModes.append(mode) }
        }
    }

    package let name: Name
    package let state: State

    package init(name: Name, state: State = State()) {
        self.name = name
        self.state = state
    }

    /// Marks the performance test as started.
    public func startTest() {
        state.markStarted()
    }

    /// Marks the performance test as finished.
    public func finishTest() {
        state.markFinished()
    }

    /// Marks the performance test as failed with an optional reason.
    public func failTest(reason: String? = nil) {
        state.markFailed(reason: reason)
    }

    #if os(macOS)
    /// Runs a single-pass scroll performance test against `proxy`.
    public func performScrollTest(_ proxy: ScrollViewProxy) {
        performScrollTest(proxy, scrollMode: .singlePass)
    }

    /// Runs a scroll performance test against `proxy` using `scrollMode`.
    public func performScrollTest(_ proxy: ScrollViewProxy, scrollMode: ScrollMode) {
        _ = proxy
        state.recordScroll(mode: scrollMode)
    }
    #endif
}

@available(OpenSwiftUI_v3_0, *)
nonisolated package struct OnTestModifier: ViewModifier {
    package let name: PPTTestCase.Name
    package let handler: (PPTTestCase) -> Void

    package init(name: PPTTestCase.Name, handler: @escaping (PPTTestCase) -> Void) {
        self.name = name
        self.handler = handler
    }

    @MainActor
    package func body(content: Content) -> some View {
        content
    }

    nonisolated package static func _viewListCount(
        inputs: _ViewListCountInputs,
        body: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        body(inputs)
    }
}

@available(OpenSwiftUI_v3_0, *)
extension View {
    /// Registers a performance test handler for `name` on this view.
    nonisolated public func onTest(
        _ name: PPTTestCase.Name,
        handler: @escaping (PPTTestCase) -> Void
    ) -> some View {
        modifier(OnTestModifier(name: name, handler: handler))
    }
}
