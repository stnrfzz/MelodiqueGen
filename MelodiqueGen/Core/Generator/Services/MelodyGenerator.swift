import Foundation

/// The primary melody generation service. Implements deterministic melodic sequencing.
struct MelodyGenerator: MelodyGenerating {
    let scaleProvider: ScaleProviding

    init(scaleProvider: ScaleProviding = ScaleProvider()) {
        self.scaleProvider = scaleProvider
    }

    func generate(with parameters: GeneratorParameters) -> MelodicPattern {
        // 1. Resolve seed (use provided or pick a new random one).
        let effectiveSeed = parameters.seed ?? UInt64.random(in: 0...UInt64.max)
        var engine = ProbabilityEngine(seed: effectiveSeed)
        let rhythmGenerator = RhythmGenerator()

        // 2. Generate rhythmic scaffold.
        let rhythmicSteps = rhythmGenerator.generateRhythm(
            parameters: parameters,
            probabilityEngine: &engine
        )

        // 3. Obtain the pool of valid notes for the current scale and octave range.
        let scale = parameters.scale
        let lowNote = Note(name: scale.root, octave: parameters.octaveRange.lowerBound)
        let highNote = Note(name: .B, octave: parameters.octaveRange.upperBound)
        let availableNotes = scaleProvider.notesInRange(
            scale: scale,
            lowNote: lowNote,
            highNote: highNote
        )

        guard !availableNotes.isEmpty else {
            // Safety: return empty pattern if no notes are available.
            let parametersWithSeed = parametersWithEffectiveSeed(parameters, seed: effectiveSeed)
            return MelodicPattern(
                id: UUID(),
                events: [],
                parameters: parametersWithSeed,
                createdAt: Date()
            )
        }

        // 4. Select a starting note near the center of the available range (median).
        let startIndex = availableNotes.count / 2
        var currentIndex = startIndex
        var recentNotes: [Int] = [] // Track indices to detect repetition.

        let beatsPerMeasure = Double(parameters.timeSignature.beatsPerMeasure)

        // 5. Assign a note to each rhythmic step.
        var events: [SequenceEvent] = []
        for step in rhythmicSteps {
            // --- Tonic weight bias ---
            let beatInMeasure = step.startBeat.truncatingRemainder(dividingBy: beatsPerMeasure)
            let isDownbeat = beatInMeasure < parameters.stepResolution / 2.0
            let tonicWeight = isDownbeat ? max(1.0, 5.0 * (1.0 - parameters.chaos)) : 1.0

            // --- Find tonic index in available notes for potential bias ---
            let tonicIndex = availableNotes.firstIndex(where: { $0.name == scale.root }) ?? startIndex

            // --- Determine candidate note index based on chaos ---
            let maxStep: Int
            if parameters.chaos < 0.3 {
                maxStep = 1
            } else if parameters.chaos < 0.7 {
                maxStep = 4
            } else {
                maxStep = availableNotes.count - 1
            }

            // Build weighted candidate list.
            var candidates: [(item: Int, weight: Double)] = []

            if isDownbeat && tonicWeight > 1.0 {
                candidates.append((item: tonicIndex, weight: tonicWeight))
            }

            // Add motion candidates within the allowed step range.
            for offset in -maxStep...maxStep where offset != 0 {
                let candidate = max(0, min(availableNotes.count - 1, currentIndex + offset))
                candidates.append((item: candidate, weight: 1.0))
            }
            // Also allow staying on the same note at low chaos.
            if parameters.chaos < 0.4 {
                candidates.append((item: currentIndex, weight: 0.5))
            }

            // Merge duplicates by summing weights.
            var merged: [Int: Double] = [:]
            for c in candidates {
                merged[c.item, default: 0.0] += c.weight
            }

            var weightedCandidates = merged.map { (item: $0.key, weight: $0.value) }
            // Ensure determinism by sorting after dictionary extraction
            weightedCandidates.sort { $0.item < $1.item }

            // --- Anti-repetition: penalise index if last 3 notes were the same ---
            if recentNotes.count >= 3,
               recentNotes.suffix(3).allSatisfy({ $0 == currentIndex }) {
                // Remove current index from candidates or severely downweight.
                weightedCandidates = weightedCandidates.filter { $0.item != currentIndex }
                if weightedCandidates.isEmpty {
                    // Edge case: pick any neighbour.
                    let fallback = currentIndex == 0 ? 1 : currentIndex - 1
                    weightedCandidates = [(item: fallback, weight: 1.0)]
                }
            }

            let nextIndex = engine.weightedChoice(from: weightedCandidates)
            currentIndex = max(0, min(availableNotes.count - 1, nextIndex))

            // --- Velocity via Gaussian, clamped to 0.15...1.0 ---
            let rawVelocity = engine.gaussianRandom(
                mean: 0.7,
                stdDev: 0.1 + parameters.chaos * 0.15
            )
            let velocity = max(0.15, min(1.0, rawVelocity))

            let event = SequenceEvent(
                id: UUID(),
                note: availableNotes[currentIndex],
                startBeat: step.startBeat,
                duration: step.duration,
                velocity: velocity
            )
            events.append(event)

            // Update recent notes tracker.
            recentNotes.append(currentIndex)
            if recentNotes.count > 3 {
                recentNotes.removeFirst()
            }
        }

        // 6. Store the effective seed in parameters for reproducibility.
        let parametersWithSeed = parametersWithEffectiveSeed(parameters, seed: effectiveSeed)
        return MelodicPattern(
            id: UUID(),
            events: events,
            parameters: parametersWithSeed,
            createdAt: Date()
        )
    }

    func regenerate(pattern: MelodicPattern) -> MelodicPattern {
        let newSeed = SeedManager.generateSeed()
        var newParameters = pattern.parameters
        newParameters.seed = newSeed
        return generate(with: newParameters)
    }

    // MARK: - Private helpers

    private func parametersWithEffectiveSeed(
        _ parameters: GeneratorParameters,
        seed: UInt64
    ) -> GeneratorParameters {
        var updated = parameters
        updated.seed = seed
        return updated
    }
}
