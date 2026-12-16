import Foundation

extension UInt64 {
    /// Gigabytes as Activity Monitor counts them, such as "3.3 GB".
    var gigabytes: String {
        let value = Double(self) / Double(1 << 30)
        return value.formatted(.number.precision(.fractionLength(1))) + " GB"
    }
}

extension Double {
    /// A 0 to 1 fraction as a whole percentage, such as "11%".
    var wholePercent: String {
        formatted(.percent.precision(.fractionLength(0)))
    }
}
