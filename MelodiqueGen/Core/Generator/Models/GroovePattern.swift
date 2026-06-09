import Foundation

/// Represents a completely generated musical pattern.
struct GroovePattern: Identifiable, Sendable, Codable {
    let id: UUID
    let events: [SequenceEvent]
    let parameters: GeneratorParameters
    let createdAt: Date
    
    /// Total length of the sequence in beats.
    var totalBeats: Double {
        return Double(parameters.measures) * Double(parameters.beatsPerMeasure)
    }
    
    /// The lowest and highest MIDI note values found in the pattern.
    var noteRange: ClosedRange<Int>? {
        guard let minEvent = events.min(by: { $0.midiNote < $1.midiNote }),
              let maxEvent = events.max(by: { $0.midiNote < $1.midiNote }) else {
            return nil
        }
        return minEvent.midiNote...maxEvent.midiNote
    }
    
    /// Returns a new pattern with events sorted chronologically by startBeat.
    func sorted() -> GroovePattern {
        let sortedEvents = events.sorted { $0.startBeat < $1.startBeat }
        return GroovePattern(
            id: id,
            events: sortedEvents,
            parameters: parameters,
            createdAt: createdAt
        )
    }
}
