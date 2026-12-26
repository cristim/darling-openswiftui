// Copyright (C) 2026 Lubos Dolezel

package import OpenCoreGraphicsShims

/// Where the lines of a lazy container are along its main axis, although only a few of them were ever measured.
package struct LazyLines {
    /// A measured line. The gap is the distance to the line before it, or `nil` if that one was not measured with it.
    package struct Measurement {
        package var extent: CGFloat
        package var gap: CGFloat?

        package init(extent: CGFloat, gap: CGFloat?) {
            self.extent = extent
            self.gap = gap
        }
    }

    private struct Line {
        var extent: CGFloat = 0
        var gap: CGFloat
        var isMeasured = false
        var hasMeasuredGap = false
    }

    private let defaultGap: CGFloat
    private var lines: [Line] = []
    private var firstVisible = 0
    /// The start of each line, and one more: where a line after the last one would start without a gap.
    private var starts: [CGFloat] = [0]

    package init(defaultGap: CGFloat) {
        self.defaultGap = defaultGap
    }

    package var count: Int { lines.count }

    package var totalExtent: CGFloat { starts[count] }

    package func start(of line: Int) -> CGFloat { starts[line] }

    package func extent(of line: Int) -> CGFloat { lines[line].extent }

    /// Takes over the number of lines and what was measured.
    ///
    /// The lines and gaps that were never measured get the average of the others. Those before the first visible line keep what
    /// they had, so that what is on screen stays in place.
    package mutating func update(count: Int, measured: [Int: Measurement]) {
        if count < lines.count {
            lines.removeLast(lines.count - count)
            firstVisible = min(firstVisible, count)
        }
        while lines.count < count {
            lines.append(Line(gap: defaultGap))
        }
        for (index, measurement) in measured where index < count {
            lines[index].extent = finite(measurement.extent)
            lines[index].isMeasured = true
            if let gap = measurement.gap {
                lines[index].gap = finite(gap)
                lines[index].hasMeasuredGap = true
            }
        }
        let extent = average(of: lines.lazy.filter(\.isMeasured).map(\.extent)) ?? 0
        let gap = average(of: lines.lazy.filter(\.hasMeasuredGap).map(\.gap)) ?? defaultGap
        for index in firstVisible ..< count {
            if !lines[index].isMeasured { lines[index].extent = extent }
            if !lines[index].hasMeasuredGap { lines[index].gap = gap }
        }
        starts = [0]
        starts.reserveCapacity(count + 1)
        for index in lines.indices {
            // The gap before a line is part of the start, so it is not known at the end of the one before.
            let gap = index + 1 < count ? lines[index + 1].gap : 0
            starts.append(starts[index] + lines[index].extent + gap)
        }
    }

    private func average(of values: some Sequence<CGFloat>) -> CGFloat? {
        var sum: CGFloat = 0, count = 0
        for value in values {
            sum += value
            count += 1
        }
        return count == 0 ? nil : sum / CGFloat(count)
    }

    private func finite(_ value: CGFloat) -> CGFloat {
        value.isFinite ? value : 0
    }

    /// The lines to make for the visible part of the main axis: those in it and one more. A container out of sight
    /// has its first two, which tell its size.
    package mutating func window(visible: Range<CGFloat>) -> Range<Int> {
        guard lines.contains(where: \.isMeasured), !visible.isEmpty,
              visible.upperBound > 0, visible.lowerBound < totalExtent else {
            return 0 ..< min(2, count)
        }
        let first = firstLine { starts[$0] + lines[$0].extent > visible.lowerBound }
        let end = firstLine { starts[$0] >= visible.upperBound }
        firstVisible = first
        return first ..< max(first, min(count, end + 1))
    }

    /// The lines are in order, so each condition holds from some line on.
    private func firstLine(where isPast: (Int) -> Bool) -> Int {
        var low = 0, high = count
        while low < high {
            let middle = (low + high) / 2
            if isPast(middle) { high = middle } else { low = middle + 1 }
        }
        return low
    }
}
