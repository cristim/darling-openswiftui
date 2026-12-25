// Copyright (C) 2026 Lubos Dolezel

#if canImport(CoreGraphics)
import CoreGraphics
import OpenSwiftUICore
import Testing

struct ImageOrientationDrawingTests {
    /// Every orientation must put the whole bitmap onto the view, here 2 wide and 4 tall.
    @Test(arguments: [
        (Image.Orientation.up, CGSize(width: 2, height: 4), CGPoint(x: 0, y: 0), CGPoint(x: 2, y: 0)),
        (Image.Orientation.upMirrored, CGSize(width: 2, height: 4), CGPoint(x: 2, y: 0), CGPoint(x: 0, y: 0)),
        (Image.Orientation.down, CGSize(width: 2, height: 4), CGPoint(x: 2, y: 4), CGPoint(x: 0, y: 4)),
        (Image.Orientation.downMirrored, CGSize(width: 2, height: 4), CGPoint(x: 0, y: 4), CGPoint(x: 2, y: 4)),
        (Image.Orientation.left, CGSize(width: 4, height: 2), CGPoint(x: 0, y: 4), CGPoint(x: 0, y: 0)),
        (Image.Orientation.leftMirrored, CGSize(width: 4, height: 2), CGPoint(x: 0, y: 0), CGPoint(x: 0, y: 4)),
        (Image.Orientation.right, CGSize(width: 4, height: 2), CGPoint(x: 2, y: 0), CGPoint(x: 2, y: 4)),
        (Image.Orientation.rightMirrored, CGSize(width: 4, height: 2), CGPoint(x: 2, y: 4), CGPoint(x: 2, y: 0)),
    ])
    func theBitmapCoversTheView(
        orientation: Image.Orientation,
        expectedSize: CGSize,
        expectedTopLeft: CGPoint,
        expectedTopRight: CGPoint
    ) {
        let view = CGSize(width: 2, height: 4)
        let drawing = orientation.drawing(in: view)
        #expect(drawing.bitmapSize == expectedSize)
        #expect(CGRect(origin: .zero, size: drawing.bitmapSize).applying(drawing.transform) == CGRect(origin: .zero, size: view))
        #expect(CGPoint(x: 0, y: 0).applying(drawing.transform) == expectedTopLeft)
        #expect(CGPoint(x: drawing.bitmapSize.width, y: 0).applying(drawing.transform) == expectedTopRight)
    }
}
#endif
