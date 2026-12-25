// Copyright (C) 2026 Lubos Dolezel

#if canImport(CoreGraphics)
import CoreGraphics
@testable import OpenSwiftUICore
import Testing

struct ShapeLayerPathTests {
    @Test(arguments: [
        CGRect(x: 0, y: 0, width: 5, height: 5),
        CGRect(x: -15, y: -5, width: 5, height: 5),
        CGRect(x: 30, y: 10, width: 5, height: 5),
        CGRect(x: 30, y: 0, width: 5, height: 5),
        CGRect(x: 0, y: 10, width: 5, height: 5),
    ])
    func thePathMovesToTheOriginOfItsLayer(bounds: CGRect) {
        let path = ShapeLayerHelper.layerPath(Path(bounds), in: bounds)
        #expect(path.boundingRect == CGRect(x: 0, y: 0, width: 5, height: 5))
    }
}
#endif
