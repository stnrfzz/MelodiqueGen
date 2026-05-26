import Testing
@testable import MelodiqueGen

@Suite("EnvelopeGenerator Tests")
struct EnvelopeGeneratorTests {

    @Test("Envelope starts idle with level 0")
    func startsIdle() {
        let envelope = EnvelopeGenerator()
        let level = envelope.nextLevel(sampleRate: 44100.0)
        #expect(level == 0.0)
        #expect(envelope.currentStage == .idle)
        #expect(!envelope.isActive)
    }

    @Test("Attack ramps up after noteOn")
    func attackRampsUp() {
        let envelope = EnvelopeGenerator()
        envelope.parameters = .pluck // fast attack
        envelope.noteOn()
        
        // Let's generate 1ms worth of samples
        let sampleRate = 44100.0
        let samplesToGenerate = Int(0.001 * sampleRate)
        
        var level: Float = 0
        for _ in 0..<samplesToGenerate {
            level = envelope.nextLevel(sampleRate: sampleRate)
        }
        
        #expect(level > 0.0)
    }

    @Test("Sustain holds constant level")
    func sustainHolds() {
        let envelope = EnvelopeGenerator()
        envelope.parameters = EnvelopeParameters(attack: 0.001, decay: 0.001, sustain: 0.5, release: 0.1)
        envelope.noteOn()
        
        let sampleRate = 44100.0
        // Attack + decay is 0.002 seconds
        let samplesToGenerate = Int(0.003 * sampleRate)
        
        for _ in 0..<samplesToGenerate {
            _ = envelope.nextLevel(sampleRate: sampleRate)
        }
        
        // We should be in sustain stage now
        #expect(envelope.currentStage == .sustain)
        
        // Generate next sample, should be roughly 0.5
        let level = envelope.nextLevel(sampleRate: sampleRate)
        #expect(abs(level - 0.5) < 0.05)
    }

    @Test("Release ramps down after noteOff")
    func releaseRampsDown() {
        let envelope = EnvelopeGenerator()
        envelope.parameters = EnvelopeParameters(attack: 0.001, decay: 0.001, sustain: 0.5, release: 0.01)
        envelope.noteOn()
        
        let sampleRate = 44100.0
        // Attack + decay is 0.002 seconds
        let samplesToGenerate = Int(0.003 * sampleRate)
        for _ in 0..<samplesToGenerate {
            _ = envelope.nextLevel(sampleRate: sampleRate)
        }
        
        #expect(envelope.currentStage == .sustain)
        
        envelope.noteOff()
        
        #expect(envelope.currentStage == .release)
        
        // Capture level immediately after noteOff
        let level1 = envelope.nextLevel(sampleRate: sampleRate)
        
        // Wait a little bit (0.005 seconds, halfway through release)
        for _ in 0..<Int(0.005 * sampleRate) {
            _ = envelope.nextLevel(sampleRate: sampleRate)
        }
        
        let level2 = envelope.nextLevel(sampleRate: sampleRate)
        
        #expect(level2 < level1) // Should be decreasing
    }

    @Test("isActive is false after full release")
    func inactiveAfterRelease() {
        let envelope = EnvelopeGenerator()
        envelope.parameters = EnvelopeParameters(attack: 0.001, decay: 0.001, sustain: 0.5, release: 0.005)
        envelope.noteOn()
        
        let sampleRate = 44100.0
        for _ in 0..<Int(0.003 * sampleRate) {
            _ = envelope.nextLevel(sampleRate: sampleRate)
        }
        
        envelope.noteOff()
        
        // Wait longer than release (0.010 seconds)
        var level: Float = 1.0
        for _ in 0..<Int(0.010 * sampleRate) {
            level = envelope.nextLevel(sampleRate: sampleRate)
        }
        
        #expect(level == 0.0)
        #expect(envelope.currentStage == .idle)
        #expect(!envelope.isActive)
    }

    @Test("Pluck preset has fast attack")
    func pluckFastAttack() {
        let envelope = EnvelopeGenerator()
        envelope.parameters = .pluck
        envelope.noteOn()
        
        let sampleRate = 44100.0
        // Wait 0.01s
        let samplesToGenerate = Int(0.01 * sampleRate)
        
        var level: Float = 0
        for _ in 0..<samplesToGenerate {
            level = envelope.nextLevel(sampleRate: sampleRate)
        }
        
        // Attack of pluck is 0.005, so at 0.01s we are well into decay but should have peaked > 0.8
        // Or wait, attack peaks at 1.0, at 0.005s. Decay drops it.
        // Let's just check the max level reached during the first 0.01s.
        envelope.noteOn() // reset
        var maxLevel: Float = 0
        for _ in 0..<samplesToGenerate {
            maxLevel = max(maxLevel, envelope.nextLevel(sampleRate: sampleRate))
        }
        
        #expect(maxLevel > 0.8)
    }

    @Test("Pad preset has slow attack")
    func padSlowAttack() {
        let envelope = EnvelopeGenerator()
        envelope.parameters = .pad
        envelope.noteOn()
        
        let sampleRate = 44100.0
        // Wait 0.01s
        let samplesToGenerate = Int(0.01 * sampleRate)
        
        var level: Float = 0
        for _ in 0..<samplesToGenerate {
            level = envelope.nextLevel(sampleRate: sampleRate)
        }
        
        // Attack of pad is 0.3s. At 0.01s it should be very low (0.01 / 0.3 = 0.033)
        #expect(level < 0.1)
    }
}
