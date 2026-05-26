import Testing
@testable import MelodiqueGen

@Suite("Oscillator Tests")
struct OscillatorTests {

    @Test("Sine wave period is correct for 440Hz")
    func sineWavePeriod() {
        let oscillator = Oscillator()
        oscillator.waveformType = .sine
        oscillator.frequency = 440.0
        oscillator.amplitude = 1.0
        
        let sampleRate = 44100.0
        let samplesToGenerate = 200
        
        var previousSample: Float = 0
        var zeroCrossings = 0
        
        for _ in 0..<samplesToGenerate {
            let sample = oscillator.nextSample(sampleRate: sampleRate)
            if (previousSample < 0 && sample >= 0) || (previousSample >= 0 && sample < 0) {
                zeroCrossings += 1
            }
            previousSample = sample
        }
        
        // 440Hz → period = 44100/440 ≈ 100.2 samples
        // In 200 samples, we expect ~2 full periods, meaning ~4 zero crossings.
        #expect(zeroCrossings >= 3 && zeroCrossings <= 5)
    }

    @Test("Amplitude never exceeds 1.0 for unit amplitude")
    func unitAmplitude() {
        let oscillator = Oscillator()
        oscillator.waveformType = .sine
        oscillator.frequency = 440.0
        oscillator.amplitude = 1.0
        
        for _ in 0..<1000 {
            let sample = oscillator.nextSample(sampleRate: 44100.0)
            #expect(abs(sample) <= 1.0)
        }
    }

    @Test("Output is zero when amplitude is 0.0", arguments: WaveformType.allCases)
    func zeroAmplitude(waveform: WaveformType) {
        let oscillator = Oscillator()
        oscillator.waveformType = waveform
        oscillator.frequency = 440.0
        oscillator.amplitude = 0.0
        
        for _ in 0..<100 {
            let sample = oscillator.nextSample(sampleRate: 44100.0)
            #expect(sample == 0.0)
        }
    }

    @Test("Square wave produces only extreme values")
    func squareWave() {
        let oscillator = Oscillator()
        oscillator.waveformType = .square
        oscillator.frequency = 440.0
        oscillator.amplitude = 1.0
        
        for _ in 0..<1000 {
            let sample = oscillator.nextSample(sampleRate: 44100.0)
            // It can be -1.0 or 1.0
            #expect(abs(sample) > 0.99)
        }
    }

    @Test("Reset produces same initial sequence")
    func resetSequence() {
        let oscillator = Oscillator()
        oscillator.waveformType = .sine
        oscillator.frequency = 440.0
        
        var firstRun = [Float]()
        for _ in 0..<10 {
            firstRun.append(oscillator.nextSample(sampleRate: 44100.0))
        }
        
        oscillator.reset()
        
        var secondRun = [Float]()
        for _ in 0..<10 {
            secondRun.append(oscillator.nextSample(sampleRate: 44100.0))
        }
        
        #expect(firstRun == secondRun)
    }

    @Test("All waveform types produce non-zero output", arguments: WaveformType.allCases)
    func nonZeroOutput(waveform: WaveformType) {
        let oscillator = Oscillator()
        oscillator.waveformType = waveform
        oscillator.frequency = 440.0
        oscillator.amplitude = 1.0
        
        var foundNonZero = false
        for _ in 0..<100 {
            let sample = oscillator.nextSample(sampleRate: 44100.0)
            if sample != 0.0 {
                foundNonZero = true
                break
            }
        }
        #expect(foundNonZero)
    }
}
