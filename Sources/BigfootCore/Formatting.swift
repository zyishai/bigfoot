import Foundation

public extension UInt64 {
    /// A size such as "3.3 GB" or "620 MB". Switches to gigabytes at 1,000 MB to stay short enough for the panel.
    var memorySize: String {
        let megabytes = Int((Double(self) / Double(1 << 20)).rounded())
        guard megabytes >= 1000 else { return "\(megabytes) MB" }
        return (Double(self) / Double(1 << 30)).formatted(.number.precision(.fractionLength(1))) + " GB"
    }
}

public extension Double {
    /// A 0 to 1 fraction as a whole percentage, such as "11%".
    var wholePercent: String {
        formatted(.percent.precision(.fractionLength(0)))
    }
}
