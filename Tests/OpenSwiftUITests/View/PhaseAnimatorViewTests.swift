//
//  PhaseAnimatorViewTests.swift
//  OpenSwiftUITests

@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct PhaseAnimatorViewTests {
    @Test
    @available(OpenSwiftUI_v5_0, *)
    func triggerBoxEqualityAndTypeSeparation() {
        #expect(PhaseAnimatorTriggerBox(1) == PhaseAnimatorTriggerBox(1))
        #expect(PhaseAnimatorTriggerBox(1) != PhaseAnimatorTriggerBox(2))
        #expect(PhaseAnimatorTriggerBox("a") == PhaseAnimatorTriggerBox("a"))
        #expect(PhaseAnimatorTriggerBox("a") != PhaseAnimatorTriggerBox("b"))
        #expect(PhaseAnimatorTriggerBox(1) != PhaseAnimatorTriggerBox("1"))
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func phaseStepperTriggeredCyclesRetriggerCancelAndDynamicPhases() {
        var empty = PhaseStepper()
        #expect(empty.currentPhase(in: [Int]()) == nil)
        #expect(empty.targetIndex(phaseCount: 0, starting: true) == 0)
        #expect(empty.beginCycle(phaseCount: 0) == false)
        #expect(empty.isAnimating == false)

        var single = PhaseStepper()
        #expect(single.currentPhase(in: ["only"]) == "only")
        #expect(single.beginCycle(phaseCount: 1) == false)
        #expect(single.currentIndex == 0)
        #expect(single.isAnimating == false)

        // Two-phase cycle and mid-cycle re-trigger while at last index (1).
        var two = PhaseStepper()
        let boolPhases = [false, true]
        #expect(two.targetIndex(phaseCount: 2, starting: true) == 1)
        #expect(two.beginCycle(phaseCount: 2) == true)
        #expect(two.currentPhase(in: boolPhases) == true)
        #expect(two.isAnimating == true)

        // Re-trigger while at index 1 must restart a full cycle rather than halting at 0.
        #expect(two.targetIndex(phaseCount: 2, starting: true) == 1)
        #expect(two.beginCycle(phaseCount: 2) == true)
        #expect(two.currentIndex == 1)
        #expect(two.isAnimating == true)

        #expect(two.targetIndex(phaseCount: 2, starting: false) == 0)
        #expect(two.advanceStep(phaseCount: 2) == false)
        #expect(two.currentPhase(in: boolPhases) == false)
        #expect(two.isAnimating == false)

        // Three-phase cycle: 0 -> 1 -> 2 -> 0, plus mid-cycle cancel resets index to 0.
        var three = PhaseStepper()
        let ints = [10, 20, 30]
        #expect(three.currentPhase(in: ints) == 10)
        #expect(three.beginCycle(phaseCount: 3) == true)
        #expect(three.currentPhase(in: ints) == 20)
        #expect(three.advanceStep(phaseCount: 3) == true)
        #expect(three.currentPhase(in: ints) == 30)

        // Live phases shrinking/growing stays in bounds and reads updated values.
        #expect(three.currentPhase(in: [100, 200]) == 100)
        #expect(three.currentPhase(in: [100, 200, 300, 400]) == 300)

        three.cancel()
        #expect(three.currentIndex == 0)
        #expect(three.isAnimating == false)
        #expect(three.advanceStep(phaseCount: 3) == false)
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func phaseStepperContinuousWrapAround() {
        var stepper = PhaseStepper()
        let phases = ["a", "b", "c"]
        #expect(stepper.currentPhase(in: phases) == "a")
        #expect(stepper.targetIndex(phaseCount: 3, starting: false) == 1)
        stepper.advanceContinuous(phaseCount: 3)
        #expect(stepper.currentPhase(in: phases) == "b")
        stepper.advanceContinuous(phaseCount: 3)
        #expect(stepper.currentPhase(in: phases) == "c")
        stepper.advanceContinuous(phaseCount: 3)
        #expect(stepper.currentPhase(in: phases) == "a")

        // Shrinking to <= 1 resets safely.
        stepper.advanceContinuous(phaseCount: 1)
        #expect(stepper.currentIndex == 0)
        #expect(stepper.isAnimating == false)
    }

    @Test
    @available(OpenSwiftUI_v5_0, *)
    func phaseAnimatorInitializersBodyAndModifier() throws {
        let continuous = PhaseAnimator([false, true]) { active in
            active ? Color.red : Color.blue
        }
        #expect(continuous.phases == [false, true])
        #expect(continuous.trigger == nil)
        #expect(continuous.content(false) == Color.blue)
        #expect(continuous.content(true) == Color.red)
        #expect(continuous.animation(true) == .default)
        let _ = continuous.body
        let container = VStack { continuous }
        let _ = container

        let triggered = PhaseAnimator([1, 2, 3], trigger: "go", content: { phase in
            phase == 1 ? Color.red : Color.green
        }, animation: { phase in
            phase == 2 ? nil : .default
        })
        #expect(triggered.phases == [1, 2, 3])
        #expect(triggered.trigger == PhaseAnimatorTriggerBox("go"))
        #expect(triggered.animation(1) == .default)
        #expect(triggered.animation(2) == nil)
        let _ = triggered.body

        let emptyContinuous = PhaseAnimator([Int]()) { _ in Color.red }
        #expect(emptyContinuous.phases.isEmpty)
        let _ = emptyContinuous.body

        let modified = Color.red.phaseAnimator([0, 1], trigger: 42) { view, phase in
            view.opacity(phase == 0 ? 0.5 : 1.0)
        }
        let mod = try #require(
            modified as? ModifiedContent<Color, TriggeredPhaseAnimatorModifier<Int, Color, ModifiedContent<PlaceholderContentView<Color>, _OpacityEffect>>>
        )
        #expect(mod.modifier.phases == [0, 1])
        #expect(mod.modifier.trigger == PhaseAnimatorTriggerBox(42))

        let emptyModified = Color.blue.phaseAnimator([Int](), trigger: 1) { view, _ in
            view.opacity(0.2)
        }
        let emptyMod = try #require(
            emptyModified as? ModifiedContent<Color, TriggeredPhaseAnimatorModifier<Int, Color, ModifiedContent<PlaceholderContentView<Color>, _OpacityEffect>>>
        )
        #expect(emptyMod.modifier.phases.isEmpty)
    }
}
