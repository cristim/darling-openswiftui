// Diagnostic logging helper (temporary, not for upstream PR).

import Foundation
import OpenAttributeGraphShims
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

private final class OSUIDiagState: @unchecked Sendable {
    let lock = NSLock()
    let start = CFAbsoluteTimeGetCurrent()
    var counts: [String: Int] = [:]
    var detailHost: ObjectIdentifier?
}

private let osuiDiagState = OSUIDiagState()

package var osuiDiagDetailHost: ObjectIdentifier? {
    get {
        osuiDiagState.lock.lock()
        defer { osuiDiagState.lock.unlock() }
        return osuiDiagState.detailHost
    }
    set {
        osuiDiagState.lock.lock()
        osuiDiagState.detailHost = newValue
        osuiDiagState.lock.unlock()
    }
}

package func osuiDiagCurrentHostID() -> ObjectIdentifier? {
    let graph: Graph
    if let currentAttribute = AnyAttribute.current {
        graph = currentAttribute.graph
    } else if let currentSubgraph = Subgraph.current {
        graph = currentSubgraph.graph
    } else {
        return nil
    }
    return ObjectIdentifier(graph.graphHost())
}

package func osuiDiagIsDetail() -> Bool {
    guard let detail = osuiDiagDetailHost else { return false }
    return osuiDiagCurrentHostID() == detail
}

package func osuiDiagIsHostDetail(_ host: GraphHost?) -> Bool {
    guard let host, let detail = osuiDiagDetailHost else { return false }
    return ObjectIdentifier(host) == detail
}

package func osuiDiagLog(_ category: String, _ message: String, limit: Int = 80) {
    osuiDiagState.lock.lock()
    let n = osuiDiagState.counts[category, default: 0] + 1
    osuiDiagState.counts[category] = n
    let elapsed = CFAbsoluteTimeGetCurrent() - osuiDiagState.start
    osuiDiagState.lock.unlock()
    if n <= limit {
        let line = String(format: "OSUI-DIAG [+%.3fs] %@ #%d %@\n", elapsed, category, n, message)
        fputs(line, stderr)
        fflush(stderr)
    } else if n == limit + 1 {
        let line = String(format: "OSUI-DIAG [+%.3fs] %@ CAP(%d)\n", elapsed, category, limit)
        fputs(line, stderr)
        fflush(stderr)
    }
}
