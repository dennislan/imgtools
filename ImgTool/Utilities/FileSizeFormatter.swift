import Foundation

/// Utility for formatting byte counts into human-readable strings.
enum FileSizeFormatter {
    /// Format bytes into a human-readable string (e.g., "1.5 MB").
    static func format(_ bytes: Int64) -> String {
        guard bytes >= 0 else { return "0 B" }
        let units = ["B", "KB", "MB", "GB"]
        var value = Double(bytes)
        var index = 0
        while value >= 1024 && index < units.count - 1 {
            value /= 1024
            index += 1
        }
        if index == 0 {
            return "\(Int(value)) \(units[index])"
        }
        return String(format: "%.1f %@", value, units[index])
    }

    /// Format bytes into a string with compact notation (e.g., "1.5M").
    static func formatCompact(_ bytes: Int64) -> String {
        guard bytes >= 0 else { return "0B" }
        let units = ["B", "KB", "MB", "GB"]
        var value = Double(bytes)
        var index = 0
        while value >= 1024 && index < units.count - 1 {
            value /= 1024
            index += 1
        }
        if index == 0 {
            return "\(Int(value))\(units[index])"
        }
        return String(format: "%.1f%@", value, units[index])
    }
}
