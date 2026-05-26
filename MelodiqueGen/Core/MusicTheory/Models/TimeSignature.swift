// MARK: - TimeSignature

/// Represents a musical time signature.
struct TimeSignature: Codable, Hashable, Sendable {
    let beatsPerMeasure: Int
    let beatUnit: Int

    static let fourFour = TimeSignature(beatsPerMeasure: 4, beatUnit: 4)
    static let threeFour = TimeSignature(beatsPerMeasure: 3, beatUnit: 4)
    static let sixEight = TimeSignature(beatsPerMeasure: 6, beatUnit: 8)
}
