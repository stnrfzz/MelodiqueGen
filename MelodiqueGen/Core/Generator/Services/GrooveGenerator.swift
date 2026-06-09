import Foundation

/// The primary groove generation service. Implements deterministic drum sequencing.
struct GrooveGenerator: GrooveGenerating {
    
    func generate(with parameters: GeneratorParameters) -> GroovePattern {
        let effectiveSeed = parameters.seed ?? UInt64.random(in: 0...UInt64.max)
        var engine = ProbabilityEngine(seed: effectiveSeed)
        let rhythmGenerator = RhythmGenerator()

        let rhythmicSteps = rhythmGenerator.generateRhythm(
            parameters: parameters,
            probabilityEngine: &engine
        )

        var events: [SequenceEvent] = []
        let beatsPerMeasure = Double(parameters.beatsPerMeasure)

        for step in rhythmicSteps {
            let beatInMeasure = step.startBeat.truncatingRemainder(dividingBy: beatsPerMeasure)
            
            var drumCandidates: [(item: Int, weight: Double)] = []
            
            let isDownbeat = (beatInMeasure.truncatingRemainder(dividingBy: 1.0) == 0.0)
            let isBackbeat = (beatInMeasure == 1.0 || beatInMeasure == 3.0) 
            let isSyncopation = !isDownbeat
            
            if isBackbeat {
                drumCandidates.append((item: 38, weight: 10.0)) // Snare
                drumCandidates.append((item: 42, weight: 2.0))  // HiHat
            } else if isDownbeat {
                drumCandidates.append((item: 36, weight: 10.0)) // Kick
                drumCandidates.append((item: 42, weight: 2.0))
            } else if isSyncopation {
                drumCandidates.append((item: 42, weight: 10.0)) // HiHats
                drumCandidates.append((item: 36, weight: 1.0))  // Syncopated kick
                drumCandidates.append((item: 38, weight: 0.5))  // Ghost snare
            }
            
            if parameters.chaos > 0.5 {
                drumCandidates.append((item: 36, weight: parameters.chaos * 2.0))
                drumCandidates.append((item: 38, weight: parameters.chaos * 2.0))
                drumCandidates.append((item: 42, weight: parameters.chaos * 2.0))
            }

            let drumNote = engine.weightedChoice(from: drumCandidates)
            
            let rawVelocity = engine.gaussianRandom(
                mean: 0.8,
                stdDev: 0.1 + parameters.chaos * 0.15
            )
            let velocity = max(0.15, min(1.0, rawVelocity))
            
            let event = SequenceEvent(
                id: UUID(),
                midiNote: drumNote,
                startBeat: step.startBeat,
                duration: step.duration,
                velocity: velocity
            )
            events.append(event)
        }

        let parametersWithSeed = parametersWithEffectiveSeed(parameters, seed: effectiveSeed)
        return GroovePattern(
            id: UUID(),
            events: events,
            parameters: parametersWithSeed,
            createdAt: Date()
        )
    }

    func regenerate(pattern: GroovePattern) -> GroovePattern {
        let newSeed = SeedManager.generateSeed()
        var newParameters = pattern.parameters
        newParameters.seed = newSeed
        return generate(with: newParameters)
    }

    private func parametersWithEffectiveSeed(
        _ parameters: GeneratorParameters,
        seed: UInt64
    ) -> GeneratorParameters {
        var updated = parameters
        updated.seed = seed
        return updated
    }
}
