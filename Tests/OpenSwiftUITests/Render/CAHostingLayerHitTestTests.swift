//
//  CAHostingLayerHitTestTests.swift
//  OpenSwiftUITests

#if os(macOS)
import CoreGraphics
import Foundation
import OpenSwiftUI
@_spi(ForUIKitOnly)
@_spi(ForAppKitOnly)
import OpenSwiftUICore
import OpenSwiftUITestsSupport
import QuartzCore
import Testing

@MainActor
@Suite(.tags(.aigc))
struct CAHostingLayerHitTestTests {
    @Test
    func spacerReturnsNil() {
        let layer = CAHostingLayer(rootView: Spacer())
        layer.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        layer._renderForTest(interval: 0)

        #expect(layer.hitTest(CGPoint(x: 50, y: 50)) == nil)
    }

    @Test
    func tapGestureAndContentShapeReturnSelf() {
        let root = VStack(spacing: 0) {
            Color.red
                .frame(width: 100, height: 50)
                .onTapGesture {}
            Spacer()
                .frame(width: 100, height: 50)
                .contentShape(Rectangle())
        }
        let layer = CAHostingLayer(rootView: root)
        layer.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        layer._renderForTest(interval: 0)

        #expect(layer.hitTest(CGPoint(x: 50, y: 25)) === layer)
        #expect(layer.hitTest(CGPoint(x: 50, y: 75)) === layer)
        #expect(layer.hitTest(CGPoint(x: 150, y: 50)) == nil)
    }

    @Test
    func allowsHitTestingFalseReturnsNil() {
        let root = Color.red
            .frame(width: 100, height: 100)
            .allowsHitTesting(false)
        let layer = CAHostingLayer(rootView: root)
        layer.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        layer._renderForTest(interval: 0)

        #expect(layer.hitTest(CGPoint(x: 50, y: 50)) == nil)
    }

    @Test
    func hiddenOrZeroOpacityLayerReturnsNil() {
        let root = Color.red.frame(width: 100, height: 100).onTapGesture {}
        let layer = CAHostingLayer(rootView: root)
        layer.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        layer._renderForTest(interval: 0)

        layer.isHidden = true
        #expect(layer.hitTest(CGPoint(x: 50, y: 50)) == nil)
        layer.isHidden = false
        layer.opacity = 0
        #expect(layer.hitTest(CGPoint(x: 50, y: 50)) == nil)
        layer.opacity = 1
        #expect(layer.hitTest(CGPoint(x: 50, y: 50)) === layer)
    }

    @Test
    func convertsFromSuperlayerCoordinates() {
        let parent = CALayer()
        parent.frame = CGRect(x: 0, y: 0, width: 200, height: 200)
        let layer = CAHostingLayer(rootView: Color.red.frame(width: 100, height: 100).onTapGesture {})
        layer.frame = CGRect(x: 50, y: 60, width: 100, height: 100)
        parent.addSublayer(layer)
        layer._renderForTest(interval: 0)

        #expect(layer.hitTest(CGPoint(x: 20, y: 20)) == nil)
        #expect(layer.hitTest(CGPoint(x: 100, y: 110)) === layer)
    }

    @Test
    func hitTestBeforeFirstLayoutInstantiatesGraph() {
        let layer = CAHostingLayer(rootView: Color.red.frame(width: 100, height: 100).onTapGesture {})
        layer.frame = CGRect(x: 0, y: 0, width: 100, height: 100)

        #expect(layer.hitTest(CGPoint(x: 50, y: 50)) === layer)
    }
}
#endif
