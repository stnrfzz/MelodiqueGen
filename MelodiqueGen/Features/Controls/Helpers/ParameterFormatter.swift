import Foundation

struct ParameterFormatter {
    static func formatBPM(_ value: Double) -> String {
        return String(format: "%.0f BPM", value)
    }
    
    static func formatPercentage(_ value: Double) -> String {
        return String(format: "%.0f%%", value * 100)
    }
    
    static func formatSeconds(_ value: Double) -> String {
        return String(format: "%.2fs", value)
    }
    
    static func formatOctaveRange(_ range: ClosedRange<Int>) -> String {
        return "C\(range.lowerBound) - C\(range.upperBound)"
    }
}
