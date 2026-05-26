import Testing
@testable import MelodiqueGen

@Suite("NoteName Tests")
struct NoteNameTests {
    
    @Test("midiBaseValue matches raw value for all notes", arguments: NoteName.allCases)
    func testRawValues(noteName: NoteName) {
        let expectedValues: [NoteName: Int] = [
            .C: 0, .CSharp: 1, .D: 2, .DSharp: 3, .E: 4, .F: 5,
            .FSharp: 6, .G: 7, .GSharp: 8, .A: 9, .ASharp: 10, .B: 11
        ]
        #expect(noteName.rawValue == expectedValues[noteName])
    }
    
    @Test("displayName returns correct symbol", arguments: NoteName.allCases)
    func testDisplayNames(noteName: NoteName) {
        let expectedNames: [NoteName: String] = [
            .C: "C", .CSharp: "C♯", .D: "D", .DSharp: "D♯", .E: "E", .F: "F",
            .FSharp: "F♯", .G: "G", .GSharp: "G♯", .A: "A", .ASharp: "A♯", .B: "B"
        ]
        #expect(noteName.displayName == expectedNames[noteName])
    }
}

@Suite("Note Tests")
struct NoteTests {
    
    @Test("C4 has MIDI number 60")
    func testC4MidiNumber() {
        let note = Note(name: .C, octave: 4)
        #expect(note.midiNoteNumber == 60)
    }
    
    @Test("A4 has MIDI number 69")
    func testA4MidiNumber() {
        let note = Note(name: .A, octave: 4)
        #expect(note.midiNoteNumber == 69)
    }
    
    @Test("A4 frequency is 440 Hz")
    func testA4Frequency() {
        let note = Note(name: .A, octave: 4)
        #expect(abs(note.frequency - 440.0) < 0.01)
    }
    
    @Test("A3 frequency is 220 Hz")
    func testA3Frequency() {
        let note = Note(name: .A, octave: 3)
        #expect(abs(note.frequency - 220.0) < 0.01)
    }
    
    @Test("C0 frequency is approximately 16.35 Hz")
    func testC0Frequency() {
        let note = Note(name: .C, octave: 0)
        #expect(abs(note.frequency - 16.35) < 0.01)
    }
    
    @Test("Init from MIDI 60 produces C4")
    func testInitFromMidi60() {
        let note = Note(midiNoteNumber: 60)
        #expect(note.name == .C)
        #expect(note.octave == 4)
    }
    
    @Test("Init from MIDI 69 produces A4")
    func testInitFromMidi69() {
        let note = Note(midiNoteNumber: 69)
        #expect(note.name == .A)
        #expect(note.octave == 4)
    }
    
    @Test("Comparable: C4 < D4 < C5")
    func testComparable() {
        let c4 = Note(name: .C, octave: 4)
        let d4 = Note(name: .D, octave: 4)
        let c5 = Note(name: .C, octave: 5)
        
        #expect(c4 < d4)
        #expect(d4 < c5)
        #expect(c4 < c5)
    }
    
    @Test("Round trip: Note → MIDI → Note", arguments: [0, 60, 69, 127])
    func testRoundTrip(midi: Int) {
        let note = Note(midiNoteNumber: midi)
        #expect(note.midiNoteNumber == midi)
    }
}
