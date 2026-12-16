import Foundation
import Testing
@testable import BigfootCore

private let megabyte = 1_048_576.0

private func gigabytes(_ value: Double) -> String {
    value.formatted(.number.precision(.fractionLength(1))) + " GB"
}

@Test(arguments: [
    (620.0, "620 MB"),
    (999.4, "999 MB"),
    (999.6, gigabytes(1)),
    (1011.0, gigabytes(1)),
    (3380.0, gigabytes(3.3)),
])
func keepsSizesShort(megabytes: Double, expected: String) {
    #expect(UInt64(megabytes * megabyte).memorySize == expected)
}

@Test func showsSharesAsWholePercentages() {
    #expect(0.114.wholePercent == 0.11.formatted(.percent))
}
