import Foundation

/// Represents a completely generated musical pattern.
struct MelodicPattern: Identifiable, Sendable, Codable {
    let id: UUID
    let events: [SequenceEvent]
    let parameters: GeneratorParameters
    let createdAt: Date
    
    /// Total length of the sequence in beats.
    var totalBeats: Double {
        return Double(parameters.measures) * Double(parameters.timeSignature.beatsPerMeasure)
    }
    
    /// The lowest and highest MIDI note values found in the pattern.
    var noteRange: ClosedRange<Int>? {
        guard let minEvent = events.min(by: { $0.note.midiNoteNumber < $1.note.midiNoteNumber }),
              let maxEvent = events.max(by: { $0.note.midiNoteNumber < $1.note.midiNoteNumber }) else {
            return nil
        }
        return minEvent.note.midiNoteNumber...maxEvent.note.midiNoteNumber
    }
    
    /// Returns a new pattern with events sorted chronologically by startBeat.
    func sorted() -> MelodicPattern {
        let sortedEvents = events.sorted { $0.startBeat < $1.startBeat }
        return MelodicPattern(
            id: id,
            events: sortedEvents,
            parameters: parameters,
            createdAt: createdAt
        )
    }
}
