import Testing
@testable import MelodiqueGen

@Suite("SeedManager Tests")
struct SeedManagerTests {
    
    @Test("Encode-decode round trip preserves seed")
    func encodeDecodeRoundTrip() {
        let originalSeed: UInt64 = 123456789012345
        let encoded = SeedManager.encodeSeed(originalSeed)
        let decoded = SeedManager.decodeSeed(encoded)
        
        #expect(decoded == originalSeed)
    }
    
    @Test("Decode invalid string returns nil")
    func decodeInvalidString() {
        #expect(SeedManager.decodeSeed("ZZZZ") == nil)
        #expect(SeedManager.decodeSeed("") == nil)
        #expect(SeedManager.decodeSeed("não-hex") == nil)
    }
    
    @Test("Generated seeds are different")
    func generatedSeedsDifferent() {
        var seeds: Set<UInt64> = []
        for _ in 0..<10 {
            seeds.insert(SeedManager.generateSeed())
        }
        
        #expect(seeds.count >= 9) // At least 9 distinct
    }
}
