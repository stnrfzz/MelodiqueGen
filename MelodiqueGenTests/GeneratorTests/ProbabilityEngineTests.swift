import Testing
@testable import MelodiqueGen
import Foundation

@Suite("ProbabilityEngine Tests")
struct ProbabilityEngineTests {
    
    @Test("Same seed produces same sequence")
    func sameSeedSameSequence() {
        var engine1 = ProbabilityEngine(seed: 42)
        var engine2 = ProbabilityEngine(seed: 42)
        
        for _ in 0..<100 {
            let res1 = engine1.shouldTrigger(probability: 0.5)
            let res2 = engine2.shouldTrigger(probability: 0.5)
            #expect(res1 == res2)
        }
    }
    
    @Test("Different seeds produce different sequences")
    func differentSeedsDifferentSequences() {
        var engine1 = ProbabilityEngine(seed: 42)
        var engine2 = ProbabilityEngine(seed: 43)
        
        var differences = 0
        for _ in 0..<100 {
            let res1 = engine1.shouldTrigger(probability: 0.5)
            let res2 = engine2.shouldTrigger(probability: 0.5)
            if res1 != res2 {
                differences += 1
            }
        }
        #expect(differences > 0)
    }
    
    @Test("weightedChoice respects weights")
    func weightedChoiceRespectsWeights() {
        var engine = ProbabilityEngine(seed: 123)
        let options: [(item: String, weight: Double)] = [("A", 100.0), ("B", 1.0)]
        
        var aCount = 0
        let totalChoices = 1000
        
        for _ in 0..<totalChoices {
            let choice = engine.weightedChoice(from: options)
            if choice == "A" {
                aCount += 1
            }
        }
        
        let aPercentage = Double(aCount) / Double(totalChoices)
        #expect(aPercentage > 0.90)
    }
    
    @Test("shouldTrigger with probability 1.0 always returns true")
    func shouldTriggerProbabilityOne() {
        var engine = ProbabilityEngine(seed: 777)
        for _ in 0..<100 {
            #expect(engine.shouldTrigger(probability: 1.0) == true)
        }
    }
    
    @Test("shouldTrigger with probability 0.0 always returns false")
    func shouldTriggerProbabilityZero() {
        var engine = ProbabilityEngine(seed: 777)
        for _ in 0..<100 {
            #expect(engine.shouldTrigger(probability: 0.0) == false)
        }
    }
    
    @Test("gaussianRandom mean is approximately correct")
    func gaussianRandomMean() {
        var engine = ProbabilityEngine(seed: 999)
        let mean = 5.0
        let stdDev = 1.0
        let samples = 10000
        var sum = 0.0
        
        for _ in 0..<samples {
            sum += engine.gaussianRandom(mean: mean, stdDev: stdDev)
        }
        
        let calculatedMean = sum / Double(samples)
        #expect(calculatedMean > 4.8 && calculatedMean < 5.2)
    }
}
