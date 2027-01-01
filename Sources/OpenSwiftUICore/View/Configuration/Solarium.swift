//
//  Solarium.swift
//  OpenSwiftUICore

// GUESS: Solarium (Liquid Glass design language) is not yet enabled in
// OpenSwiftUI; `evaluate(inputs:)` and `isEnabled` return `false` so callers
// take the non-Solarium fallback branch.

/// A view input predicate indicating whether the Solarium visual style is active.
public struct Solarium: ViewInputPredicate, Sendable {
    public init() {}

    public static func evaluate(inputs: _GraphInputs) -> Bool {
        isEnabled
    }
}

extension Solarium {
    public static var isEnabled: Bool {
        false
    }
}

#if OPENSWIFTUI_DARLING
// The exported getter on macOS is an unconstrained cross-module extension
// (`VAAE`) on `Solarium`, which Swift cannot emit when OpenSwiftUICore and
// OpenSwiftUI are compiled into one `SwiftUI` module.
@_silgen_name("$s7SwiftUI8SolariumVAAE9isEnabledSbvgZ")
package func _darlingSolariumIsEnabled() -> Bool {
    Solarium.isEnabled
}
#endif
