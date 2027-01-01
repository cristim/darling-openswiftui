//
//  AnimatorStateTests.swift
//  OpenSwiftUICoreTests

import Foundation
@testable @_spi(ForOpenSwiftUIOnly) import OpenSwiftUICore
import Testing

struct AnimatorStateTests {
    /// Goes to its value in a second and keeps the times that it was asked for.
    private struct RecordingAnimation: CustomAnimation {
        final class Times: @unchecked Sendable {
            var values: [Double] = []
        }

        let id: Int
        let times: Times

        func animate<V>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? where V: VectorArithmetic {
            times.values.append(time)
            return time < 1 ? value.scaled(by: time) : nil
        }

        static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }

        func hash(into hasher: inout Hasher) { hasher.combine(id) }
    }

    private static let frame = 1.0 / 60.0

    /// The value on the way to `target`, as an attribute shows it.
    private func value(of state: AnimatorState<Double>, target: Double, at time: Double) -> Double? {
        var value = target
        let isOver = state.update(&value, at: Time(seconds: time), environment: nil)
        return isOver ? nil : value
    }

    private func combine(_ state: AnimatorState<Double>, _ animation: Animation, by interval: Double, at time: Double) {
        state.combine(newAnimation: animation, newInterval: interval, at: Time(seconds: time), in: .init(), environment: nil)
    }

    /// The state is made with the time of the last frame, `pause` before the frame that adds the second part of the change.
    @Test(arguments: [0, 0.3, 1.5], [0, 1, 2, 3, 10])
    func addedAnimationStartsAtZero(pause: Double, framesBefore: Int) throws {
        let first = RecordingAnimation.Times(), second = RecordingAnimation.Times()
        let state = AnimatorState(animation: Animation(RecordingAnimation(id: 0, times: first)), interval: 10.0, at: Time(seconds: 2), in: .init())
        var time = 2 + pause
        var last = 0.0
        for _ in 0 ..< framesBefore {
            time += Self.frame
            last = try #require(value(of: state, target: 10, at: time))
        }
        combine(state, Animation(RecordingAnimation(id: 1, times: second)), by: 5, at: time)
        // The value does not jump when the target moves.
        #expect(try abs(#require(value(of: state, target: 15, at: time)) - last) < 1e-9)
        for _ in 0 ..< 30 {
            time += Self.frame
            let next = try #require(value(of: state, target: 15, at: time))
            #expect(next >= last - 1e-9 && next <= 15)
            last = next
        }
        #expect(first.values.min() == 0)
        let start = try #require(second.values.first)
        #expect(start >= 0 && start < 2.1 * Self.frame)
        #expect(second.values == second.values.sorted())
        #expect(abs(second.values.last! - 29 * Self.frame) < 2.1 * Self.frame)
    }

    /// The pause after an earlier change does not keep the animation from moving.
    @Test(arguments: [0, 0.3, 1.5], [
        Animation.spring(response: 0.25, dampingFraction: 0.8),
        .smooth(duration: 0.25),
        .interpolatingSpring(mass: 1, stiffness: 300, damping: 25),
        .easeOut(duration: 0.25),
        .smooth(duration: 0.25).speed(2),
        .easeOut(duration: 0.25).repeatForever(),
    ])
    func changeInTwoPartsMovesAtOnce(pause: Double, animation: Animation) throws {
        let state = AnimatorState(animation: animation, interval: 100.0, at: Time(seconds: 2), in: .init())
        combine(state, animation, by: 5, at: 2 + pause)
        var reached = [Double]()
        for frame in 1 ... 9 {
            reached.append(try #require(value(of: state, target: 105, at: 2 + pause + Double(frame) * Self.frame)))
        }
        #expect(reached.allSatisfy { $0 > -5 && $0 < 125 })
        #expect(reached.max()! > 40)
    }

    @Test(arguments: [0, 0.3, 1.5])
    func addedAnimationKeepsItsDelay(pause: Double) throws {
        let times = RecordingAnimation.Times()
        let state = AnimatorState(animation: Animation.linear(duration: 1), interval: 10.0, at: Time(seconds: 2), in: .init())
        combine(state, Animation(RecordingAnimation(id: 0, times: times)).delay(0.1), by: 5, at: 2 + pause)
        var start: Double?
        for frame in 1 ... 20 {
            _ = value(of: state, target: 15, at: 2 + pause + Double(frame) * Self.frame)
            if start == nil, times.values.contains(where: { $0 > 0 }) { start = Double(frame) * Self.frame }
        }
        #expect(times.values.allSatisfy { $0 >= 0 })
        #expect(try abs(#require(start) - 0.1) < 3.1 * Self.frame)
    }
}
