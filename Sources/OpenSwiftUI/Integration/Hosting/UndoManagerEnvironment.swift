// Copyright (C) 2026 Lubos Dolezel

#if canImport(Darwin)
public import Foundation
public import OpenSwiftUICore

private struct UndoManagerKey: EnvironmentKey {
    static var defaultValue: UndoManager? { nil }
}

@available(OpenSwiftUI_v1_0, *)
extension EnvironmentValues {
    /// The undo manager of the window the view is in.
    // Only the AppKit hosting view sets it.
    public internal(set) var undoManager: UndoManager? {
        get { self[UndoManagerKey.self] }
        set { self[UndoManagerKey.self] = newValue }
    }
}
#endif
