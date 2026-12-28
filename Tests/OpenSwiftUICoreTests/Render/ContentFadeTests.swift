//
//  ContentFadeTests.swift
//  OpenSwiftUICoreTests

import Foundation
@testable import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@Suite(.tags(.aigc))
struct ContentFadeTests {
    private func item(x: CGFloat, nested: Bool = false) -> DisplayList.Item {
        let version = DisplayList.Version(forUpdate: ())
        let frame = CGRect(x: x, y: 0, width: 10, height: 10)
        let content = DisplayList.Item(
            .content(.init(.color(.init(red: 1, green: 0, blue: 0)), seed: .init(version))),
            frame: frame,
            identity: .init(),
            version: version
        )
        guard nested else {
            return content
        }
        return .init(.effect(.compositingGroup, DisplayList(content)), frame: frame, identity: .init(), version: version)
    }

    private func fade(_ item: DisplayList.Item, at x: CGFloat = 0, progress: Double) -> ContentFade {
        var fade = ContentFade(items: [item], origin: CGPoint(x: x, y: 0))
        fade.progress = progress
        return fade
    }

    private func opacities(_ items: [DisplayList.Item]) -> [Float] {
        items.map {
            guard case let .effect(.opacity(opacity), _) = $0.value else {
                return -1
            }
            return opacity
        }
    }

    private func items(_ fades: [ContentFade], current: DisplayList.Item, at origin: CGPoint = .zero) -> [DisplayList.Item] {
        ContentFade.items(fades, current: [current], origin: origin, version: .init(forUpdate: ()))
    }

    @Test(arguments: [(-0.5, [1]), (0, [1]), (0.25, [0.9375, 0.4375]), (0.5, [0.75, 0.75]), (1, [1]), (1.5, [1])] as [(Double, [Float])])
    func opacitiesFollowProgress(progress: Double, expected: [Float]) {
        let current = item(x: 0)
        let result = items([fade(item(x: 0), progress: progress)], current: current)
        #expect(opacities(result) == expected)
        #expect((result.last?.identity == current.identity) == (progress > 0))
    }

    @Test
    func interruptedFadeStartsFromWhatIsVisible() {
        let first = fade(item(x: 0), progress: 0.5)
        #expect(opacities(items([first], current: item(x: 0))) == [0.75, 0.75])
        #expect(opacities(items([first, fade(item(x: 0), progress: 0)], current: item(x: 0))) == [0.75, 0.75])
        #expect(opacities(items([first, fade(item(x: 0), progress: 0.5)], current: item(x: 0))) == [0.4375, 0.4375, 0.75])
    }

    @Test
    func replacedItemsMoveWithTheContent() {
        let result = items([fade(item(x: 12), at: 10, progress: 0.5)], current: item(x: 40), at: CGPoint(x: 40, y: 5))
        #expect(result.map(\.frame.origin) == [CGPoint(x: 42, y: 5), CGPoint(x: 40, y: 0)])
    }

    @Test
    func identitiesAreUnique() {
        let shown = item(x: 0, nested: true)
        var all: [DisplayList.Identity] = []
        DisplayList(items([fade(shown, progress: 0.5), fade(shown, progress: 0.5)], current: shown)).forEachIdentity { identity, _ in
            all.append(identity)
        }
        #expect(all.count == 6)
        #expect(Set(all).count == 6)
    }
}
