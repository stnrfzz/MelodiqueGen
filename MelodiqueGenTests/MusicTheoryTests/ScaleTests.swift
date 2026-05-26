import Testing
@testable import MelodiqueGen

@Suite("Scale Tests")
struct ScaleTests {
    
    @Test("C Major contains 7 correct notes")
    func testCMajorNotes() {
        let scale = Scale(root: .C, type: .major)
        let notes = scale.notes(inOctave: 4)
        
        #expect(notes.count == 7)
        let expectedNames: [NoteName] = [.C, .D, .E, .F, .G, .A, .B]
        #expect(notes.map(\.name) == expectedNames)
    }
    
    @Test("A Natural Minor contains correct notes")
    func testANaturalMinorNotes() {
        let scale = Scale(root: .A, type: .naturalMinor)
        let notes = scale.notes(inOctave: 4)
        
        let expectedNames: [NoteName] = [.A, .B, .C, .D, .E, .F, .G]
        #expect(notes.map(\.name) == expectedNames)
    }
    
    @Test("C Pentatonic Major contains 5 notes")
    func testCPentatonicMajorNotes() {
        let scale = Scale(root: .C, type: .pentatonicMajor)
        let notes = scale.notes(inOctave: 4)
        
        #expect(notes.count == 5)
        let expectedNames: [NoteName] = [.C, .D, .E, .G, .A]
        #expect(notes.map(\.name) == expectedNames)
    }
    
    @Test("C Blues scale contains 6 notes")
    func testCBluesNotes() {
        let scale = Scale(root: .C, type: .blues)
        let notes = scale.notes(inOctave: 4)
        
        #expect(notes.count == 6)
        let expectedNames: [NoteName] = [.C, .DSharp, .F, .FSharp, .G, .ASharp]
        #expect(notes.map(\.name) == expectedNames)
    }
    
    @Test("C Chromatic contains all 12 notes")
    func testCChromaticNotes() {
        let scale = Scale(root: .C, type: .chromatic)
        let notes = scale.notes(inOctave: 4)
        
        #expect(notes.count == 12)
        #expect(notes.map(\.name) == NoteName.allCases)
    }
    
    @Test("contains returns true for notes in scale")
    func testContainsTrue() {
        let scale = Scale(root: .C, type: .major)
        let note = Note(name: .E, octave: 3)
        #expect(scale.contains(note))
    }
    
    @Test("contains returns false for notes not in scale")
    func testContainsFalse() {
        let scale = Scale(root: .C, type: .major)
        let note = Note(name: .FSharp, octave: 4)
        #expect(!scale.contains(note))
    }
    
    @Test("nearestNote finds closest note correctly")
    func testNearestNote() {
        let scale = Scale(root: .C, type: .major)
        let fSharp4 = Note(name: .FSharp, octave: 4)
        
        let nearest = scale.nearestNote(to: fSharp4)
        
        // F#4 (midi 66) -> nearest in C Major are F4 (65) or G4 (67).
        // Depending on iteration order and note definition, the result is exactly distance 1 away
        #expect(nearest.name == .F || nearest.name == .G)
        #expect(nearest.octave == 4)
        #expect(abs(nearest.midiNoteNumber - fSharp4.midiNoteNumber) == 1)
    }
    
    @Test("allNotes returns correct range")
    func testAllNotesRange() {
        let scale = Scale(root: .C, type: .major)
        let notes = scale.allNotes(fromOctave: 3, toOctave: 5)
        
        // 3 octaves (3, 4, 5) * 7 notes = 21 notes
        #expect(notes.count == 21)
        #expect(notes.first?.name == .C)
        #expect(notes.first?.octave == 3)
        #expect(notes.last?.name == .B)
        #expect(notes.last?.octave == 5)
    }
    
    @Test("all ScaleTypes have valid intervals", arguments: ScaleType.allCases)
    func testAllScaleTypesIntervals(type: ScaleType) {
        let intervals = type.intervals
        #expect(!intervals.isEmpty)
        #expect(intervals[0] == .unison)
        
        let rawValues = intervals.map(\.rawValue)
        for i in 1..<rawValues.count {
            #expect(rawValues[i] > rawValues[i-1])
        }
    }
}
