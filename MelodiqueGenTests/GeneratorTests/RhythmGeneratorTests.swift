import Testing
@testable import MelodiqueGen
import Foundation

@Suite("RhythmGenerator Tests")
struct RhythmGeneratorTests {
    
    @Test("No overlapping notes in generated rhythm")
    func noOverlappingNotes() {
        let rhythmGenerator = RhythmGenerator()
        var params = GeneratorParameters.ambient
        params.density = 1.0
        var engine = ProbabilityEngine(seed: 123)
        
        let events = rhythmGenerator.generateRhythm(parameters: params, probabilityEngine: &engine)
        
        if events.count > 1 {
            for i in 0..<(events.count - 1) {
                let currentEnd = events[i].startBeat + events[i].duration
                let nextStart = events[i+1].startBeat
                #expect(currentEnd <= nextStart + 0.0001)
            }
        }
    }
    
    @Test("All durations are from allowed list")
    func allowedDurations() {
        let rhythmGenerator = RhythmGenerator()
        var params = GeneratorParameters.ambient
        params.noteDurations = [0.25, 0.75]
        var engine = ProbabilityEngine(seed: 456)
        
        let events = rhythmGenerator.generateRhythm(parameters: params, probabilityEngine: &engine)
        
        for event in events {
            #expect(params.noteDurations.contains(event.duration))
        }
    }
    
    @Test("Steps align to grid resolution")
    func stepsAlignToGrid() {
        let rhythmGenerator = RhythmGenerator()
        let params = GeneratorParameters.ambient
        var engine = ProbabilityEngine(seed: 789)
        
        let events = rhythmGenerator.generateRhythm(parameters: params, probabilityEngine: &engine)
        
        for event in events {
            let remainder = event.startBeat.truncatingRemainder(dividingBy: params.stepResolution)
            let aligned = remainder < 0.0001 || abs(remainder - params.stepResolution) < 0.0001
            #expect(aligned)
        }
    }
}
