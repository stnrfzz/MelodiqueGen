import Testing
import Foundation
@testable import MelodiqueGen

@Suite("ScaleProvider Tests")
struct ScaleProviderTests {
    
    let provider = ScaleProvider()
    
    @Test("notesInRange with C Major C3 to C5 returns correct notes")
    func testNotesInRangeC3ToC5() {
        let cMajor = provider.scale(root: .C, type: .major)
        let lowNote = Note(name: .C, octave: 3)
        let highNote = Note(name: .C, octave: 5)
        
        let notes = provider.notesInRange(scale: cMajor, lowNote: lowNote, highNote: highNote)
        
        #expect(!notes.isEmpty)
        #expect(notes.first?.midiNoteNumber == lowNote.midiNoteNumber)
        #expect(notes.last?.midiNoteNumber == highNote.midiNoteNumber)
        
        // C3 (48) to C5 (72) -> 3 octaves inclusive = 3 * 7 + 1 = 15 notes.
        // Wait, C3...C5 includes C3,D3,E3,F3,G3,A3,B3, C4,D4,E4,F4,G4,A4,B4, C5. Total 15.
        #expect(notes.count == 15)
        
        for note in notes {
            #expect(cMajor.contains(note))
            #expect(note.midiNoteNumber >= 48 && note.midiNoteNumber <= 72)
        }
    }
    
    @Test("notesInRange with empty range returns empty array")
    func testNotesInRangeEmpty() {
        let cMajor = provider.scale(root: .C, type: .major)
        let lowNote = Note(name: .C, octave: 5)
        let highNote = Note(name: .C, octave: 3)
        
        let notes = provider.notesInRange(scale: cMajor, lowNote: lowNote, highNote: highNote)
        
        #expect(notes.isEmpty)
    }
    
    @Test("scale returns Scale with matching root and type")
    func testScaleCreation() {
        let scale = provider.scale(root: .G, type: .naturalMinor)
        #expect(scale.root == .G)
        #expect(scale.type == .naturalMinor)
    }
    
    @Test("NoteMapper midiToFrequency matches Note.frequency", arguments: [0, 60, 69, 127])
    func testMidiToFrequency(midi: Int) {
        let frequency = NoteMapper.midiToFrequency(midi)
        let noteFrequency = Note(midiNoteNumber: midi).frequency
        
        #expect(abs(frequency - noteFrequency) < 0.001)
    }
    
    @Test("NoteMapper frequencyToMidi round-trips correctly")
    func testFrequencyToMidi() {
        #expect(NoteMapper.frequencyToMidi(440.0) == 69)
        #expect(NoteMapper.frequencyToMidi(220.0) == 57)
        #expect(NoteMapper.frequencyToMidi(880.0) == 81)
        #expect(NoteMapper.frequencyToMidi(16.35) == 12) // C0 = 12
    }
    
    @Test("NoteMapper noteToString formats correctly")
    func testNoteToString() {
        let c4 = Note(name: .C, octave: 4)
        #expect(NoteMapper.noteToString(c4) == "C4")
        
        let cSharp4 = Note(name: .CSharp, octave: 4)
        #expect(NoteMapper.noteToString(cSharp4) == "C♯4")
    }
    
    @Test("NoteMapper intervalBetween calculates absolute distance")
    func testIntervalBetween() {
        let c4 = Note(name: .C, octave: 4)
        let g4 = Note(name: .G, octave: 4)
        
        #expect(NoteMapper.intervalBetween(c4, g4) == 7)
        #expect(NoteMapper.intervalBetween(g4, c4) == 7)
    }
}
