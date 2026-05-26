import Foundation

/// Defines the parameters used to control the generative melodic sequencer.
struct GeneratorParameters: Sendable, Codable, Hashable {
    var scale: Scale
    
    /// Tempo in Beats Per Minute (range: 40...240).
    var bpm: Double = 120.0
    
    /// Number of measures to generate (range: 1...16).
    var measures: Int = 4
    
    /// Probability of a note existing in each step (0.0...1.0).
    var density: Double = 0.5
    
    /// How random vs structured the generation should be (0.0...1.0).
    var chaos: Double = 0.3
    
    /// The valid range of octaves for the generated notes.
    var octaveRange: ClosedRange<Int> = 3...5
    
    /// Possible durations for notes, in beats.
    var noteDurations: [Double] = [0.25, 0.5, 1.0]
    
    /// The temporal resolution of generation steps, in beats (default: 0.25 = 16th note).
    var stepResolution: Double = 0.25
    
    /// Random seed for deterministic generation. If nil, generation is fully random.
    var seed: UInt64? = nil
    
    /// Musical meter of the sequence.
    var timeSignature: TimeSignature = .fourFour
    
    // MARK: - Presets
    
    static let ambient = GeneratorParameters(
        scale: Scale(root: .C, type: .major),
        bpm: 72.0,
        measures: 4,
        density: 0.3,
        chaos: 0.15,
        octaveRange: 3...5,
        noteDurations: [0.5, 1.0, 2.0],
        stepResolution: 0.25,
        seed: nil,
        timeSignature: .fourFour
    )
    
    static let rhythmic = GeneratorParameters(
        scale: Scale(root: .C, type: .pentatonicMinor),
        bpm: 128.0,
        measures: 4,
        density: 0.75,
        chaos: 0.4,
        octaveRange: 3...4,
        noteDurations: [0.25, 0.5],
        stepResolution: 0.25,
        seed: nil,
        timeSignature: .fourFour
    )
    
    static let minimal = GeneratorParameters(
        scale: Scale(root: .C, type: .major),
        bpm: 90.0,
        measures: 4,
        density: 0.2,
        chaos: 0.1,
        octaveRange: 4...5,
        noteDurations: [1.0, 2.0],
        stepResolution: 0.25,
        seed: nil,
        timeSignature: .fourFour
    )
    
    static let chaotic = GeneratorParameters(
        scale: Scale(root: .C, type: .chromatic),
        bpm: 140.0,
        measures: 4,
        density: 0.85,
        chaos: 0.9,
        octaveRange: 2...6,
        noteDurations: [0.25, 0.5, 1.0],
        stepResolution: 0.25,
        seed: nil,
        timeSignature: .fourFour
    )
}
