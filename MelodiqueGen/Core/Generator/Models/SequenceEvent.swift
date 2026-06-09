import Foundation

/// Represents a single musical event (note) in a sequence.
struct SequenceEvent: Identifiable, Sendable, Codable, Hashable {
    let id: UUID
    let midiNote: Int
    
    /// Temporal position in beats (e.g., 0.0, 0.5, 1.0, 1.25).
    let startBeat: Double
    
    /// Duration in beats (e.g., 0.25=16th, 0.5=8th, 1.0=quarter).
    let duration: Double
    
    /// Note intensity (0.0 to 1.0).
    let velocity: Double
    
    /// The ending temporal position of the note in beats.
    var endBeat: Double {
        return startBeat + duration
    }
}
