import Testing
@testable import MelodiqueGen
import Foundation

enum PresetTest: String, CaseIterable, Sendable {
    case ambient, rhythmic, minimal, chaotic
    var params: GeneratorParameters {
        switch self {
        case .ambient: return .ambient
        case .rhythmic: return .rhythmic
        case .minimal: return .minimal
        case .chaotic: return .chaotic
        }
    }
}

@Suite("MelodyGenerator Tests")
struct MelodyGeneratorTests {
    
    @Test("DETERMINISM: same seed produces identical patterns")
    func determinism() {
        let generator = MelodyGenerator()
        var params = GeneratorParameters.ambient
        params.seed = 12345
        
        let pattern1 = generator.generate(with: params)
        let pattern2 = generator.generate(with: params)
        
        #expect(pattern1.events.count == pattern2.events.count)
        if pattern1.events.count == pattern2.events.count {
            for i in 0..<pattern1.events.count {
                let e1 = pattern1.events[i]
                let e2 = pattern2.events[i]
                #expect(e1.note.midiNoteNumber == e2.note.midiNoteNumber)
                #expect(e1.startBeat == e2.startBeat)
                #expect(e1.duration == e2.duration)
                #expect(e1.velocity == e2.velocity)
            }
        }
    }
    
    @Test("All generated notes belong to the configured scale")
    func notesInScale() {
        let generator = MelodyGenerator()
        var params = GeneratorParameters.ambient
        params.scale = Scale(root: .C, type: .major)
        let pattern = generator.generate(with: params)
        
        let cMajorNotes: Set<NoteName> = [.C, .D, .E, .F, .G, .A, .B]
        
        for event in pattern.events {
            #expect(cMajorNotes.contains(event.note.name))
        }
    }
    
    @Test("All notes are within octaveRange")
    func notesInOctaveRange() {
        let generator = MelodyGenerator()
        var params = GeneratorParameters.ambient
        params.octaveRange = 3...5
        let pattern = generator.generate(with: params)
        
        for event in pattern.events {
            #expect(params.octaveRange.contains(event.note.octave))
        }
    }
    
    @Test("Density 0.0 generates empty or near-empty pattern")
    func densityZero() {
        let generator = MelodyGenerator()
        var params = GeneratorParameters.ambient
        params.density = 0.0
        let pattern = generator.generate(with: params)
        
        #expect(pattern.events.count <= 2)
    }
    
    @Test("Density 1.0 generates notes on most steps")
    func densityOne() {
        let generator = MelodyGenerator()
        var params = GeneratorParameters.ambient
        params.density = 1.0
        params.measures = 4
        params.stepResolution = 0.25
        params.noteDurations = [0.25] // Force shortest duration to avoid skipping steps
        let pattern = generator.generate(with: params)
        
        // 4 measures * 16 steps = 64
        #expect(pattern.events.count >= 50)
    }
    
    @Test("Low chaos produces small intervals")
    func lowChaosIntervals() {
        let generator = MelodyGenerator()
        var params = GeneratorParameters.ambient
        params.chaos = 0.0
        params.density = 1.0
        let pattern = generator.generate(with: params)
        
        if pattern.events.count > 1 {
            let sortedEvents = pattern.sorted().events
            let beatsPerMeasure = Double(params.timeSignature.beatsPerMeasure)
            
            for i in 0..<(sortedEvents.count - 1) {
                let e1 = sortedEvents[i]
                let e2 = sortedEvents[i+1]
                
                // Skip intervals crossing measure boundaries where the tonic bias forces a jump
                let beatInMeasure = e2.startBeat.truncatingRemainder(dividingBy: beatsPerMeasure)
                let isDownbeat = beatInMeasure < params.stepResolution / 2.0
                if isDownbeat { continue }
                
                let currentNote = e1.note.midiNoteNumber
                let nextNote = e2.note.midiNoteNumber
                let interval = abs(currentNote - nextNote)
                #expect(interval <= 4)
            }
        }
    }
    
    @Test("Maximum events bounded by grid")
    func maxEvents() {
        let generator = MelodyGenerator()
        var params = GeneratorParameters.ambient
        params.measures = 4
        params.stepResolution = 0.25
        params.timeSignature = .fourFour
        let pattern = generator.generate(with: params)
        
        #expect(pattern.events.count <= 64)
    }
    
    @Test("All velocities between 0.0 and 1.0")
    func validVelocities() {
        let generator = MelodyGenerator()
        let params = GeneratorParameters.ambient
        let pattern = generator.generate(with: params)
        
        for event in pattern.events {
            #expect(event.velocity >= 0.0 && event.velocity <= 1.0)
        }
    }
    
    @Test("No event has negative startBeat")
    func positiveStartBeat() {
        let generator = MelodyGenerator()
        let params = GeneratorParameters.ambient
        let pattern = generator.generate(with: params)
        
        for event in pattern.events {
            #expect(event.startBeat >= 0.0)
        }
    }
    
    @Test("No event exceeds totalBeats")
    func eventWithinTotalBeats() {
        let generator = MelodyGenerator()
        let params = GeneratorParameters.ambient
        let pattern = generator.generate(with: params)
        
        for event in pattern.events {
            #expect(event.startBeat < pattern.totalBeats)
        }
    }
    
    @Test("All presets generate valid patterns", arguments: PresetTest.allCases)
    func presets(preset: PresetTest) {
        let generator = MelodyGenerator()
        let pattern = generator.generate(with: preset.params)
        #expect(!pattern.events.isEmpty || preset.params.density == 0.0)
        for event in pattern.events {
             #expect(event.velocity >= 0.0 && event.velocity <= 1.0)
             #expect(event.startBeat >= 0.0)
        }
    }
}
