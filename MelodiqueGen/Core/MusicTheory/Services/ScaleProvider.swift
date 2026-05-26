import Foundation

/// Protocol for providing scales and filtering notes.
protocol ScaleProviding: Sendable {
    func availableScaleTypes() -> [ScaleType]
    func scale(root: NoteName, type: ScaleType) -> Scale
    func notesInRange(scale: Scale, lowNote: Note, highNote: Note) -> [Note]
}

/// Concrete implementation of ScaleProviding.
struct ScaleProvider: ScaleProviding {
    
    func availableScaleTypes() -> [ScaleType] {
        return ScaleType.allCases
    }
    
    func scale(root: NoteName, type: ScaleType) -> Scale {
        return Scale(root: root, type: type)
    }
    
    func notesInRange(scale: Scale, lowNote: Note, highNote: Note) -> [Note] {
        guard lowNote.midiNoteNumber <= highNote.midiNoteNumber else {
            return []
        }
        
        let allNotes = scale.allNotes(fromOctave: lowNote.octave - 1, toOctave: highNote.octave + 1)
        
        return allNotes.filter { note in
            note.midiNoteNumber >= lowNote.midiNoteNumber && note.midiNoteNumber <= highNote.midiNoteNumber
        }
    }
}
