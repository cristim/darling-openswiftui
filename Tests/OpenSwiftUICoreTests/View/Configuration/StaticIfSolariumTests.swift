//
//  StaticIfSolariumTests.swift
//  OpenSwiftUICoreTests

@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import Testing

@MainActor
struct StaticIfSolariumTests {
    private struct AlwaysTruePredicate: ViewInputPredicate {
        static func evaluate(inputs: _GraphInputs) -> Bool { true }
    }

    private struct AlwaysFalsePredicate: ViewInputPredicate {
        static func evaluate(inputs: _GraphInputs) -> Bool { false }
    }

    private struct CountDoublingModifier: PrimitiveViewModifier {
        nonisolated static func _viewListCount(
            inputs: _ViewListCountInputs,
            body: (_ViewListCountInputs) -> Int?
        ) -> Int? {
            body(inputs).map { $0 * 2 }
        }
    }

    private struct CountTriplingModifier: PrimitiveViewModifier {
        nonisolated static func _viewListCount(
            inputs: _ViewListCountInputs,
            body: (_ViewListCountInputs) -> Int?
        ) -> Int? {
            body(inputs).map { $0 * 3 }
        }
    }

    @Test
    func solariumAndPredicateEvaluation() {
        let predicate = Solarium()
        _ = predicate
        #expect(Solarium.isEnabled == false)

        let inputs = _GraphInputs.invalid
        #expect(Solarium.evaluate(inputs: inputs) == false)

        let listInputs = _ViewListInputs(.invalid)
        #expect(Solarium.evaluate(listInputs: listInputs) == false)
        #expect(AlwaysTruePredicate.evaluate(listInputs: listInputs) == true)
        #expect(AlwaysFalsePredicate.evaluate(listInputs: listInputs) == false)
    }

    @Test
    func staticIfTwoBranchSelectsMatchingBranch() {
        let countInputs = _ViewListCountInputs(.init(.invalid))

        let trueView = StaticIf(AlwaysTruePredicate()) {
            Text("A")
            Text("B")
        } else: {
            Text("Fallback")
        }
        #expect(type(of: trueView)._viewListCount(inputs: countInputs) == 2)

        let falseView = StaticIf(AlwaysFalsePredicate()) {
            Text("A")
            Text("B")
        } else: {
            Text("Fallback")
        }
        #expect(type(of: falseView)._viewListCount(inputs: countInputs) == 1)

        let solariumView = StaticIf(Solarium()) {
            Text("A")
            Text("B")
        } else: {
            Text("Fallback")
        }
        #expect(type(of: solariumView)._viewListCount(inputs: countInputs) == 1)
    }

    @Test
    func staticIfSingleBranchDefaultsToEmptyView() {
        let countInputs = _ViewListCountInputs(.init(.invalid))

        let shown = StaticIf(AlwaysTruePredicate()) {
            Text("A")
            Text("B")
        }
        #expect(type(of: shown)._viewListCount(inputs: countInputs) == 2)

        let hidden = StaticIf(Solarium()) {
            Text("A")
            Text("B")
        }
        #expect(type(of: hidden)._viewListCount(inputs: countInputs) == 0)
    }

    @Test
    func viewStaticIfModifiersSelectExpectedBranch() {
        let countInputs = _ViewListCountInputs(.init(.invalid))

        let singleTrue = Text("Base").staticIf(AlwaysTruePredicate()) { view in
            view
            Text("Extra")
        }
        #expect(type(of: singleTrue)._viewListCount(inputs: countInputs) == 2)

        let singleFalse = Text("Base").staticIf(Solarium()) { view in
            view
            Text("Extra")
        }
        #expect(type(of: singleFalse)._viewListCount(inputs: countInputs) == 1)

        let twoTrue = Text("Base").staticIf(
            AlwaysTruePredicate(),
            then: { view in
                view
                Text("Extra")
            },
            else: { _ in
                EmptyView()
            }
        )
        #expect(type(of: twoTrue)._viewListCount(inputs: countInputs) == 2)

        let twoFalse = Text("Base").staticIf(
            Solarium(),
            then: { view in
                view
                Text("Extra")
            },
            else: { _ in
                EmptyView()
            }
        )
        #expect(type(of: twoFalse)._viewListCount(inputs: countInputs) == 0)
    }

    @Test
    func staticIfViewModifierSelectsMatchingBranch() {
        let countInputs = _ViewListCountInputs(.init(.invalid))
        let baseBody: (_ViewListCountInputs) -> Int? = { _ in 5 }

        let trueMod = StaticIf(
            AlwaysTruePredicate.self,
            then: CountDoublingModifier(),
            else: CountTriplingModifier()
        )
        #expect(type(of: trueMod)._viewListCount(inputs: countInputs, body: baseBody) == 10)

        let falseMod = StaticIf(
            Solarium.self,
            then: CountDoublingModifier(),
            else: CountTriplingModifier()
        )
        #expect(type(of: falseMod)._viewListCount(inputs: countInputs, body: baseBody) == 15)
    }

    private struct OneCountView: PrimitiveView {
        nonisolated init() {}
        nonisolated static func _viewListCount(inputs: _ViewListCountInputs) -> Int? { 1 }
    }

    private struct TwoCountView: PrimitiveView {
        nonisolated init() {}
        nonisolated static func _viewListCount(inputs: _ViewListCountInputs) -> Int? { 2 }
    }

    @Test
    nonisolated func nonisolatedStaticIfConstruction() {
        let countInputs = _ViewListCountInputs(.init(.invalid))
        let direct = StaticIf(AlwaysTruePredicate()) {
            TwoCountView()
        } else: {
            OneCountView()
        }
        #expect(type(of: direct)._viewListCount(inputs: countInputs) == 2)

        let single = OneCountView().staticIf(Solarium()) { _ in
            TwoCountView()
        }
        #expect(type(of: single)._viewListCount(inputs: countInputs) == 1)

        let two = OneCountView().staticIf(
            AlwaysFalsePredicate(),
            then: { _ in TwoCountView() },
            else: { view in view }
        )
        #expect(type(of: two)._viewListCount(inputs: countInputs) == 1)
    }
}
