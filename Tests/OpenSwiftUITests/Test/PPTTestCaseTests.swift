//
//  PPTTestCaseTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
#endif
@testable import OpenSwiftUI
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct PPTTestCaseTests {
    @Test
    @available(OpenSwiftUI_v3_0, *)
    func nameEqualityAndHashing() {
        let a = PPTTestCase.Name("ScrollFeed")
        let b = PPTTestCase.Name("ScrollFeed")
        let c = PPTTestCase.Name("Launch")
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
        #expect(a != c)
        #expect(a.rawValue == "ScrollFeed")
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func scrollModeEqualityAndHashing() {
        let single = PPTTestCase.ScrollMode.singlePass
        let osc = PPTTestCase.ScrollMode.oscillate
        #expect(single == .singlePass)
        #expect(osc == .oscillate)
        #expect(single != osc)
        let set: Set<PPTTestCase.ScrollMode> = [single, osc, .singlePass]
        #expect(set.count == 2)
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func lifecycleAndFailureTransitions() {
        let testCase = PPTTestCase(name: PPTTestCase.Name("Transition"))
        #expect(!testCase.state.isStarted)
        #expect(!testCase.state.isFinished)
        #expect(!testCase.state.hasFailed)
        #expect(testCase.state.failureReason == nil)

        testCase.startTest()
        #expect(testCase.state.isStarted)
        #expect(!testCase.state.isFinished)

        testCase.finishTest()
        #expect(testCase.state.isFinished)

        let failedDefault = PPTTestCase(name: PPTTestCase.Name("FailDefault"))
        failedDefault.failTest()
        #expect(failedDefault.state.hasFailed)
        #expect(failedDefault.state.failureReason == nil)

        let failedWithReason = PPTTestCase(name: PPTTestCase.Name("FailReason"))
        failedWithReason.failTest(reason: "timeout")
        #expect(failedWithReason.state.hasFailed)
        #expect(failedWithReason.state.failureReason == "timeout")
    }

    @Test
    @available(OpenSwiftUI_v3_0, *)
    func onTestModifierPreservesContentNameHandlerAndViewListCount() throws {
        var invokedName: PPTTestCase.Name?
        let name = PPTTestCase.Name("FeedPPT")
        let modified = Text("Feed").onTest(name) { testCase in
            invokedName = testCase.name
            testCase.startTest()
            testCase.finishTest()
        }
        let mod = try #require(modified as? ModifiedContent<Text, OnTestModifier>)
        #expect(mod.content == Text("Feed"))
        #expect(mod.modifier.name == name)

        let testCase = PPTTestCase(name: mod.modifier.name)
        mod.modifier.handler(testCase)
        #expect(invokedName == name)
        #expect(testCase.state.isStarted)
        #expect(testCase.state.isFinished)

        let countInputs = _ViewListCountInputs(.init(.invalid))
        #expect(OnTestModifier._viewListCount(inputs: countInputs) { _ in 3 } == 3)
        #expect(OnTestModifier._viewListCount(inputs: countInputs) { _ in nil } == nil)
    }

    #if os(macOS)
    @Test
    @available(OpenSwiftUI_v3_0, *)
    func hostedOnTestRendersContentAndScrollTestRecordsModes() throws {
        final class ProxyBox {
            var proxy: ScrollViewProxy?
        }

        let box = ProxyBox()
        let content = ScrollViewReader { proxy in
            let _ = { box.proxy = proxy }()
            Color.clear.frame(width: 40, height: 40)
        }.onTest(PPTTestCase.Name("ScrollHosted")) { _ in }

        let frame = CGRect(x: 0, y: 0, width: 40, height: 40)
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: content)
        host.frame = frame
        window.contentView = host
        defer { window.close() }
        host.layoutSubtreeIfNeeded()

        let proxy = try #require(box.proxy)
        let testCase = PPTTestCase(name: PPTTestCase.Name("ScrollHosted"))
        testCase.performScrollTest(proxy)
        testCase.performScrollTest(proxy, scrollMode: .oscillate)
        testCase.performScrollTest(proxy, scrollMode: .singlePass)
        #expect(testCase.state.scrollModes == [.singlePass, .oscillate, .singlePass])
    }
    #endif
}
