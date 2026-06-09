import Foundation

/// Defines the parameters used to control the generative drum sequencer.
struct GeneratorParameters: Sendable, Codable, Hashable {
    /// Tempo in Beats Per Minute (range: 40...240).
    var bpm: Double = 120.0
    
    /// Number of measures to generate (range: 1...16).
    var measures: Int = 4
    
    /// Probability of a note existing in each step (0.0...1.0).
    var density: Double = 0.5
    
    /// How random vs structured the generation should be (0.0...1.0).
    var chaos: Double = 0.3
    
    /// Possible durations for notes, in beats.
    var noteDurations: [Double] = [0.25, 0.5, 1.0]
    
    /// The temporal resolution of generation steps, in beats (default: 0.25 = 16th note).
    var stepResolution: Double = 0.25
    
    /// Random seed for deterministic generation. If nil, generation is fully random.
    var seed: UInt64? = nil
    
    /// Musical meter of the sequence.
    var beatsPerMeasure: Int = 4
    
    // MARK: - Presets
    
    static let ambient = GeneratorParameters(
        bpm: 72.0,
        measures: 4,
        density: 0.3,
        chaos: 0.15,
        noteDurations: [0.5, 1.0, 2.0],
        stepResolution: 0.25,
        seed: nil,
        beatsPerMeasure: 4
    )
    
    static let rhythmic = GeneratorParameters(
        bpm: 128.0,
        measures: 4,
        density: 0.75,
        chaos: 0.4,
        noteDurations: [0.25, 0.5],
        stepResolution: 0.25,
        seed: nil,
        beatsPerMeasure: 4
    )
    
    static let minimal = GeneratorParameters(
        bpm: 90.0,
        measures: 4,
        density: 0.2,
        chaos: 0.1,
        noteDurations: [1.0, 2.0],
        stepResolution: 0.25,
        seed: nil,
        beatsPerMeasure: 4
    )
    
    static let chaotic = GeneratorParameters(
        bpm: 140.0,
        measures: 4,
        density: 0.85,
        chaos: 0.9,
        noteDurations: [0.25, 0.5, 1.0],
        stepResolution: 0.25,
        seed: nil,
        beatsPerMeasure: 4
    )
}
