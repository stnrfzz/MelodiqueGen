import Foundation

/// Utility for note and frequency conversions.
struct NoteMapper: Sendable {
    
    /// Converts a MIDI note number to its corresponding frequency in Hz.
    static func midiToFrequency(_ midiNote: Int) -> Double {
        return 440.0 * pow(2.0, Double(midiNote - 69) / 12.0)
    }
    
    /// Converts a frequency in Hz to the nearest MIDI note number.
    static func frequencyToMidi(_ frequency: Double) -> Int {
        return Int(round(69.0 + 12.0 * log2(frequency / 440.0)))
    }
    
    /// Returns a string representation of the note (e.g., "C♯4").
    static func noteToString(_ note: Note) -> String {
        return "\(note.name.displayName)\(note.octave)"
    }
    
    /// Returns the absolute interval in semitones between two notes.
    static func intervalBetween(_ note1: Note, _ note2: Note) -> Int {
        return abs(note1.midiNoteNumber - note2.midiNoteNumber)
    }
}
