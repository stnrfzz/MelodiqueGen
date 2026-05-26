import Foundation

/// Generates rhythmic event positions and durations for a melodic pattern.
struct RhythmGenerator: Sendable {

    func generateRhythm(
        parameters: GeneratorParameters,
        probabilityEngine: inout ProbabilityEngine
    ) -> [(startBeat: Double, duration: Double)] {
        let beatsPerMeasure = Double(parameters.timeSignature.beatsPerMeasure)
        let stepsPerMeasure = Int(beatsPerMeasure / parameters.stepResolution)

        var allEvents: [(startBeat: Double, duration: Double)] = []
        var globalOccupiedUntilBeat = 0.0
        var firstMeasurePattern: [(startBeat: Double, duration: Double)] = []

        for measure in 0..<parameters.measures {
            let measureOffset = Double(measure) * beatsPerMeasure
            let isFirstMeasure = (measure == 0)
            let shouldRepeat = parameters.chaos < 0.3 || (parameters.chaos < 0.6 && probabilityEngine.shouldTrigger(probability: 0.7))

            var currentMeasureEvents: [(startBeat: Double, duration: Double)] = []

            if !isFirstMeasure && shouldRepeat {
                // Apply repetition but respect globalOccupiedUntilBeat
                for event in firstMeasurePattern {
                    let newStartBeat = event.startBeat + measureOffset
                    // Use a tiny epsilon to avoid floating point precision overlaps
                    if newStartBeat >= globalOccupiedUntilBeat - 0.0001 {
                        currentMeasureEvents.append((startBeat: newStartBeat, duration: event.duration))
                        globalOccupiedUntilBeat = newStartBeat + event.duration
                    }
                }
            } else {
                // Generate fresh
                for step in 0..<stepsPerMeasure {
                    let stepBeat = measureOffset + Double(step) * parameters.stepResolution
                    
                    if stepBeat < globalOccupiedUntilBeat - 0.0001 {
                        continue
                    }
                    
                    guard probabilityEngine.shouldTrigger(probability: parameters.density) else {
                        continue
                    }
                    
                    let duration = chooseDuration(from: parameters, probabilityEngine: &probabilityEngine)
                    currentMeasureEvents.append((startBeat: stepBeat, duration: duration))
                    globalOccupiedUntilBeat = stepBeat + duration
                }
            }

            if isFirstMeasure {
                // Store relative pattern for repeating (subtract measureOffset which is 0)
                firstMeasurePattern = currentMeasureEvents
            }
            allEvents.append(contentsOf: currentMeasureEvents)
        }

        return allEvents
    }

    /// Selects a duration from the available pool, weighting based on density.
    private func chooseDuration(
        from parameters: GeneratorParameters,
        probabilityEngine: inout ProbabilityEngine
    ) -> Double {
        let durations = parameters.noteDurations.sorted()
        guard !durations.isEmpty else { return parameters.stepResolution }

        let weightedOptions: [(item: Double, weight: Double)] = durations.enumerated().map { index, dur in
            let weight: Double
            if parameters.density > 0.6 {
                // High density: prefer shorter durations (lower index = shorter = higher weight).
                weight = Double(durations.count - index)
            } else if parameters.density < 0.4 {
                // Low density: prefer longer durations.
                weight = Double(index + 1)
            } else {
                // Medium density: equal weighting.
                weight = 1.0
            }
            return (item: dur, weight: weight)
        }

        return probabilityEngine.weightedChoice(from: weightedOptions)
    }
}
