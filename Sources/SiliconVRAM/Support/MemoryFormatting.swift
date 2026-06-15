import Foundation

enum MemoryFormatting {
    static func gibibytes(fromMB megabytes: Int, fractionDigits: Int = 0) -> String {
        let value = Double(megabytes) / 1_024
        return value.formatted(
            .number
                .precision(.fractionLength(fractionDigits))
        ) + " GB"
    }
}
