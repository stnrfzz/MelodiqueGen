import Foundation

/// Manages seed generation, encoding and decoding for reproducible patterns.
struct SeedManager: Sendable {

    /// Generates a new random seed.
    static func generateSeed() -> UInt64 {
        return UInt64.random(in: 0...UInt64.max)
    }

    /// Encodes a seed as a zero-padded 16-character uppercase hex string.
    static func encodeSeed(_ seed: UInt64) -> String {
        let hex = String(seed, radix: 16, uppercase: true)
        return String(repeating: "0", count: 16 - hex.count) + hex
    }

    /// Decodes a hex seed string back to a UInt64. Returns nil if the string is invalid.
    static func decodeSeed(_ string: String) -> UInt64? {
        return UInt64(string, radix: 16)
    }
}
