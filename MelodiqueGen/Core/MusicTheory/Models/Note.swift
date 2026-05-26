import Foundation

// MARK: - NoteName

/// Represents the 12 chromatic pitches.
enum NoteName: Int, CaseIterable, Comparable, Codable, Hashable, Sendable {
    case C = 0
    case CSharp = 1
    case D = 2
    case DSharp = 3
    case E = 4
    case F = 5
    case FSharp = 6
    case G = 7
    case GSharp = 8
    case A = 9
    case ASharp = 10
    case B = 11

    /// Human-readable display name.
    var displayName: String {
        switch self {
        case .C: return "C"
        case .CSharp: return "C♯"
        case .D: return "D"
        case .DSharp: return "D♯"
        case .E: return "E"
        case .F: return "F"
        case .FSharp: return "F♯"
        case .G: return "G"
        case .GSharp: return "G♯"
        case .A: return "A"
        case .ASharp: return "A♯"
        case .B: return "B"
        }
    }

    static func < (lhs: NoteName, rhs: NoteName) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Note

/// Represents a musical note with a pitch class and octave.
struct Note: Identifiable, Hashable, Codable, Comparable, Sendable {
    let name: NoteName
    
    /// The octave of the note (e.g., 4 for C4).
    let octave: Int

    var id: Int { midiNoteNumber }

    /// Standard MIDI note number (C4 = 60).
    var midiNoteNumber: Int {
        return (octave + 1) * 12 + name.rawValue
    }

    /// Frequency in Hz, using A4 = 440 Hz standard tuning.
    var frequency: Double {
        return 440.0 * pow(2.0, Double(midiNoteNumber - 69) / 12.0)
    }

    /// Creates a Note from a MIDI note number.
    /// - Parameter midiNoteNumber: The MIDI note number (0...127).
    init(midiNoteNumber: Int) {
        let noteValue = ((midiNoteNumber % 12) + 12) % 12
        self.name = NoteName(rawValue: noteValue) ?? .C
        self.octave = (midiNoteNumber / 12) - 1
    }

    /// Creates a Note with a specific name and octave.
    init(name: NoteName, octave: Int) {
        self.name = name
        self.octave = octave
    }

    static func < (lhs: Note, rhs: Note) -> Bool {
        return lhs.midiNoteNumber < rhs.midiNoteNumber
    }
}
