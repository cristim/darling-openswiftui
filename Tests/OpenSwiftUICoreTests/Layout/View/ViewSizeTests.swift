// Copyright (C) 2026 Darling contributors

import Foundation
@testable import OpenSwiftUICore
import Testing

struct ViewSizeTests {
    private let size = CGSize(width: 10, height: 20)

    @Test(arguments: [30, nil] as [CGFloat?], [40, nil] as [CGFloat?])
    func aCacheFindsASizeAgain(width: CGFloat?, height: CGFloat?) {
        var cache = Cache3<ViewSize, Int>()
        var calls = 0
        for _ in 0 ..< 3 {
            _ = cache.get(ViewSize(size, proposal: _ProposedSize(width: width, height: height))) {
                calls += 1
                return calls
            }
        }
        #expect(calls == 1)
    }

    @Test
    func sizesWithDifferentProposalsAreDifferent() {
        let proposals = [
            _ProposedSize(width: 30, height: 40),
            _ProposedSize(width: 30, height: nil),
            _ProposedSize(width: nil, height: 40),
            _ProposedSize(width: nil, height: nil),
        ]
        for (i, a) in proposals.enumerated() {
            for (j, b) in proposals.enumerated() {
                #expect((ViewSize(size, proposal: a) == ViewSize(size, proposal: b)) == (i == j))
            }
            #expect(ViewSize(size, proposal: a) != ViewSize(CGSize(width: 10, height: 21), proposal: a))
        }
    }
}
