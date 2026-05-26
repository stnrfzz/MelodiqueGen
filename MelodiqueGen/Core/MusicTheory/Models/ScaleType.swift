// MARK: - ScaleType

/// Represents types of musical scales and their interval structures.
enum ScaleType: String, CaseIterable, Codable, Identifiable, Sendable {
    case major
    case naturalMinor
    case harmonicMinor
    case melodicMinor
    case pentatonicMajor
    case pentatonicMinor
    case blues
    case dorian
    case phrygian
    case lydian
    case mixolydian
    case locrian
    case chromatic

    var id: String { rawValue }

    /// The intervals that make up the scale relative to the root.
    var intervals: [Interval] {
        switch self {
        case .major:
            return [.unison, .majorSecond, .majorThird, .perfectFourth, .perfectFifth, .majorSixth, .majorSeventh]
        case .naturalMinor:
            return [.unison, .majorSecond, .minorThird, .perfectFourth, .perfectFifth, .minorSixth, .minorSeventh]
        case .harmonicMinor:
            return [.unison, .majorSecond, .minorThird, .perfectFourth, .perfectFifth, .minorSixth, .majorSeventh]
        case .melodicMinor: // Ascending form
            return [.unison, .majorSecond, .minorThird, .perfectFourth, .perfectFifth, .majorSixth, .majorSeventh]
        case .pentatonicMajor:
            return [.unison, .majorSecond, .majorThird, .perfectFifth, .majorSixth]
        case .pentatonicMinor:
            return [.unison, .minorThird, .perfectFourth, .perfectFifth, .minorSeventh]
        case .blues:
            return [.unison, .minorThird, .perfectFourth, .tritone, .perfectFifth, .minorSeventh]
        case .dorian:
            return [.unison, .majorSecond, .minorThird, .perfectFourth, .perfectFifth, .majorSixth, .minorSeventh]
        case .phrygian:
            return [.unison, .minorSecond, .minorThird, .perfectFourth, .perfectFifth, .minorSixth, .minorSeventh]
        case .lydian:
            return [.unison, .majorSecond, .majorThird, .tritone, .perfectFifth, .majorSixth, .majorSeventh]
        case .mixolydian:
            return [.unison, .majorSecond, .majorThird, .perfectFourth, .perfectFifth, .majorSixth, .minorSeventh]
        case .locrian:
            return [.unison, .minorSecond, .minorThird, .perfectFourth, .tritone, .minorSixth, .minorSeventh]
        case .chromatic:
            return [.unison, .minorSecond, .majorSecond, .minorThird, .majorThird, .perfectFourth, .tritone, .perfectFifth, .minorSixth, .majorSixth, .minorSeventh, .majorSeventh]
        }
    }

    /// Human-readable display name.
    var displayName: String {
        switch self {
        case .major: return "Major"
        case .naturalMinor: return "Natural Minor"
        case .harmonicMinor: return "Harmonic Minor"
        case .melodicMinor: return "Melodic Minor"
        case .pentatonicMajor: return "Pentatonic Major"
        case .pentatonicMinor: return "Pentatonic Minor"
        case .blues: return "Blues"
        case .dorian: return "Dorian"
        case .phrygian: return "Phrygian"
        case .lydian: return "Lydian"
        case .mixolydian: return "Mixolydian"
        case .locrian: return "Locrian"
        case .chromatic: return "Chromatic"
        }
    }

    /// Number of notes in the scale (excluding the octave).
    var noteCount: Int {
        return intervals.count
    }
}
